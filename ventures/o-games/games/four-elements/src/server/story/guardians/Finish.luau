--!strict
-- What a Guardian Fight leaves behind when it ends: pay and looks, quests, the clear time, analytics, and the
-- result each player sees. Everyone still here is paid the same, whoever is knocked out. Somebody who left
-- before the end gets nothing. Owner: Guardian Fights (stream 10).
local Shared = game:GetService("ReplicatedStorage").Shared
local Common = script.Parent.Parent.Parent.common
local Levels = require(Shared.content.Guardians.Levels)
local Data = require(Common.Data)
local Analytics = require(Common.Analytics)
local Net = require(Shared.api.Net)
local Times = require(script.Parent.gate.Times)
local Finish = {}
export type Seat = { player: Player, id: number, kit: any } -- id = the fighter's

function Finish.start(guardian: string, level: string, seats: { Seat })
	for _, s in seats do Analytics.log(s.player, "guardian_start", { guardian = guardian, level = level, players = #seats }) end
end
-- Once per fight, when the stage has a result. `size` = the team at the start.
function Finish.done(guardian: string, level: string, stage: any, seats: { Seat }, size: number)
	local run = stage.run
	local won = run.result == "won"
	for _, s in seats do
		local f = stage.fight.fighters[s.id]
		local mate = run.team[s.id]
		if not f or not mate or mate.state == "left" or not s.player.Parent then continue end
		local used, sets = {}, 0
		for _, set in s.kit.sets do
			for _, id in set.skills do table.insert(used, id) end
			if set.ult ~= "" then table.insert(used, set.ult) end
		end
		for _ in f.setsHit do sets += 1 end
		-- One player's trouble never costs the others their pay.
		task.spawn(function()
			local paid = Data.guardian(s.player, guardian, level, {
				cleared = won, seconds = if won then run.time else nil, phase = stage.boss.phase, stats = f.stats, landed = f.landedBy, setsLanded = sets, used = used,
			}, if won then Levels.look(guardian, level) else nil)
			Net.Story:FireClient(s.player, "end", { won = won, why = run.why, seconds = run.time, guardian = guardian, level = level, look = if won then Levels.look(guardian, level) else nil, paid = paid, phase = stage.boss.phase })
			Data.saveSoon(s.player)
			Analytics.log(s.player, if won then "guardian_clear" else "guardian_fail", { guardian = guardian, level = level, players = size, seconds = run.time })
			if won then Times.write(s.player.UserId, guardian, level, run.time) end
		end)
	end
end
return Finish

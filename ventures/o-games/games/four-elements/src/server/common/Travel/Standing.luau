--!strict
-- The hidden skill number and the record of early leaves. The match server calls `of` when a match
-- begins and `ended` inside Data.change when it is over; the lobby reads both for Quick Match. Pure.
-- The number runs on the bots' scale, 1 to 8, so a bot of the same level is an even opponent.
local Standing = {}
type Save = { skill: { [string]: number }, quits: { number }, stats: { [string]: number }, fights: number }
export type Ended = {
	mode: string, source: string,
	mine: number, theirs: number, -- average number of each side; a bot counts as its level
	score: number, -- 1 won, 0 lost; Brawl: share of the others finished above
	left: boolean, now: number,
}
type Rules = { leaves: number, leaveWindow: number, leavePause: number }
local QUEUE = { duel = "duel", ["2v2"] = "teams", ["3v3"] = "teams", brawl = "brawl" }
local STEEP = 0.7 -- one level apart wins 67%, two 80%, three 89% (sim/RESULTS.md: 69, 78, 85)
local FAST, SLOW, FAST_UNTIL = 0.6, 0.25, 10 -- how far one result moves the number, quicker in the first matches

-- Before any Quick Match in this family: a guess from experience.
function Standing.of(save: Save, mode: string): number
	local kept = QUEUE[mode] and save.skill[QUEUE[mode]]
	if kept then return kept end
	return if save.fights < 4 then 1 elseif save.fights < 15 then 2 elseif save.fights < 50 then 3 else 4
end
function Standing.expected(mine: number, theirs: number): number
	return 1 / (1 + math.exp(-STEEP * (mine - theirs)))
end
-- Quick Matches move the number; pads do not, because friends could trade wins there.
function Standing.ended(save: Save, r: Ended)
	local family = QUEUE[r.mode]
	if not family then return end
	if r.left and r.mode ~= "brawl" then
		table.insert(save.quits, math.floor(r.now))
		while #save.quits > 10 do table.remove(save.quits, 1) end
	end
	if r.source ~= "quick" then return end
	local played = save.stats.quick or 0
	save.stats.quick = played + 1
	if r.left and r.mode == "brawl" then return end -- leaving a Brawl is allowed and says nothing
	local score = if r.left then 0 else r.score
	local step = if played < FAST_UNTIL then FAST else SLOW
	save.skill[family] = math.clamp(Standing.of(save, r.mode) + step * (score - Standing.expected(r.mine, r.theirs)), 1, 8)
end
-- Seconds until this player may use Quick Match again; 0 = now.
function Standing.pause(save: Save, now: number, rules: Rules): number
	local last = save.quits[#save.quits]
	if not last then return 0 end
	local n = 0
	for _, t in save.quits do if last - t < rules.leaveWindow then n += 1 end end
	return if n >= rules.leaves then math.max(0, last + rules.leavePause - now) else 0
end
return Standing

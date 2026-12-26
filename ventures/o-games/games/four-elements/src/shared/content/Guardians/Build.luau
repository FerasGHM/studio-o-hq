--!strict
-- Puts one Guardian Fight together: a Guardian's table, its level and the number of players -> what
-- story/Pattern runs. Owner: Guardian Fights (stream 10).
local Pattern = require("../../story/Pattern")
local Health = require("./Health")
local Scaling = require("./Scaling")
local Build = {}
export type Phase = Pattern.Phase & {
	champion: { Pattern.Attack }, -- added at Champion and Legend
	group: { Pattern.Attack }, -- the first from 2 players, the second from 3
}
export type Guardian = {
	id: string, name: string, element: string, size: number, walk: number?, near: number?, reach: number,
	phases: { Phase }, take: any?,
	ground: (number, number) -> string, -- the arena, as in content/Arenas: what each cell of the 30 by 30 grid is
}
Build.ById = {
	EmberFox = require("./EmberFox"), FrostStag = require("./FrostStag"), SandWyrm = require("./SandWyrm"), ThunderRoc = require("./ThunderRoc"),
} :: { [string]: Guardian }

-- Spreads `extra` evenly between the attacks of `list`.
local function weave(list: { Pattern.Attack }, extra: { Pattern.Attack }): { Pattern.Attack }
	local out, put = {}, 0
	for i, a in list do
		table.insert(out, a)
		while put < #extra and i >= (put + 1) * #list / (#extra + 1) do
			put += 1
			table.insert(out, extra[put])
		end
	end
	return out
end

function Build.def(id: string, level: string, players: number): Pattern.Def
	local g, s = Build.ById[id], (Scaling :: any)[level]
	local phases = {}
	for n, p in g.phases do
		local list = p.attacks
		if level ~= "Challenger" then list = weave(list, p.champion) end
		local group = {}
		for i = 1, s.groupTurns[players] do
			local which = (i - 1) % s.groupAttacks[players] + 1
			local a = table.clone(p.group[which])
			a.minPlayers = 2
			-- A second turn of the same attack in one round needs its own id; it looks the same.
			if i > which then a.id, a.pose = a.id .. "Again", a.pose or a.id end
			table.insert(group, a)
		end
		local copy = table.clone(p) :: any
		copy.attacks, copy.champion, copy.group = weave(list, group), nil, nil
		phases[n] = copy
	end
	return { id = g.id, name = g.name, element = g.element, size = g.size, walk = g.walk, near = g.near, take = g.take, health = Health[id][level][players], phases = phases }
end
-- The arena as a chapter, the form the story's Kit and runner build a place from. The players start opposite
-- the Guardian, side by side.
local SKY = { EmberFox = "evening", FrostStag = "high", SandWyrm = "ash", ThunderRoc = "storm" }
function Build.place(id: string): any
	local g: any = Build.ById[id]
	local start = {}
	for n = 1, 4 do start[n] = { x = (n - 2.5) * 7, z = 34 } end
	return { id = id, map = "guardians/" .. id, temple = g.element, sky = SKY[id], start = start, boss = { x = 0, z = -14 }, steps = {}, ground = g.ground, islands = g.islands }
end
-- How much faster than Challenger every attack comes.
function Build.speed(level: string): number return (Scaling :: any)[level].speed end
return Build

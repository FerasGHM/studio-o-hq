--!strict
-- Who wins. Pure: rounds and time-outs for matches of two teams, points for Brawl.
local Score = {}

---------------------------------------------------------------- Two teams
-- Time is up: the team with the larger share of its health left. 0 = exactly equal.
function Score.timeout(fighters: { any }): number
	local left: { number }, full: { number } = { 0, 0 }, { 0, 0 }
	for _, f in fighters do
		if left[f.team] and not f.gone then
			left[f.team] += if f.state == "dead" then 0 else math.max(0, f.hp)
			full[f.team] += f.maxHp or 120
		end
	end
	local a, b = left[1] / math.max(1, full[1]), left[2] / math.max(1, full[2])
	return if math.abs(a - b) < 1e-3 then 0 elseif a > b then 1 else 2
end
-- Adds a finished round to `wins`. A drawn round counts for both teams, so a match never lasts more
-- than three rounds. Returns nil while it goes on, else the winning team; when both teams get there
-- together the one that dealt more damage wins, and 0 means a draw.
function Score.round(wins: { number }, winner: number, need: number, damage: { number }): number?
	for team = 1, 2 do if winner == team or winner == 0 then wins[team] += 1 end end
	if wins[1] < need and wins[2] < need then return nil end
	if wins[1] ~= wins[2] then return if wins[1] > wins[2] then 1 else 2 end
	return if damage[1] == damage[2] then 0 elseif damage[1] > damage[2] then 1 else 2
end

---------------------------------------------------------------- Brawl
export type Row = { id: number, name: string, points: number, kos: number, assists: number, deaths: number, streak: number }
export type Rules = { ko: number, assist: number, streakFrom: number, streakBonus: number }
Score.ASSIST = 10 -- seconds: whoever hurt the fallen fighter this recently helped

local Board = {}
Board.__index = Board
function Score.board(rules: Rules)
	return setmetatable({ rules = rules, rows = {} :: { [number]: Row }, hurt = {} :: { [number]: { [number]: number } } }, Board)
end
function Board.join(self: any, id: number, name: string)
	self.rows[id] = { id = id, name = name, points = 0, kos = 0, assists = 0, deaths = 0, streak = 0 }
end
function Board.leave(self: any, id: number)
	self.rows[id], self.hurt[id] = nil, nil
end
function Board.hit(self: any, victim: number, from: number, time: number)
	if victim == from then return end
	local h = self.hurt[victim] or {}
	self.hurt[victim] = h
	h[from] = time
end
export type Gain = { id: number, points: number, why: string } -- why: ko | assist | streak
function Board.ko(self: any, victim: number, from: number, time: number): { Gain }
	local out: { Gain } = {}
	local r, lost = self.rules, self.rows[victim]
	local function gain(id: number, points: number, why: string)
		local row = self.rows[id]
		if not row then return end
		row.points += points
		table.insert(out, { id = id, points = points, why = why })
	end
	local winner = self.rows[from]
	if winner and from ~= victim then
		winner.kos += 1
		winner.streak += 1
		gain(from, r.ko, "ko")
		if lost and lost.streak >= r.streakFrom then gain(from, r.streakBonus, "streak") end
	end
	for id, at in self.hurt[victim] or {} do
		if id ~= from and time - at <= Score.ASSIST and self.rows[id] then
			self.rows[id].assists += 1
			gain(id, r.assist, "assist")
		end
	end
	self.hurt[victim] = nil
	if lost then lost.deaths += 1; lost.streak = 0 end
	return out
end
-- Best first. Equal points: more KOs, then fewer deaths, then whoever joined first.
function Board.ranking(self: any): { Row }
	local list = {}
	for _, row in self.rows do table.insert(list, row) end
	table.sort(list, function(a: Row, b: Row)
		if a.points ~= b.points then return a.points > b.points end
		if a.kos ~= b.kos then return a.kos > b.kos end
		if a.deaths ~= b.deaths then return a.deaths < b.deaths end
		return a.id < b.id
	end)
	return list
end
return Score

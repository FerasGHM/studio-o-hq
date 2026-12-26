--!strict
-- Twenty times a second every player gets the state of the whole fight. An unreliable message over
-- about 1,000 bytes is thrown away by Roblox, so it travels as a packed buffer: 14 bytes a fighter.
--   Snap.pack(fight, you, extra) -> buffer      Snap.open(buffer, sets) -> { [id]: state }, clock, time
-- `time` = the fight's own time in seconds, to tell whether an event is newer than a snapshot.
-- `sets` = the receiving player's own sets; the buffer lists cooldowns in that order.
local Snap = {}
Snap.STATES = { "idle", "startup", "active", "recovery", "guard", "dash", "stun", "knocked", "down", "dead", "held", "cine", "defend" }
Snap.ELEMENTS = { "Fire", "Water", "Earth", "Air" }
local EACH, OWN, HEAD = 14, 5, 9
local NO_CLOCK = 65535

export type State = {
	hp: number, energy: number, guard: number, ult: number, state: string, element: string, set: number, combo: number,
	burn: boolean, ready: boolean, safe: boolean, gravity: number, -- ready: the escape can be used; safe: just respawned
	dash: number?, escape: number?, swap: number?, cds: { [string]: number }?, -- only in your own
}
export type Extra = { clock: number?, safe: { [number]: boolean }?, gravity: ((any) -> number)? }

local function byte(v: number, scale: number): number return math.clamp(math.floor((v or 0) * scale + 0.5), 0, 255) end
-- Each skill once, in the order of the sets, so both sides agree without sending names.
local function skills(sets: { any }): { string }
	local out = {}
	for _, s in sets do for _, id in s.skills do if not table.find(out, id) then table.insert(out, id) end end end
	return out
end

function Snap.pack(fight: any, you: number, extra: Extra): buffer
	local list = {}
	for id, f in fight.fighters do if not f.gone then table.insert(list, id) end end
	table.sort(list)
	local mine = fight.fighters[you]
	local cds = if mine then skills(mine.sets) else {}
	local b = buffer.create(HEAD + #list * EACH + (if mine then OWN + #cds * 2 else 0))
	buffer.writeu8(b, 0, #list)
	buffer.writeu16(b, 1, if extra.clock then math.clamp(math.floor(extra.clock * 10), 0, NO_CLOCK - 1) else NO_CLOCK)
	buffer.writeu16(b, 3, if mine then you else 0)
	buffer.writef32(b, 5, fight.time)
	local at = HEAD
	for _, id in list do
		local f = fight.fighters[id]
		buffer.writeu16(b, at, id)
		buffer.writef32(b, at + 2, f.hp)
		buffer.writeu8(b, at + 6, byte(f.energy, 2))
		buffer.writeu8(b, at + 7, byte(f.guard, 2))
		buffer.writeu8(b, at + 8, byte(f.ult, 2))
		buffer.writeu8(b, at + 9, table.find(Snap.STATES, f.state) or 1)
		buffer.writeu8(b, at + 10, (table.find(Snap.ELEMENTS, f.element) or 1) * 16 + (f.set or 1))
		buffer.writeu8(b, at + 11, math.min(255, f.comboHits))
		local flags = (if f.burnT > 0 then 1 else 0) + (if f.escapeCd <= 0 then 2 else 0) + (if extra.safe and extra.safe[id] then 4 else 0)
		buffer.writeu8(b, at + 12, flags)
		buffer.writeu8(b, at + 13, byte(if extra.gravity then extra.gravity(f) else 1, 40))
		at += EACH
	end
	if mine then
		buffer.writeu16(b, at, math.clamp(math.floor(mine.dashCd * 100), 0, 65535))
		buffer.writeu16(b, at + 2, math.clamp(math.floor(mine.escapeCd * 100), 0, 65535))
		buffer.writeu8(b, at + 4, byte(mine.swapCd, 100))
		at += OWN
		for _, id in cds do buffer.writeu16(b, at, math.clamp(math.ceil((mine.cds[id] or 0) * 100), 0, 65535)); at += 2 end
	end
	return b
end

function Snap.open(b: buffer, sets: { any }): ({ [number]: State }, number?, number)
	local n, clock, you = buffer.readu8(b, 0), buffer.readu16(b, 1), buffer.readu16(b, 3)
	local out: { [number]: State } = {}
	local at = HEAD
	for _ = 1, n do
		local id, look, flags = buffer.readu16(b, at), buffer.readu8(b, at + 10), buffer.readu8(b, at + 12)
		out[id] = {
			hp = buffer.readf32(b, at + 2), energy = buffer.readu8(b, at + 6) / 2, guard = buffer.readu8(b, at + 7) / 2, ult = buffer.readu8(b, at + 8) / 2,
			state = Snap.STATES[buffer.readu8(b, at + 9)], element = Snap.ELEMENTS[look // 16], set = look % 16, combo = buffer.readu8(b, at + 11),
			burn = flags % 2 == 1, ready = flags // 2 % 2 == 1, safe = flags // 4 % 2 == 1, gravity = buffer.readu8(b, at + 13) / 40,
		}
		at += EACH
	end
	local mine = out[you]
	if mine then
		mine.dash, mine.escape, mine.swap = buffer.readu16(b, at) / 100, buffer.readu16(b, at + 2) / 100, buffer.readu8(b, at + 4) / 100
		at += OWN
		local cds: { [string]: number } = {}
		for _, id in skills(sets) do
			if at >= buffer.len(b) then break end
			local left = buffer.readu16(b, at) / 100
			if left > 0 then cds[id] = left end
			at += 2
		end
		mine.cds = cds
	end
	return out, if clock == NO_CLOCK then nil else clock / 10, buffer.readf32(b, 5)
end
return Snap

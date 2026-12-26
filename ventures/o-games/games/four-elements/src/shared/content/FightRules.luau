--!strict
-- The final fight rules of the first version. Owner: fight rules (stream 1).
-- Source: plan/fight.md and sim/final.rules. They were tuned as one set: change one only
-- after running the simulation again.
-- NOT YET READ BY THE GAME: rules/Fight.luau still plays by its own older numbers until stream 1
-- moves it onto this table.
return {
	HP = 120, ENERGY = 100, ENERGY_REGEN = 3, GUARD = 60, GUARD_REGEN = 14, ULT_MAX = 100,
	SWAP_COST = 8, SWAP_CANCEL_COST = 16, SWAP_CD = 0.35, SKILL_SLOTS = 3, SETS = 2,
	DASH_CD = 1.6, ESCAPE_CD = 16,
	PERFECT = 0.18, PERFECT_STAGGER = 0.8, PERFECT_ENERGY = 20, PERFECT_ULT = 8,
	BLOCK_CHIP = 0.12, BLOCK_GUARD = 1.5, -- share of damage through a block; guard lost per point of damage
	DEFLECT_PUSH = 36, -- speed; about 8 studs
	COMBO_MAX_TIME = 6.5, COMBO_DAMAGE_CAP = 60, -- both counted on the victim, shared by all attackers
	REPEAT_STUN = 0.5, -- a skill landing twice in one combo; it also loses its pull, push and lift
	FALL_FASTER = 0.4, -- extra gravity for each second spent airborne in a combo
	ULT_SAFE = 5, -- seconds after an ultimate scene in which no other ultimate can catch the victim
	WAKE_IFRAMES = 0.5, MISS_RECOVERY = 0.3, MISS_RECOVERY_FROM = 10, -- skills with this much damage or more
	LOW_HP = 0.35, LOW_HP_ULT = 1.3,
	TELEGRAPH = 0.35, TELEGRAPH_ULT = 0.55, -- least startup for a skill of 10 or more damage, and for an ultimate
	BRAWL_HEAL = 4, BRAWL_HEAL_AFTER = 6, BRAWL_ESCAPE_REFUND = true,
	TAKE_TURNS = true, -- the order fighters are handled in alternates each step
}

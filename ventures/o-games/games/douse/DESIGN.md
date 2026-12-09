# Douse: design (2026-12-08)

The game Feras picked from idea run 1: "fire spreads through a building cross-section, aim a hose to put it out and save the cats". The bar is ventures/o-games/quality/game.md.

## Market check
- **Water vs Fire** (CrazyGames, Sep 2025): 9.1 rating from 10.4k votes. A top-down spray-and-upgrade arcade game. It shows portal players want fire-hose games with an upgrade loop. Its weak spots are no aiming skill, no physics and no triage.
- **Nuclear Blaze** (Steam, 96% of 782 reviews): a 2D firefighting platformer. It is the gold standard for how fire and hose should feel: backdrafts, water pressure, juicy flames. It is a $10 PC game; nothing on the portals plays like it.
- Other portal firefighting games are 3D simulators or obby clones, rated in the 6-7 range. There is a clear gap for a polished 2D skill game.
- **Originality:** Douse is not a platformer (that's Nuclear Blaze) and not top-down (that's Water vs Fire). You work a ladder truck outside a dollhouse cross-section, arc water through windows and doorways, and pick which fires to fight. The rescue mechanic uses the basket to reach cats at the windows.

## Core loop (one call-out, about 25-90 s)
1. The truck arrives with sirens on. The fire is already in 1-3 rooms and the building is shown in cross-section.
2. **Controls:** aim at a point and hold to spray (touch: hold on the fire). The ladder basket follows your aim height at ladder speed; W/S or the on-screen ladder buttons move it directly. The drive buttons (or A/D, or the P markers) move the truck between parking spots, and a waiting cat's icon sends the ladder to it.
3. **Water** comes out as a real stream: ballistic particles with gravity. It enters only through window openings, doorways, burnt-through holes and the roof. Glass windows break under the stream, and that feeds the fire oxygen.
4. **Fire spreads** on a 0.5 m grid. Each material has its own fuel, heat transfer is strongest upward, and wet cells resist ignition. Fire builds smoke in sealed rooms; their windows glow and throb. Opening one causes a backdraft flash, unless you cool it first by spraying the glowing glass (the smoke clears, then the glass gives).
5. **Cats:** when a cat's room is safe enough, the cat goes to a window. Park the basket there to rescue it. If the heat near a cat lasts too long, it bolts and is lost.
6. **Water tank:** spraying drains it and the pump refills it. On bigger call-outs a careless player runs dry; the tank and pump upgrades matter there.
7. **End of a call-out:** the fire is out (win), or property damage passes the limit (lost). Stars come from the % of property saved, and every cat you miss costs one star.

## Progression
| District | Setting | New hazard |
| --- | --- | --- |
| 1 Maple Lane | Dusk suburbs | Wood homes, curtains, cats |
| 2 Old Town | Evening | Shops and flats, gas canisters, sealed rooms (backdraft) |
| 3 Dockside | Night | Warehouses, oil drums (water spatters burning oil). The foam nozzle unlocks here. |
| 4 Skyline | Night | High-rises, wind, tall ladders. The fog nozzle unlocks here for wide cooling. |

- 10 call-outs per district, plus a daily call-out.
- **Upgrades** (cash): Pressure (range and power), Tank, Pump, Ladder (speed and reach).
- **Cosmetics** (unlocked by stars): truck paints and helmets.

## Art direction
- A warm "storybook dollhouse" look in cross-section: wallpapered rooms, furniture silhouettes, thick ink outlines.
- A night or dusk palette so the fire glows. Rooms char cell by cell.
- **Fire:** layered flame sprites with additive glow and embers.
- **Smoke:** soft puffs rising out of windows.
- **Water:** blue streaks, white splash, puddles, steam puffs.
- A detailed red ladder engine with flashing lights, a firefighter in the basket, and three cat coat types.

## Audio
- Recorded (Wyzowl SFX Kit, CC0): water splash, a hose loop built from grains of the recorded splash, drip under the steam, backdraft boom and whoosh, burn-through thump, blast slam, start drum, coins and register.
- Synthesised (plinkfx, CC0): siren, engine, glass, steam hiss, oil spatter, cat meows, UI and star sounds.
- Continuous beds: the hose hiss follows the spray and the pressure; the fire crackle and roar follow the total heat.
- Music: procedural, one song per district, with soft triangle and sine timbres to suit the storybook look.
- Exact files and licences: CREDITS.md.

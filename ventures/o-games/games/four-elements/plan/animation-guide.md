# Animation guide: how to build one move

For the four element streams (Fire, Water, Earth, Air) that rework every skill, ultimate and strike in parallel. The owner of quality, of the shared files and of the one Mac with Studio is the thread "Make all moves look epic". Written 26 Dec from what Gust Palm, the first Tempest and the hit-reaction fix taught us.

**What may still change** is marked "(may change)". Everything else is settled.

## 1. The bar

Feras, after playing: "some are nice, some are bad, but over all epicness still can be improved", "all air are bad", "all of them need work". The reference is The Strongest Battlegrounds. Keep the boxy Roblox bodies. No blood: sparks are white or the element's colour. No paid assets.

A move is not done until it closes five gaps:

1. **The whole body moves.** Wind up away from the blow, turn from the hips, arrive all at once, go past the mark, settle slowly. No arm left hanging sideways. Every move has its own silhouette at contact.
2. **The hit is held.** Both bodies stop on contact (`stop`, 0.06 to 0.13 s for skills, more for ultimates), then release.
3. **The victim reacts to this move**, not with a generic flinch: folded, lifted, spun, driven into the floor, and then bounces, slides or rolls to a stop.
4. **The arena keeps the damage** for a few seconds: slabs, cracks, grooves, scorched or soaked ground (`Scars`, `Grand.crater`, `Grand.cracks`).
5. **A close-up** on the great moments: ultimates always, skills only for the player who threw or took them.

Reference clips of the current level: `media/bench/gust-a.mp4` (Gust Palm, the level to match) and `media/bench/tempest-a.mp4` (first Tempest; its storm and victim are being redone, so copy its opening only).

## 2. Which way of animating

**Code poses, as "acts".** An act is a list of key poses in real seconds around the moment of contact, played by `Anim` on the R15 rig. Gust Palm was made this way and is the level to match. The other way in the plan, Studio's video-to-animation, has not been tried yet and needs Studio, so no stream uses it. (may change: if it wins the Tempest comparison, the owner converts acts afterwards; your poses, timing and effects stay.)

Two older systems are still in the code and still play every move you have not reworked:
- `Clips.luau`: poses in phases (0 to 1 startup, 1 contact, 1 to 2 active, 2 to 3 recovery). Still used for the airborne version of every move, for strikes without an act, and for shared clips (hurtR, hurtL, gut, launch, fly, lie, rise, guard, dash).
- `Epic.luau` LOOK entries, `Looks.luau` and `MoveFx.luau`: the old effects per move.

An act or look you add under the same id replaces the old one. Do not delete the old code; the owner removes it at the end.

## 3. Files: who may touch what

Each stream edits only its own three files. That is what keeps four streams from colliding.

| File | What goes in it |
|---|---|
| `src/client/fx/acts/<Element>.luau` | The element's acts: each attack and the reaction it causes |
| `src/client/fx/looks/<Element>.luau` | What each move draws: wind-up, contact, landing on a body, meeting a guard |
| `src/client/fx/scenes/<Element>.luau` | The element's ultimates as films (`Cine.add`) |

Also allowed: your element's own entries in `Clips.luau` for airborne versions, touching only lines of your element. Clips in `media/checks/<element>/`.

Everything else in `src/client/fx` is shared and edited only by the owner: `Anim`, `Show`, `Epic`, `Wind`, `Scars`, `Storm`, `Grand`, `Forms`, `Fx`, `Sfx`, `Palette`, `Director`, `Cine`, `Camera`, `Tempo`, `Quality`, `Lead`. If you need a new shared building block (say, a water whip that every Water move would use), write it as a local function in your looks file and tell the owner; it gets moved to a shared file later. Never edit `src/shared`, `src/server`, the HUD, menus or tests of other streams. Rules numbers (startup, damage, push) belong to "Build the fight rules": ask, don't change.

Branch from the newest `claude/project-thread-bdtuva` once it contains this guide (may change: until then from `claude/project-thread-5tcmu6`). One branch per element, one commit per move, message "Four elements: <Move> reworked".

## 4. The moves

Ids are the ones in `src/shared/content/Skills.luau`. Strikes are `<Element>Strike1` to `4`; the fourth is the heavy finisher.

- **Air:** GustPalm (done), Skystep, Crescent, Downburst, Deflect; ultimates Tempest (owner, in progress), Skybreaker, StormEye; strikes.
- **Fire:** EmberRush, FlareBurst, CinderKick, CometDrive, Backdraft; ultimates Inferno, Sunfall, Firebird; strikes.
- **Water:** TideWhip, Geyser, Slipstream, Undertow, TideShell; ultimates GreatWave, Abyss, Leviathan; strikes.
- **Earth:** StoneShot, Pillar, Bulwark, Quake, FaultLine; ultimates Upheaval, Mountainfall, Colossus; strikes.

Removed from the game, do not animate: Firebomb, SolarRing, FrostLance, Maelstrom, BoulderCharge, Cyclone, Vacuum. Defensive skills (Backdraft counter, TideShell shell, Deflect) arrive through the event "defend" with `kind`; they need a stance act and an answer when struck.

Order inside an element: the two skills a new player starts with, the strikes (they are seen most), the other skills, the ultimates last.

## 5. Building one move, step by step

1. **Read the move.** Its numbers in `src/shared/rules/Moves.luau` (startup, active, recovery, push, lift, knockdown, shape) and its one-line job in `Skills.luau`. The animation must tell the truth about them: a push of 90 throws far, a lift of 44 launches, a 0.12 s startup has no room for a long wind-up.
2. **Write the idea in one comment line** above the act, as a picture: "Coils until the back almost faces the enemy, then the whole body unwinds into one palm." If you cannot say it in a line, the silhouette is not clear yet.
3. **Pose the attacker** in `acts/<Element>.luau`, named exactly the move id:
   ```lua
   A.GustPalm = {
       stop = 0.1, foe = "GustFold", melt = 0.62, over = 0.45,
       keys = {
           T(-0.55, "out", root, waist, rightArm, leftArm, rightLeg, leftLeg, neck), -- wind-up
           T(0, "snap", ...),      -- contact: arrive all at once
           T(0.1, "lin", ...),     -- held
           T(0.17, "out", ...),    -- past the mark
           T(1.07, "io", ...),     -- settle
       },
   }
   ```
   Numbers: root `{ pitch, yaw, roll, x, y, z, off }` (pitch + leans back, yaw + brings the right side forward, z negative lunges forward, off 1 = feet may leave the floor), waist `{ pitch, yaw, roll }`, arm `{ raise, out, bend, twist, wrist }` (raise 90 = straight at the opponent), leg `{ raise, out, bend, twist, ankle }`. Time 0 is contact. Keys before 0 are squeezed into the move's startup, whatever it is; keys after run in real seconds, also past the point where the player has control again, and melt away when the fighter does something else. Eases: `lin`, `in`, `out`, `io`, `snap` (nothing, nothing, everything: use it into contact). Full list of fields (`stop`, `foe`, `way`, `spin`, `keep`, `loose`, `limp`, `melt`, `over`) at the top of `Acts.luau`; Gust Palm and Tempest there are the worked examples.
4. **Pose the victim** as a second act and name it in `foe`. `way = { { time, share } }` says how far along its throw the body is drawn at each moment, so it can stay stuck on the blow for the hold and then catch up. `loose` makes limbs trail. End it on the floor or on a knee, never back in the idle stance. For a knockdown move (`knockdown = true` in the rules) give the victim's act `lies = true` and end its keys flat on the floor: it then holds its last pose until the body rises, instead of being cut off by the shared "lie" clip.
5. **Look at it** with the pose sheet (section 7). Fix silhouettes before any effect.
6. **Effects** in `looks/<Element>.luau`: `START[id]` for the wind-up (air drawn in, ground cracking), `LOOK[id]` at contact even when it hits nobody, `LAND[id]` when it lands on a body (the star of the hit, the throw, the scar on the ground, the camera for the two involved), `STOPPED[id]` when a guard holds. Use section 6's blocks. `Epic.luau`'s GustPalm entries are the worked example.
7. **Defensive skills** (Backdraft, TideShell, Deflect): the stance is the act named after the move; the answer when a blow lands on it is an act and a `LOOK` entry both named `<Move>Answer` (for example `BackdraftAnswer`). Without one, the shared parry plays.
8. **The guarded version**: a stopped act for the attacker (`GustStopped`) and both sliding back.
9. **Airborne version**, if the move can be used in the air: an act named `<Move>Air` (for example `DownburstAir`), with its own `foe`, and `LAND`, `START`, `STOPPED` entries under that same name. Give every key of an air act root `off = 1`, or the body is pulled down to plant its feet. Without such an act the old clip in `Clips.luau` plays.
10. **Thrown things** (a boulder, a wave): the hit can land far away and late. Give the attacker's act `far` (studs, default 20) and `late` (seconds after contact, default 0.3) so the victim still plays this act's `foe`.
11. **Ultimates** are films in `scenes/<Element>.luau`: `Cine.add(id, { length, beats, rise, lift, caster, victim, shots, ... })`. Format at the top of `Cine.luau`, examples in `Scenes.luau` and `ScenesMore.luau`. The film's blows must fall on `beats`, because the server deals the damage there. Players outside the film see both bodies from their own camera, so the victim must visibly jolt on every beat (the hit fix handles the jolt; do not hide the bodies).
12. **Run the checks** in section 8, commit, and put the move in the queue for the Mac (section 9).

## 6. Shared building blocks

Always pass the element's look: `local look = Palette.of("Air", model)`. Colours, textures and sounds come from it (`look.ink[1..5]` white-hot to ash, `look.edge`, `look.soft`, `look.shade`, `look.spark`, `look.tex`, `look.sound.inhale/crack/rush`). Never write a colour, texture id or sound name inside a move: shop themes repaint a fighter by swapping this table. (may change: the shop stream is adding a hook so older blocks such as `Grand` also follow the wearer.)

- **Poses and bodies:** `Anim.act(model, name, lead, to)`, `Anim.offset(model, by)` to draw a body away from where the rules have it, `Anim.freeze(model, t, shake, wait)` hit stop on one body, `Anim.jolt`, `Anim.recoil`, `Aura.ghosts`, `Aura.surge`, `Fx.flash`.
- **Air you can see:** `Wind.arc`, `cuts`, `streaks`, `star` (the hit star), `dust`, `leaves`, `haze`, `gust`, `lane`, `flatten`, `tumble` (a thrown body bouncing and sliding), `Storm.rise` / `Storm.wake`.
- **Large layered effects for any element:** `Grand.blast`, `pillar`, `shock`, `sparks`, `body`, `smoke`, `glow`, `flare`, `light`, `debris`, `crater`, `cracks`, `ribbon`, `sun`, `serpent`, `bird`.
- **Great shapes:** `Forms.tide`, `twist`, `spike`, `tower`, `march`, `ring`, `rock`, `giant`, `bolt`, `orb`; `Epic.burn`, `blade`, `pierce`, `march`.
- **What stays on the ground:** `Scars.slab`, `chunk`, `crack`, `swept`, `groove`, `rubble` (made of the floor it came from, eight seconds, forty pieces at most).
- **Camera:** `Director.coil`, `face`, `thrown`, `launch`, `contact`, `wide`, `orbit`, `whip`. Only for the player who threw or took the move (`yours(model)` pattern in `Epic.luau`); others keep their own camera. `Fx.kick` (shake) and `Fx.punch` under the same rule.
- **Sky and time:** `Sky.dim`, `Sky.veil`, `Sky.mood`; `Tempo.after`, `Tempo.run` for anything timed (never `task.delay` for effects: Tempo slows with the picture); `Card.show(name, colour, time)` for an ultimate's name.
- **How much to draw:** `Quality.n(count)` for every particle or piece count, `Quality.at(level)` to skip detail, `Quality.calm` is reduced motion.

## 7. Looking at a move without Studio

**The film (use this first).** It runs the real client on the pretend Roblox of `tests/match` and draws bodies, throws, hit stop, effects and the game's own camera, as a contact sheet or a video. Made by the Air stream; checked against the Studio recording of Gust Palm, which it matches in poses, throw and timing.

```sh
mkdir -p /tmp/film && (cd /tmp/film && npm i three)        # once
lune run tools/film/film.luau GustPalm /tmp/a.json gap=6 who=me
node tools/film/film.cjs /tmp/a.json /tmp/a.png from=-0.15 to=1.3 frames=12   # also cam=side|front, video=out.mp4, slow=
```

Light, colours and soft textures are only close to Roblox's. Judge shape, timing, place and camera here; the finish, sound, frame rate and phone readability wait for the Mac.

**The pose sheet (for posing quickly).**

```sh
lune run tools/poses/dump.luau > /tmp/poses.json
node tools/poses/sheet.cjs /tmp/poses.json GustPalm /tmp/gust.png -0.2 0.6 8 0.2
#                                          name     picture      from to frames startup
```

It draws the act frame by frame on a boxy figure, from the side and from three-quarters, with the opponent (grey) six studs ahead playing the `foe` act from contact. Open the picture and judge: is the wind-up readable, is contact one clear line, does anything pass through the body, does the victim's pose belong to this blow. Clips work too (`... hurtR out.png`, phases 0 to 3).

What it cannot show, and so must wait for the Mac: the throw of the body, effects, camera, sound, loose limbs, frame rate, and how it reads at fight distance on a phone. The figure's proportions are close to the Roblox body, not exact. Treat it as a silhouette check.

Also without Studio: `tests/all.sh` (everything) or `tests/all.sh match`; `lune run tests/syntax.luau` if present; `rojo build places/match/default.project.json -o /tmp/m.rbxl` must succeed.

## 8. Checklist for one move

Poses
- [ ] Wind-up goes away from the blow; contact is reached with `snap` or `in`; held; overshoot; slow settle
- [ ] Hips and waist turn; it is not an arm moving on a still body
- [ ] The contact silhouette is different from every other move of the element
- [ ] The victim's reaction belongs to this move and ends on the ground or a knee
- [ ] Works for startups from 0.1 to 0.4 s (the wind-up is squeezed, not cut)

Truth
- [ ] Shows what the rules do: direction and size of push and lift, knockdown, launch, area, range
- [ ] Guarded version exists; airborne version exists if the move has one
- [ ] Every hit that costs health moves the victim visibly, also seen by a third player

Arena and camera
- [ ] Leaves something on the ground for a few seconds
- [ ] Close-up or camera move only for the two involved; reduced motion (`Quality.calm`) stays calm
- [ ] No white frame longer than two frames, no black frame, nothing red that reads as blood

Scale
- [ ] All colours, textures and sounds from `Palette.of`
- [ ] Works from fighter models and positions only: twelve fighters, several casts at once, a fighter leaving mid-move
- [ ] Counts go through `Quality.n`; effects end by themselves; nothing left in `workspace` after ten seconds
- [ ] Tests pass, the three places build

## 9. Getting it checked in Studio

There is one Mac. Do not ask Feras for it. Send the owner thread: branch, commit, the move ids, and what you are unsure about. The owner runs batches on the Mac (two real players with network delay plus a third screen, phone emulator, twelve fighters, reduced motion, frame rate), reviews the recording frame by frame against Gust Palm, and sends back notes or merges. Keep building the next move meanwhile; do not wait.

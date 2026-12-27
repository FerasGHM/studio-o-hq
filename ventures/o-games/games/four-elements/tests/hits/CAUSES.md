# What the bot fights found

Version tested: f71c35e (the build branch, 26 Dec, 20:20 UTC). 80 random fights of 25 s, seeds 5000 to 5079, 3,222 hits.
Counts are how often the judge saw it on some screen; "at" is the second in that fight.

Look at any moment picture by picture:

    lune run tests/hits/look.luau fight <seed> - <screen> <fighter> <from> <to>

Judge the same fights again after a fix: `lune run tests/hits/many.luau 5000 8 25` (or `tests/hits/batch.sh <folder> 5000 20 25` on every core).
A changed game plays a seed differently, so compare the counts, and use the seeds only on the version above.

## Drawing (src/client/fx)

| # | What a player sees | Cause | Seen | Look at (seed, screen, fighter, second) |
|---|---|---|---|---|
| A1 | A fighter does a move and the body does nothing; Firebird crosses the arena at 110 studs/s like a teleport | Backdraft, Tide Shell, Deflect, Firebird and Sunfall have no pose in Clips or Acts, on the ground or in the air | 346 | 5001, 1, 1, 115.30 (Firebird) |
| A2 | After a perfect guard the attacker finishes the swing as if nothing happened, though stunned for 0.8 s | `Show.perfect` only animates the defender | 243 | 5014, 1, 2, 109.40 |
| A3 | A fighter who escapes slides 7 to 10 studs in the standing pose | `Show.escape` stops the pose and plays no dash; the body moves at 72 studs/s | about 200 | 5000, 3, 3, 106.80 |
| A4 | A dash of another player: pose first, then the body slides without it | The body arrives 0.12 to 0.4 s after the event; the dash clip is over or replaced by a strike. Lead is used for blows only | about 140 | 5000, 3, 1, 125.07 and 5001, 2, 1, 121.62 |
| A5 | A thrown victim plays the landing 5 to 10 studs up | `r.clip.land` looks at the floor under the real, late body while Lead draws it in the air | 46 | 5011, 2, 1, 105.06 |
| A6 | Hit again in the air: nothing visible happens | The same pose starts again from the same picture (launch after launch, knockdown after fly) | 44 | 5009, 1, 1, 112.83 |
| A7 | Knockdown by Quake on another screen: the body stays on the ground | The real body still stands on the floor, so the sink of the fly pose hides the lift | 23 | 5060, 1, 6, 102.94 |
| A8 | Push of a chain's last strike or a Gust Palm seen late or half | A new blow starts a new Lead from the real body and forgets the push that has not arrived yet; Lead.PATIENCE (0.6 s) gives up before a slow connection delivers | 55 | 5002, 1, 4, 115.18; older version: 4013, 1, 2, 122.5 to 123.0 (the body jumps 17 studs) |
| A9 | A body jumps 4 to 15 studs when a scene, a splat or an escape begins | `Anim.settle` drops the lead in one picture; let it run out over about 0.15 s | 16 | 5001, 3, 2, 115.95 |
| A10 | Victim of a strike folds like under a Gust Palm | `Anim.striking` takes the nearest striking Gust Palm, not the one who hit; the event has `from` | 11 | 5023, 1, 2, 116.50 |
| A11 | A knocked out body lies down in the air | `ko` plays "lie" after 0.55 s whatever the height | few | seeds of 8 and 12 fighters |
| A12 | After a push a fighter is shown up to 18 studs beside where they really stand, for up to a second; blows pass through them or hit from nowhere, then the body slides across | `Lead.off` waits for the real body to come within 0.8 studs. A body that was pushed less far, or walks or is thrown elsewhere, never does, so it is held until LONGEST. Letting go `stop` + 0.05 s after the body first moved brings 67 cases in 10 fights down to 8 (diff below) | 67 in 10 fights | 5000, 1, 2, 101.43 to 102.67 |

A12, tried and measured in `src/client/fx/Lead.luau`: remember `wentAt = now` when `went` first becomes true, and add `or (l.wentAt and now - l.wentAt > l.stop + 0.05)` to the condition that sets `l.let`.

## Camera (src/client/fx/Director, common/Camera)

| # | What a player sees | Cause | Seen | Look at |
|---|---|---|---|---|
| C1 | On hits the view swings 30 to 130 degrees aside and back within 0.7 s | `contact` (0.2 s, every heavy hit) and `launch` (0.5 s) take the camera to the side and home again | 373 | 5000, 3, 121.32 |
| C2 | Cuts of up to 148 degrees in one picture | `Director.play` swaps the path at once while the old shot still has weight, also on its way home; `face` begins with a jump | about 400 | 5002, 1, 101.80 to 102.22; 5000, 3, 121.18 |
| C3 | The view snaps round when the opponent changes | `Camera.fight` looks straight at the new one; up to 64 degrees in one picture | 157 | 5000, 3, 102.52 |
| C4 | A shot starts twice or is cut by the next | No least time between shots; the same move's shot plays again when the server confirms it; launch is followed by chase | 69 | 5000, 2, 123.99; 5019, 1, 122.50 |

Suggested: start every shot from where the camera is now; let `contact` only zoom; at most one sideways shot every few seconds; turn to a new opponent over about 0.25 s. Scene cuts may stay.

## Connection and bodies (src/client/common, src/shared/body, src/server)

| # | What a player sees | Cause | Seen | Look at |
|---|---|---|---|---|
| N1 | A fallen fighter stands up where they fell, then leaps up to 50 studs | On other screens the respawn event arrives 0.35 to 0.45 s before the body does | every respawn with delay | older version: 3003, 1, 4, 124.1 to 124.6 |
| N2 | Hit, loses health, is not thrown (team fights) | `Push.step` stops ANY push at Push.NEAR in front of the locked opponent. It is meant for the fighter's own lunges and pulls, but a blow from a second attacker towards the locked one is stopped too: 0 of 19.8 studs | 36 | 4033, 4, 4, 115.97 (Gust Palm); 4029, 2, 2, 102.40 (Comet Drive) on this version with "mode" unset; 5002, 3, 3, 112.19 |
| N3 | Own hurt pose lasts 0.05 s and an attack plays over it, though stunned | A snapshot older than the hit puts Guess back from "stun" to "startup" | 1 per about 1,500 hits | 5032, 1, 1, 120.16 |
| N4 | The attacker sees the victim react up to 0.3 s after the blow lands | Travel time; the attacker's own screen could play the hit at once and wait for the server only for health | 66 | 5000, 4, 1, 120.32 |

To check in Studio: the space bar still jumps while stunned or lying (JumpPower stays 58); a raised Bulwark wall inside a victim.

## State after the night of 26 December, and what came later

Fixed and confirmed by the same 80 fights: A2 to A6, A9 to A12, C1 to C4, N1 to N3. A1 is solved by the element
branches' own poses, A7 by eddc9fa (an act may shape its victim up to 0.6 s after contact), A8 by half (a lead waits
0.8 s). N4 stays on purpose.

| # | What a player sees | Cause | State |
|---|---|---|---|
| R1 | A blow is drawn right through an opponent and nothing answers (the "pillar going through the player") | The rules are right: the opponent is safe just then (casting an ultimate, dashing, standing up), or a raised wall takes the blow. Nobody was told | events `safe` and `wallhit` (dd71424), drawn since cd83dfd |
| C5 | The view crosses the arena in 0.1 s when an opponent runs past, or when an ultimate starts | `Camera.fight` had no top speed, `Director.orbit` started on the far side, `Director.fit` had no top speed | 3f79cfe: 2.1 to 0.5 a fight |
| C6 | With the elements' new looks: a special shot every 2.3 s, a cut to the other side every 7 s | Shots stand on `side` of the attacker's direction; if that is the opponent, it is the other side | 380424b: 9.2 to 3.0 cuts a fight, the rest are ultimates |
| A13 | A body hit in the middle of a throw snaps up to 6 studs | `react` pins it where that throw would end, not where it is drawn | 380424b |
| A14 | A body slides at over 48 studs/s with no pose | The dash or rush has played out before the late body sets off | 3f79cfe |
| C7 | In a crowd the view flips between two opponents within 0.13 s | `aim()` chooses again every 0.12 s and the direction of the stick weighs more than the present opponent | 1289304: 2.2 to 0 a fight in the 16 fights that flipped most. 7755658 alone is not enough: with it the merged build 52b9e29 still flips 0.85 times a fight |
| N5 | Someone just back from a knockout strikes, and leaps 6 to 85 studs across the arena | Any event about a fighter on the way back showed them at once, so also their own first strike, while the body still lay where it fell | proposal last-teleports.diff: own moves wait for the body, blows by others still show it |
| A15 | A body 5 to 11 studs from its real place crosses half of that in one picture (escape, end of a throw) | `Lead.off` and the pin let go by a share of the distance, with no top speed | same diff: `QUICKEST` 105 studs/s in Anim |
| A16 | An ultimate ends and the victim is thrown by somebody else's blow close by | `cineend` did not say whose act shapes the fall | same diff: `Anim.by` |
| A17 | A strike slides: 7 to 15 studs with the feet close together | The running legs of a late dash covered the strike's own lunge, which is far wider (Water's first: about 110 degrees) | same diff: the strike's legs win from just before contact |
| A18 | A slide with no pose while guarding, after a swap, in the air behind a Skystep | The rule of A14 left out guard and air | same diff |
| A19 | A body stands still up to 1 s while its owner walks off, then is drawn after them | The Lead waited for a push that a wall or a guard had stopped | same diff: let go when the body goes another way after 0.5 s, or strikes |

Left after 240 new fights (seeds 12000 to 12239), all small: a body drawn 2 to 5 studs beside the real one for more than
0.7 s with slow connections (0.5 a fight); PillarThrown and the escape dash jump 4 to 5 studs in one picture (0.3); a
dash or lunge without its pose (0.4); an ordinary shot turns the view up to 38 degrees and back (about 3).

Merged build 52b9e29, 224 new fights (seeds from 13000): hits and camera as before the merge. In the shots of ordinary
moves both fighters stay in the picture (worst: TideWhip 5% of its pictures, the own body); the close-up of a face before
an ultimate leaves one out on purpose. A first count blamed Downburst: that was the test's floor, which lay four studs
under whatever a ray started from. `screens.luau` now has a real floor; other tests that use the default of
`tests/match/roblox.luau` without `w.floorY` can be misled the same way.

last-teleports.diff over 200 fights with the seeds of 7428a39: moves without a pose 0.51 to 0.14 a fight, jumps 0.34 to
0.21, everything else level. What is left of the jumps is mostly 4 to 5 studs in one picture; bigger ones came at 12
moments in 200 fights: 4 of them the own body put back after a knockout, the rest a body that turns round (escape, first
strike, end of an ultimate) in the very picture in which it is still drawn beside its real place. Whether real Roblox
shows that turn in the same order is to be seen in the Studio recording.

## The first recording in real Roblox (27 December, build 9b9fa31, three players, 0.1 s lag)

Video and list: media/checks/hits on claude/four-elements-hits. No red errors, 55 to 60 pictures a second.

- 786 of the 798 "no reaction" cases are false: Studio's judge was never given the acts, so it did not know the new
  poses' names. The other 12 are the air forms of Earth's strikes (EarthHammeredAir and so on), also hurt poses. So
  no blow without a reaction is left in the list; what was cut off in round 6 is unknown.
- Of 26 camera leaps, 17 were looked at on film: most are plainly cuts of an ultimate or a comeback after a knockout.
  Three could not be settled from the film: round 2 at 20.80 and 23.44 s, round 6 at 24.03 s, all on screen 1.
- Jumps of a body after a dash are read before the picture's own correction. The judge now reads just after the picture
  is drawn, with the root attachment's shift.

| # | What a player sees | Cause | State |
|---|---|---|---|
| C8 | An ultimate's first close-up shows an arm or a body instead of the face; seen on film in Eye of the Storm (round 5, 20.9 s) and Inferno (round 2, 4.2 s) | `Director.face` stands in one place, whatever is raised or stands in between | proposal clear-close-ups.diff: the lens takes the nearest place from which the face is free |
| C8b | C8's first cure, filmed on the Mac: at 3 studs Inferno and Mountainfall still hide the face, Abyss jumps from side to front | The lens moved on whenever an arm came up, knew nothing of flames or of a head that turns, and at 3 studs the opponent stands where the lens must | first cure taken out of the build again (37bd95d); passed in Studio, f4933b1 on 5tcmu6 (glow and smoke of the hidden body are off too), waits for the build; 44 bot fights on it: no body stays invisible, face hidden 0.09 a fight: one place chosen at the start from the act's coming poses (`Anim.foresee`), flames and the head's facing counted, whoever stands between left out of the close-up |
| C9 | The view swings 25 to 40 degrees aside and back when some skills begin | `Director.coil` followed the chest, which swings with the wind-up | same diff: it follows where the body stands |

The cloud test missed both because its heads, chests and hands never followed the pose. They do now (screens.luau, with
the joints worked out in lens.luau), so camera counts from before this change cannot be compared with later ones.

Close-ups without the Mac: tools/film draws them (`before=0.9 time=0.1`, then film.cjs `from=-0.7 to=-0.1`); its pictures of
C8's first cure matched the Mac's film. In 44 bot fights hidden faces: 0.34 a fight without a cure, 0.05 with the first,
0.07 with the second. The count only asks for the middle of the head, so the two cures have to be told apart by eye.

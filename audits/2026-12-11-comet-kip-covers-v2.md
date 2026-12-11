# Audit: Comet Kip cover options v2 (blind)

Date: 2026-12-11. Auditor: independent, blind. Inputs: only /tmp/blind/option1-4 (landscape 1920x1080, portrait 800x1200, square 800x800). No other repo files read.

## Method
- Downscaled with PIL (LANCZOS): landscape to 240x135, portrait to 120x180, square to 150x150. Viewed each set side by side in a grid, plus a 2x2 landscape grid at 240x135 and a 960x540 grid for detail. Working files are in /tmp/audit_thumbs/.
- Bar: top 20% thumbnail CTR in category, read at a glance at 240x135 through character, action and contrast. Must show the real game, with no text beyond the title.

## Neighbours (PROVISIONAL: covers not seen)
- Best-fit category: **Casual** (secondary: Skill). Puzzle was ruled out.
- WebFetch of crazygames.com/c/casual gave these top titles: Bid Boss, Blombo.io, Ragdoll Archers, Piece of Cake: Merge and Bake, Piles of Mahjong.
- WebFetch of crazygames.com/c/skill gave these top titles: Word Wipe, Airplane Flight Pilot Simulator, Gin Rummy Mania, Space Waves, European Basketball Championship.
- The pages exposed only one cover URL each (Bid Boss, Word Wipe). WebFetch on both imgs.crazygames.com URLs returned a server error. **I could not see any real neighbour cover.** The comparison below therefore uses general knowledge of the portal's top tiles, which tend to be saturated, often 3D-rendered characters with a big expressive face, a strong pose and a bold logo. Space Waves (Skill) is the nearest thematic neighbour: neon, space, a simple icon-like player. Treat every "top 20%" call below as provisional.

## Scores (1-10)
| Option | Readability @240 | Character appeal | Action | Contrast / stand-out | Honesty | Total /50 | Top 20% plausible? |
|---|---|---|---|---|---|---|---|
| 1: big comet, warm trail, 2 mines, stars, flag planet, brown-grey bg | 8 | 7 | 7 | 5 | 6 | 33 | Unlikely: the muddy brown-grey background goes flat beside saturated tiles. There is no hop arc or orbit for Kip, so it reads as a "flying ball", not the orbit-hop mechanic. The flag planet is cropped hard in portrait and square. |
| 2: small comet between two orbit rings, orange planet, purple bg, big title | 4 | 4 | 5 | 5 | 9 | 27 | No. It is the most faithful to gameplay, but Kip is roughly 15 px wide at 240x135, so the face disappears. It reads as a level screenshot. |
| 3: big comet, cyan trail, dotted hop arc to flag planet, black hole, purple ringed planet, teal-blue bg | 8 | 7 | 8 | 6 | 9 | 38 | Borderline. Best "real game" story (arc, black hole, orbit). However, the green flag planet sits on a teal background with low hue contrast, and there are no stars or mines. |
| 4: big comet, curved white trail, dotted arc, star, mine, flag planet in ring, magenta-purple bg | 9 | 7 | 8 | 8 | 8 | 40 | Plausible but not assured. The green planet against magenta is complementary and pops. The white face on purple is the strongest figure-ground of the four. The goal, the reward and the hazard all read. |

Shared weakness: Kip's open "o" mouth reads as startled or passive rather than joyful or determined. That costs character appeal against top casual covers, which use big emotional expressions.

## Verdict: PASS (conditional)
- **Winner: Option 4.** Runner-up for the A/B test: **Option 3**, which has the black hole as its distinct hook.
- Condition: the top-20% claim is provisional, because no neighbour cover was viewed. Confirm it with CrazyGames' own thumbnail CTR or A/B data after launch.

## Fixes for Option 4 (max 3)
1. **Expression and pose:** change the "o" mouth to a wide, excited grin (or a determined smile with brows), and tilt Kip forward along the arc. This is the biggest CTR lever.
2. **Add the black hole:** place a small, clearly ringed black hole below the dotted arc, between Kip and the mine. It is the game's most distinctive hazard and adds stakes. Keep it small so the focal point stays on Kip.
3. **Make Kip pop more:** add a light vignette and darken the background corners, and give Kip a slightly larger soft glow. At 240x135 the lower-left trail and Kip should be the brightest area. Check that the portrait and square crops keep the flag planet whole.

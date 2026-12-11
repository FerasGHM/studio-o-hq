# Audit: Comet Kip cover variants (A / B / C) against the CrazyGames bar

Date: 2026-12-11. Auditor, independent, judging blind.

**Verdict: FAIL.** No variant would plausibly reach the top 20% for thumbnail click-through. If one must ship now, use **B** (magenta). It is the least weak, but it does not pass.

## Bar

From the studio's quality file: CrazyGames scores thumbnail click-through, and the cover must be in the top 20% of its category. The winner must read at a glance at grid-tile size (character, action, colour contrast) and must show the real game.

## What I could and could not get (read this first)

- **Category list: fetched.** I used WebFetch on https://www.crazygames.com/c/puzzle (stored copy retrieved 2026-12-10). The top 5 in page order are:
  1. Mahjongg Solitaire (https://www.crazygames.com/game/mahjongg-solitaire)
  2. Hidden Objects (https://www.crazygames.com/game/hidden-objects)
  3. Piece of Cake: Merge and Bake (https://www.crazygames.com/game/piece-of-cake-merge-and-bake)
  4. Piles of Mahjong (https://www.crazygames.com/game/piles-of-mahjong-jhb)
  5. Mergest Kingdom (https://www.crazygames.com/game/mergest-kingdom)
- **Cover image URLs: got them** from each game page's og:image:
  - https://imgs.crazygames.com/games/mahjongg-solitaire/cover_16x9-1707829450935.png
  - https://imgs.crazygames.com/hidden-objects_16x9/20261130032404/hidden-objects_16x9-cover.png
  - https://imgs.crazygames.com/piece-of-cake-merge-and-bake_16x9/20260812042932/piece-of-cake-merge-and-bake_16x9-cover
  - https://imgs.crazygames.com/piles-of-mahjong-jhb_16x9/20250203080756/piles-of-mahjong-jhb_16x9-cover
  - https://imgs.crazygames.com/mergest-kingdom_16x9/20251124121228/mergest-kingdom_16x9-cover

  Each URL takes the query `?metadata=none&quality=100&width=1200&height=630&fit=crop`.
- **Cover images: NOT fetched.** WebFetch returned a server error for three of these image URLs (Mahjongg, Hidden Objects, Mergest Kingdom). The shell proxy refuses imgs.crazygames.com (HTTP 403). So **the planned mixed grid of 3 candidates + 5 neighbours could not be built**, and I have not seen the neighbours' covers. In the comparison below, anything about them is an inference from the titles and genres (mahjong tiles, merge and bake, hidden-object scenes, a merge kingdom), not an observation. Treat the "against the neighbours" scores as provisional.
- **Category fit:** the top 5 in Puzzle are mahjong, merge and hidden-object games. STORE.md tags Comet Kip as Arcade, Skill, One Button, Space, Casual. Comet Kip's real neighbours may be in Casual or Arcade, which I did not audit.
- **Blindness was partly compromised.** While looking for the quality bar, I read `games/comet/store/STORE.md`, which says variant B was picked by an earlier blind test. I scored on what I saw at tile size, and B still wins only narrowly, but you should know I saw that note.

## Method

- I made 240x135 copies (Lanczos) of each 1920x1080 landscape cover and laid them out in a grid at 1:1, in shuffled order (A, C, B). I judged at that size. I also looked at 960x540 copies for detail.
- To check honesty, I pulled frames from `preview-landscape.mp4` at 1 s, 4 s and 8 s: levels 1-8 "Minefield" and 1-5 "Big Swing".
- Thumbnail metrics (mean luminance and saturation, on a 0-255 scale):

| Cover | Mean luminance | Luminance spread | Mean saturation |
|---|---|---|---|
| A | 71 | 41 | 109 |
| B | 67 | 41 | 146 |
| C | 55 | 43 | 168 |

- Size at 240 px: Kip's head is about **19 px** wide (eyes about 3 px), and the title is about 21 px tall.
- Files are in /tmp/cover_audit/: `grid-1x.png`, `thumb-*.png`, `med-*.png` and `frames.png`.

## What the three variants are

All three share one composition. The title "Comet Kip" is at the top. A small white comet (Kip) with a tail sits in the centre, and two stars lead to a green flag planet in a dashed orbit on the right. A second planet in a dashed orbit is at lower left, with a hazard below the centre. The variants differ only in palette and props:

- **A:** dusty violet to teal background, with a brown-orange corner. Purple cratered moon. Red mine.
- **B:** magenta to purple background. Orange planet. Red mine. This is also the opening frame of the preview video.
- **C:** dark teal to navy background. Striped lilac planet. Black hole instead of the mine.

They are palette swaps, not real alternatives, so a test between them can only tell us which background hue wins. It cannot tell us whether the cover concept works.

## Scores (1-10, at 240x135)

| Criterion | A | B | C |
|---|---|---|---|
| Readability at thumbnail size | 5 | 6 | 5 |
| Character appeal | 5 | 6 | 5 |
| Sense of action | 3 | 3 | 4 |
| Colour contrast vs top-5 neighbours (provisional) | 4 | 6 | 5 |
| Honesty (real game shown) | 8 | 9 | 7 |
| **Average** | **5.0** | **6.0** | **5.2** |
| Plausibly in the top 20% for click-through? | No | No (closest) | No |

Notes:

- **Readability.** The title reads clearly on all three. Everything else becomes a cluster of small dots. Kip's face, the cover's one emotional hook, is 3-pixel eyes on a 19-pixel blob. B separates best: the white comet, orange planet and green planet all hold against magenta. On A, the purple moon sinks into the violet background. On C, the black hole is a dark dot on a dark field and reads as a hole in the image, and the teal tail fades into the teal background.
- **Character appeal.** Kip is cute up close but too small, and its face has no expression of effort, joy or fear. Neighbours in casual and puzzle tiles usually lead with a big face or a large, chunky prop. That is an inference, since I could not see them.
- **Action.** The scene is static and centred, with lots of empty space. Nothing says "tap to fling", and there is no near-miss or tension. The red mine and black hole sit away from Kip's path, so they add no threat. C's black hole gives a little intrigue.
- **Contrast against the neighbours.** The likely neighbours are bright, warm and high-key: mahjong tiles, pastries, merge boards. A dark space tile could stand out in that grid, but only if it is vivid. C is the darkest (luminance 55) and A is the dullest (saturation 109). B is the only one with a distinct, saturated hue. I could not verify any of this against the real neighbour covers.
- **Honesty.** All three use the real game art: the planets, dashed orbit rings, flag planet, stars, mines and Kip all appear in the gameplay frames. Kip is enlarged several times compared with gameplay, which is acceptable staging. B matches the video's first frame and the world-1 look, so it scores highest. The black hole on C is a later-world mechanic shown as the main hazard, which is a slight stretch.

## Verdict

**FAIL.** No variant meets "reads at a glance: character, action, contrast" at 240x135. The shared composition is the problem, not the palette, so choosing between A, B and C will not get the game into the top 20%. If launch cannot wait, ship **B** and plan a re-test of the cover.

## Fixes that would most raise click-through, in priority order

1. **Make Kip the hero, at 2.5-3x the current size.** Aim for Kip's head at least 50 px wide on a 240-px tile, roughly a third of the tile's height. Give it a strong expression (wide eyes and an open "wheee" mouth, or a gritted-teeth near miss). Add a thick light outline or rim glow so it holds on any background. Shrink the title by about 20-30% to make room; CrazyGames also shows the name with the tile.
2. **Show the one-tap moment, with stakes.** Show Kip as it releases from a glowing orbit, with a curved motion trail along a dotted arc ending in the flag planet's ring. Put a mine or black hole right next to the path (a near miss) instead of in empty space. Crop tighter: 3-4 big elements, not 7 small ones, and no dead centre. A small tap or "TAP!" cue is optional.
3. **Raise brightness and saturation, and test real alternatives.** Keep B's magenta, but lift the background (mean luminance about 67, aim for at least 90), with a bright, saturated core behind Kip. Then make 3 variants that differ in **composition, pose and crop**, not palette, for example: a Kip close-up, the slingshot arc, and a near miss with a black hole. Judge them in a real grid against the downloaded neighbour covers. That needs imgs.crazygames.com allowed in the network settings, or the covers saved by hand.

## Sources

- https://www.crazygames.com/c/puzzle (WebFetch, stored copy, 2026-12-10 11:07 UTC)
- The five game pages and og:image URLs listed above (WebFetch, 2026-12-10 12:48 UTC). The image files themselves could not be fetched.
- Local files: `ventures/o-games/games/comet/store/cover-{a,b,c}-landscape.png`, `preview-landscape.mp4` and `STORE.md`.

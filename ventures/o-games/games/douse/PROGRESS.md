# Douse: builder progress notes

## 2026-12-12: gate-5 re-gate prep (task 19, re-gate task 23 due 15 Dec 12:00 UTC)

Evidence for everything below is in `tools/evidence/gate5/`. The gate-4 build (`1be67ea`) was re-probed with the same scripts for A/B (`ab-old-1be67ea/`). Auditor probes were copied unmodified to `tools/probes/g5/`.

### Should-fix 1: curve and campaign
- **Fire randomness is now seeded** (`src/sim.js`). The game passes a random seed for each attempt. A sim created without a seed takes the next seed of a fixed sequence, so every Auditor probe reproduces exactly from run to run, while each of its N games still sees a different fire.
  - The first version used one default seed for every sim, so the bots replayed the same fire N times. The A/B pass caught this: Bookshop fell to 16/30 and 8 call-outs had no 3-star run. It is fixed, and the balance below was re-done on varied fires.
- **Curve.** `tools/balance.mjs`, skill 0.6, district gear, N=30 on varied fires. D1 88.8%, D2 85.0%, D3 84.3%, **D4 73.0%** (target 70-85). The Auditor's own `probe-curve` at N=30 (`final/curve-sum.txt`) gives D1-D4 89/89/87/**74%** for the skill-0.6 district-gear row; skill 0.6 with no gear gives 89/83/65/46. The curve between D1 and D3 is flatter in the Auditor's seeds than in mine.
- **Campaign.** The median of 4 skill-0.6 campaigns is **53 attempts**: 47 (`probe-campaign`, unmodified), plus 55, 56 and 51 (`tools/campaign.mjs`, seeds 2-4). Gate-4 build: 41.
- **Loss line.** `lim = 44 - 3.0*w - 0.5*wi + CALIB[3]`. The 3-star floor is now s0+9. A 4th CALIB entry eases the loss line for single call-outs where a clean run's saved% band is narrow.

### Should-fix 2: tick placement
Ticks are drawn at their thresholds, and the middle tick hangs below the bar. `tools/probe-tickdom.cjs` measures the real DOM on all 40 call-outs at both 390x844 and 1280x720. It finds 0/80 views with a tick more than 1 point off (largest 0.76), and 0/80 views with overlapping tick boxes.

Two gate-4 checks now give false results:
- `probe-tickpos` re-implements the old showHud spacing, so it still reports offsets.
- `probe-ui3` E compares only horizontal centre gaps, so it ignores the lowered middle tick.

### Should-fix 3: 3-star reachability
- `probe-3star` (unmodified): **no call-out without a 3-star run**.
- `tools/star3.mjs` gives per-call-out detail.

### Should-fix 4: stale failing frame
- `probe-glass4`: 0 stale frames in 0/200 runs at skill 0.6 and at skill 1.
- Gate-4 build: 794 and 1163 frames.

### Should-fix 5: 3-7 canister flash at 3 s
- `probe-counter` at 3 s: 0 call-outs with only a backdraft outcome.
- Gate-4 build: 1.

### Bookshop (gate-4 row 1)
- `probe-bookshop`, district gear, bot from 1.5 s: 29/30 wins.

### Audio (must-fix 1, measurable part)
- In-game loudness is measured with BS.1770 K-weighting, captured from the WebAudio output (`tools/loudness.cjs` + `tools/lufs.py`). Every sound, both beds and all 4 music cues sit within ±3 LU of the SFX median (about -28) in two independent runs. Report: `loudness.txt`.
- Still open: a recorded meow, and a logged human listen at default volume. Neither can be done in the sandbox.

### Covers (Cover row)
There are 3 distinct concepts, each in all 3 CrazyGames sizes:
- (a) an orange cat in peril, with fire closing in;
- (b) the firefighter spraying, with a cat in danger;
- (c) a night tower, with the ladder up to a calico cat.

They are rendered by the game itself through a cover-only close-up camera (`window.__coverCam`), with no HUD and no in-world text. At the 240x135 thumbnail the cat is about 46-57 px tall and its head about 25-30 px. See `cover-thumbnails.png`.

### Unchanged across the A/B
- Idle loses 40/40.
- 0/40 call-outs lose a cat before the player has control.
- Hint order on 1-1 is unchanged: the spray hint at 3.7 s, then the glowing-window toast at sim t 7.0, on both desktop and phone.
- The failing-glass warning leads every heat break by 2.8 s or more.
- Portrait framing is the same or better (844x390: 4/40 against 5/40).
- e2e passes 22/22, and there are 0 page errors.

### Blockers outside the sandbox
- Tech: a real low-end Chromebook and phone run (median ≤33 ms on 4-10 and 4-7), and one real-device iOS Safari pass (TestingBot needs an account).
- Audio: a recorded meow, and a human listen.

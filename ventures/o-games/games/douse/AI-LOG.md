# Douse: AI tools and prompts log

Portals (Poki, CrazyGames and others) may ask how AI was used. This log is the per-game record. Keep it current: add a line whenever an AI tool makes or changes something that ships.

## Summary for a portal form
Douse was designed and programmed with an AI coding assistant (Anthropic's Claude, via Claude Code), directed and reviewed by Studio O.

No generative image, audio, voice or video models were used:
- All art is vector and canvas drawing written as code.
- The recorded sound effects are CC0 library recordings by human authors.
- The synthesised effects and the music are generated in code at runtime.
- The fonts are OFL.
- The store covers and preview videos are frames captured from the game itself, with the title set in the game's font.

## Tools

| Tool | Version / model | Used for | Ships? |
| --- | --- | --- | --- |
| Claude Code (Anthropic) | Claude Opus 5.5 (`claude-opus-5-5`) | All game code: fire simulation, renderer, procedurally drawn art (`src/art.js`, `src/render.js`), UI, WebAudio music and mix, level design and calibration, bots, tests, build and cover/video tooling | Yes (the code) |
| Same, as the "Auditor" | Same model, separate clean-context sessions | Quality gates 1-7 (`audits/2026-12-*-douse-gate-*.md`): probes, reviews, pass/fail | No (review only) |
| Image, audio, voice or video generators | none | none | n/a |

Third-party assets are listed with their licences in `CREDITS.md` (fonts: OFL; recorded SFX: @fastmotion/sfx CC0; synthesised SFX: plinkfx CC0/MIT). None of them is AI-generated, as far as their sources state.

## Prompts (the human direction that shaped the game)
These are the instructions from the Studio O owner, in order. All later work followed from them through the studio's internal plans and Auditor reports, which are in the repo.

| Date | Prompt (owner's words) | Effect |
| --- | --- | --- |
| 2026-12-08 | Picked the concept from idea run 1: "fire spreads through a building cross-section, aim a hose to put it out and save the cats" | Concept (DESIGN.md) |
| 2026-12-08 | "Okay I like the first one to be honest, but you need to improve the game play and build it as if a real experienced game developer did" | Professional bar: market benchmark, full build |
| 2026-12-08 | "With a design team, actual art all of that" | Art direction: storybook cutaway, cats, ladder truck |
| 2026-12-08 | "Douse" | Douse confirmed as the game to build (Wrecking Crane parked) |
| 2026-12-09 | "That's not douse" | First level rebuilt so the opening 10 s show the pitched concept (cutaway, spreading fire, cat at risk) |

**Internal prompts:** the build tasks the studio's planning agent gave the builder. Each one maps to an Auditor report:
- the gate reworks, 2026-12-08 to 12-14;
- the covers, 12-11;
- the submission package, 12-14.

The reports are in `audits/`, and the builder's responses are in `PROGRESS.md`.

## Asset provenance quick list

| Shipped item | Made by | AI involvement |
| --- | --- | --- |
| Code (`src/`) | Claude Code | Written by AI, directed by Studio O |
| Art (all drawn in code) | Claude Code | Drawing code written by AI; no image model |
| Music | Procedural WebAudio code | Code written by AI; no music model |
| Recorded SFX (10 files) | Wyzowl SFX Kit (CC0), trimmed by script | None in the recordings |
| Synth SFX | plinkfx definitions (CC0) | None |
| Fonts | Lilita One, Fredoka (OFL) | None |
| Covers (`store/cover-*`) | In-game frames + title in Lilita One | Composed by AI-written scripts; no image model |
| Preview videos (`store/video/`) | In-game frames captured by `tools/hover-video.cjs` | Captured by an AI-written script; no video model |

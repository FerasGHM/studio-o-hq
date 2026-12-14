# Comet Kip: AI tools and prompts log

Portals (CrazyGames, Poki and others) may ask how AI was used. This log is the per-game record. Keep it current: add a line whenever an AI tool makes or changes something that ships.

## Summary for a portal form
Comet Kip was designed and programmed with an AI coding assistant (Anthropic's Claude, via Claude Code), directed and reviewed by Studio O.

No generative image, audio, voice or video models were used:
- All art (planets, comet, effects, UI icons) is canvas drawing written as code.
- All sound effects and music are synthesised in code at runtime (`src/audio.js`); there are no audio files.
- The font is Fredoka (OFL, `assets/FREDOKA-OFL.txt`).
- The store covers are rendered by the game's own drawing code (`src/cover.js`).
- The preview videos are recordings of real play.

## Tools

| Tool | Version / model | Used for | Ships? |
| --- | --- | --- | --- |
| Claude Code (Anthropic) | Claude Opus 5.5 (`claude-opus-5-5`) | All game code: orbit sim, renderer and procedural art, UI, synthesised audio and music, the 45 hand-made levels and their fixes, the level generator and the selection, renaming and design notes for 41 generated levels, solver, bots, probes, build, cover and video tooling | Yes (the code) |
| Same, as the "Auditor" | Same model, separate clean-context sessions | Concept pick, business study check, cover audits, release gates (`audits/2026-12-*-comet-kip-*`) | No (review only) |
| Image, audio, voice or video generators | none | none | n/a |

The only third-party asset is the Fredoka font (OFL).

## Prompts (the human direction that shaped the game)
These are the instructions from the Studio O owner, in order. All later work followed from them through the studio's internal plans and Auditor reports, which are in the repo.

| Date | Prompt (owner's words, or summary where marked) | Effect |
| --- | --- | --- |
| 2026-12-07 | (summary) Start O Games with one web game built to the market's quality bar; quality is non-negotiable and the Auditor gates releases | Concept scan; the Auditor blind-picked the one-tap orbit slingshot |
| 2026-12-07 | (summary) Every product needs a full business study and a usable preview | `BUSINESS-STUDY.md`, private playable preview |
| 2026-12-08 | "I really liked the game but before launching it I want to see other options" | Launch held until the daily idea runs were shown; polishing continued |

**Internal prompts:** the build tasks the studio's planning agent (GM) gave the builder. Each one maps to an Auditor report:
- covers v1 and v2, 11 Dec;
- gate 1 rework, 13-14 Dec;
- gate 2 rework, 14-15 Dec (hand-made campaign restored, design notes, goal marker);
- this submission package, 15 Dec.

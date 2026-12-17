# Echo Pip: AI tools and prompts log

Portals (Poki, CrazyGames and others) may ask how AI was used. This log is the per-game record. Keep it current: add a line whenever an AI tool makes or changes something that ships.

## Summary for a portal form
Echo Pip was designed and programmed with an AI coding assistant (Anthropic's Claude, via Claude Code), directed and reviewed by Studio O.

No generative image, audio, voice or video models were used:
- All art is vector and canvas drawing written as code.
- The recorded sound effects are CC0 library recordings by human authors.
- The sonar, echoes, chimes and music are synthesised in code at runtime.
- The fonts are OFL.
- The store covers are drawn with the game's own art code, and the preview videos are captured from the game itself.

## Tools

| Tool | Version / model | Used for | Ships? |
| --- | --- | --- | --- |
| Claude Code (Anthropic) | Claude Opus 5.5 (`claude-opus-5-5`) | All game code: cave generator, sonar simulation, renderer, procedurally drawn art (`src/art.js`, `src/render.js`), UI, WebAudio sound and music, level design and calibration, bots, tests, build, cover and video tooling | Yes (the code) |
| Same, as the "Auditor" | Same model, separate clean-context sessions | Quality gates (`audits/2026-12-09-echo-gate-*.md`): probes, reviews, pass/fail | No (review only) |
| Image, audio, voice or video generators | none | none | n/a |

Third-party assets are listed with their licences in `CREDITS.md` (fonts: OFL; recorded SFX: Wyzowl SFX Kit via @fastmotion/sfx, CC0). None of them is AI-generated, as far as their sources state.

## Prompts (the human direction that shaped the game)

| Date | Prompt (owner's words) | Effect |
| --- | --- | --- |
| 2026-12-08 | Idea run 1 passed "Echo": a bat flying through a pitch-dark cave from memory after each sonar ping | Concept (DESIGN.md) |
| 2026-12-09 | "I want to do echo as well…" | Full production build to the same bar as Douse |

**Internal prompts:** the build tasks the studio's planning agent gave the builder, each mapped to an Auditor report or plan:
- the gate-1 rework (fork timing, relight, rock safety, seams, audio levels, curve), 2026-12-09;
- the gate-2 fix (re-lit rock blink), 2026-12-09;
- the quality-bar updates (Tech, iOS Safari, covers, game playbook), 2026-12-10 to 12-11;
- the submission package (ad rules, device type, button tests, covers checklist, videos, this log), 2026-12-17.

# Role: O Apps builder (one per app)

- Works only in the app's own repo. Keeps `features.json` (each feature with pass/fail), `progress.md`, git history, end-to-end tests.
- Builds to the written bar in `ventures/o-apps/quality/`. Arabic RTL, accessibility, offline states, crash-free.
- Web prototype first for demand tests (real core loop, not a mockup); store build only after the demand gate passes.
- Never holds payment credentials; store submissions are Feras's action.

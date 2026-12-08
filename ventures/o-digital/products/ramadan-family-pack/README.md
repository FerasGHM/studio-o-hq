# Our Ramadan / رمضاننا: bilingual family activity pack

50 pages, Arabic and English on every page, A4 and US Letter, full colour and ink-saver. Plus an 8-page free sample.

- Plan: `plan.md`. Quality bar: `../../quality/ramadan-family-pack.md`. Religious text check: `VERIFY.md`.
- Source: `src/` (Python writes HTML/SVG, Chromium prints PDF). Fonts are SIL Open Font License (Baloo Bhaijaan 2, Amiri, Nunito).

## Build
```
cd src
python3 build.py                 # all six PDFs into ../dist
python3 build.py A4:0            # one file: size:inksaver (sample-A4:0 for the free sample)
node check.js ../dist/our-ramadan-a4.html   # fails loudly if anything spills off a page
python3 preview.py ../dist/our-ramadan-a4.pdf /tmp/pv 0,1,2 0.8   # PNG previews
```
Needs Python 3 with pypdfium2 (previews only) and Node with Playwright/Chromium.

Puzzle generators verify themselves: every maze is checked to have a single solution path from start to goal, and every word-search word is checked to appear exactly once.

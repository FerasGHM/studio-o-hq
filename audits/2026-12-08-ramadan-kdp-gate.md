# Audit: Our Ramadan, KDP paperback edition (2026-12-08)

**Verdict: REWORK** (3 small blockers, all text/design fixes; the file geometry is sound).

KDP help pages could not be fetched (client error), so every KDP rule below is **unverified** and checked against the rules as I know them. Re-check in KDP's previewer.

## Blockers
1. **Last-ten-nights page (p27) refers to shaded stars that do not exist.** Text: "The shaded stars are the odd nights" (EN and AR). In the book build (`ink=True`) `src/pages2.py` line ~127 fills every night badge white, so odd and even nights look identical (verified by crop of nights 21-26). Fix: shade the odd-night badges in the ink build (e.g. light grey #ddd or a double outline), or reword to "the stars on 21, 23, 25, 27, 29".
2. **Arabic contents heading still says "pack":** p3 shows "محتويات الباقة" (the Arabic "What's inside the pack"). `TEXT` in `kdp.py` has no replacement for it. Change to "محتويات الكتاب".
3. **Iftar planner (p33) says "print one per week" / "اطبعوا نسخة لكل أسبوع".** The book has one planner page, and "print" is PDF wording. Reword, e.g. "photocopy one per week" / "صوّروا نسخة لكل أسبوع" (this matches the how-to-use page and the copyright page's photocopy permission).

## Should fix before upload (not blocking)
4. **US spelling.** Subtitle, description and cover say "Colouring"; keyword 6 says "coloring". Amazon.com shoppers search "coloring". Use "Coloring" in the subtitle and description (book pages can stay British, or follow suit).
5. **No author or brand name on the cover.** Add "O Digital" (or the chosen pen name) at the front bottom or the back, matching the KDP contributor field.
6. **Keyword 7, "ramadan countdown calendar kids".** The book has a 30-lantern countdown page but is not a calendar. Mildly misleading; swap for "ramadan journal for kids" or "muslim kids activity book".
7. **Faint hex pattern runs to the page edge on p1 and p61** (greys above about 235), and there is no bleed. KDP may trim unevenly, leaving a visible edge. Clip the pattern inside the border, or leave it (very faint).
8. **p65 subtitle "use thick paper"** is odd on thin interior paper; the how-to page already says to glue onto thin card. Reword to "glue onto thin card".
9. **Copyright page is blank above the text** (about 7.8 in empty). Fine for a copyright page, but there is no edition or printing line or ISBN (KDP free ISBN needs none). Acceptable.
10. **Fonts are embedded but as Type 3**, with a mislabeled name (Nunito-ExtraLight for every weight). They are vector and embedded, so KDP should accept them. Confirm in the previewer.
11. **Cover spine is a flat, different colour band** (NIGHT2 on NIGHT). KDP allows about 0.0625 in of spine drift, which would show. Consider making the spine the same colour as the covers.
12. **AI disclosure answer "Yes" for text and images** is the conservative reading and is fine. The listing could say "AI-assisted", but it is not shown to buyers.

## Checks passed
- **Interior:** 74 pages (even, at least 24). Page size is 612 x 792 pt = 8.5 x 11 in; the trim and bleed boxes are identical, so no bleed. Measured margins on all 74 pages at 100 dpi (ink darker than 120 grey): minimum gutter 0.40 in (p1) and 0.55 in on the next lowest, against the 0.375 in requirement; minimum outside 0.40 in against 0.25 in; top and bottom at least 0.40 in. Odd pages have the wider left margin and even pages the wider right margin, so the gutter is correct.
- **Fonts:** all embedded (pdffonts, 100%). No raster images in the interior. Every page is greyscale (no colour pixels on any page). The only colour-word leftovers were innocent ("coloured pencils", "colour the letters").
- **Cover:** 1254 x 810 pt = 17.417 x 11.25 in, which equals 2 x 8.5 + 0.1666 spine + 0.25 bleed. The spine is 74 x 0.002252 = 0.1666 in. There is no spine text (correct under 80 pages). The 2 x 1.2 in barcode area at the bottom right of the back is a clear white box, about 0.55 in from the trim. Back text starts at least 0.55 in inside the trim; the front frame is about 0.42 in inside. Cover fonts are embedded and the thumbnails are about 420 dpi.
- **Book-ness:** no "print this file", A4, Letter, or "pack" wording found anywhere except blockers 2 and 3. Blank backs follow every cut-out and colouring page and say so ("blank on purpose"). The contents page numbers match the real page numbers (checked 4, 5, 12, 23, 35, 51, 55, 59, 61, 63, 65, 67). The title page is a colouring-style art page and the copyright page is sensible (religious sources, safety, photocopy permission).
- **Listing counts match the book:** 30 lanterns, 30 deed cards (5 pages x 6), 8 colouring pages (p35-49), 8 puzzles (p51-58, answers on p59-60), 5-page journal (p28-32), trackers for 3-6 and 7-12, last ten nights, iftar planner, certificate, cards, envelope, bunting. Categories are plausible, no other brands appear in the keywords, and "Low-content: No" is correct.

## Would a parent accept it at $9.99?
Yes, once the blockers are fixed. 74 pages with bilingual EN/AR content, cut-out cards, blank backs, 8 colouring pages, 8 puzzles with answers, a journal and Eid crafts is comparable to or better than typical $8-12 Ramadan activity books. The risks are: the cut-out items on thin interior paper (thin card advice is given), the absence of author branding, and no reviews at launch. An order of one proof copy is advisable (the listing marks it optional) to check the cut-out pages and the spine colour.

## Fix list (order)
1. p27 odd-night shading (blocker 1)
2. p3 Arabic "الباقة" to "الكتاب" (blocker 2)
3. p33 "print" wording (blocker 3)
4. "Coloring" US spelling in the subtitle and description; swap keyword 7
5. Author or brand on the cover
6. Optional: clip the p1/p61 pattern, p65 subtitle, spine colour
Then rebuild with `python3 src/kdp.py`, re-run the margin and text greps, and upload to the KDP previewer.

## Close-out (GM, 8 Dec)
Blockers:
1. Odd-night stars are now shaded. In the ink build they are a pale gold, which prints as a light grey. This also fixes the ink-saver PDF, where the text says "gold stars".
2. The Arabic contents heading now reads محتويات الكتاب.
3. Iftar planner: "print" is now "photocopy" (صوّروا).

Should-fix items:
- US "Coloring" in the subtitle and description.
- Keyword 7 is replaced.
- The spine is the same colour as the covers.
- A 0.25 in white edge is on every interior page (measured: edge pixels white).
- The envelope's "thick paper" line is removed.

A text scan of the PDF finds no "pack", "اطبع", "gold", "red" or "الأحمر" wording left.

Deferred: an author or brand line on the cover. Feras picks the author name in KDP setup. The cover takes no name by design, which is common for activity books. Type 3 fonts: confirm in KDP's previewer at upload.

Status: SHIP.

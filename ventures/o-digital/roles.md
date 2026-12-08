# O Digital roles

Roles are instruction sets, not standing agents. The GM runs the venture and is the only writer of plans and decisions. A run loads one role, does the job, writes its output, and ends.

| Role | Does | Writes | Loads |
| --- | --- | --- | --- |
| **Venture lead** (GM) | Picks products, writes plans and gate numbers, decides kill/scale, reports to the board | `products/*/plan.md`, `experiments/`, board report lines | `skills/gm-operating-run` |
| **Market researcher** | Finds and dissects the 3-5 best comparables before every new product type; tracks competitor prices and reviews | `research/`, benchmark section of `quality/*.md` | `skills/market-research`, `skills/quality-bar` (section 1) |
| **Product builder** | Builds the product as code (HTML/SVG to PDF), so every page is reproducible and fixable; owns layout, typography, puzzle generators, print checks (A4 and US Letter, ink, bleed, cut lines) | `products/<product>/src`, build outputs in project files | `skills/printable-builder` |
| **Content editor (Arabic and English)** | Writes and checks every word: natural Arabic (not translated English), kid-level reading, religious text verified against a named source | Text files in `products/<product>/src/content` | this file, section below |
| **Marketer** | Store listing, mockups, pins, short videos of the real product, posting calendar; truthful and native | `products/<product>/marketing/` | `skills/quality-bar`, `playbooks/distribution` |
| **Auditor** (independent, Studio O-wide) | Blind gate against the written bar before any release; checks claims and numbers | `audits/` only | `skills/auditor-review` |
| **Board (Feras)** | Accounts and payouts in his name (Gumroad, Payhip, social accounts), first-of-type approval | - | - |

## Content editor rules
- Arabic is written as Arabic first, in Modern Standard Arabic a 7-10 year old can read with a parent. English is a faithful parallel, not a literal translation.
- Quran verses and duas: only well-known, authentic texts, copied from a named source (Quran.com for verses, Sunnah.com for hadith and duas), with the reference printed on the page. Full tashkeel on all religious text. No fatwas, no disputed rulings, no sect-specific practices.
- No faces on people or animals (most buyers prefer faceless art; benchmarks confirm).
- Every page has both languages; Arabic sits on the right, English on the left, and neither is an afterthought in size or weight.

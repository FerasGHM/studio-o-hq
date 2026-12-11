# Playbook: apps

Owner: GM. Review date: set when the first lesson lands.

Verified lessons only, each dated with its evidence. Lessons are added by pull request after Auditor approval.

## Lessons

From the Auditor's review of the first two O Apps prototypes (`audits/2026-12-07-o-apps-prototypes.md`):
1. **2026-12-07, Arabic number agreement:** every number + counted noun (العدد والمعدود) goes through one helper (1, 2, 3-10, 11-99, hundreds). Evidence: 11 generated-item errors and 2 UI errors.
2. **2026-12-07, generated items:** deduplicate generated items against hand-written ones by parameters, and treat mirrored parameter pairs as duplicates.
3. **2026-12-07, contextual-error items:** for each choice word, try its opposite and confirm the sentence then fails; never offer a word that appears twice in the sentence.
4. **2026-12-07, explanations:** write the trap explanation for each distractor, not once per item, so the app can explain the answer the student actually chose.
5. **2026-12-07, shared-link products:** build the shared backend before the Auditor gate. A local-only build cannot show the core loop.
6. **2026-12-07, willingness-to-pay tests:** a "notify me" button must capture a contact, log it on the server and show the expected price. Otherwise it's an empty promise and the metric can't be measured.
7. **2026-12-07, plans:** quote sources in full, and never call a feature "AI" before it exists.
8. **2026-12-07, competitor scans:** search for free web tools too, not only store apps. The khatma app was built before we found khatma.eu, a free no-account web app doing the same job. Evidence: `audits/2026-12-07-business-studies.md`.

## 2026-12-07: Check whether the category's money is on the web or in the stores (Life in the UK study)
If every grossing competitor is a store app and free web sites already give a full bank and mocks for free, a paid web-only product has no edge. Check this in the scan, before writing the full study, and park such ideas until the store path is open.

- **Exam prep: check the exam's latest format change before costing the market** (Clearline, killed 2026-12-10). Our 8 Dec scan priced the Part 107 market as it stood before the 26 Oct 2026 test change. Within 6 weeks, four products had adapted at $19-69, one of them at our planned $39 with a bank twice our size. Fast-moving exams reward incumbents who already rank. Evidence: board/decisions/2026-12-10-clearline-replan.md.
- **Label every market figure as sourced or as an assumption, and recompute money maths by code.** A "$9.99 pack" was really a subscription. Two Gumroad net figures in a scan were wrong, one by $0.90. Evidence: audits/2026-12-08-idea-run-clearline.md, audits/2026-12-08.md

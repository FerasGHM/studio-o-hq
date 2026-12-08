# Quality bar: Qudurat AI coach (draft 1, 2026-12-07)

Status: draft. Benchmarks 1-4 are the top grossers in SA Education (AppBrain, Nov 2026) and still need hands-on review by a researcher; 5-8 are read from store listings.

## Benchmarks
1. الموجه (SA Education top grossing #9, individual dev)
2. مجتهد (#17, Mazen Alahmadi)
3. المعلم الذكي (#26, Faris Albalawi)
4. دال للقدرات (#32, Turki Abdulrahman)
5. أكاديمية جاهز للقدرات وتحصيلي: claims 15,000+ questions, 120 mock exams with explanations, weakness stats, "AI" training; $9.99/month, $39.99/year ([App Store](https://apps.apple.com/us/app/id1609697872))
6. قياس القدرات: 1M+ downloads, 4.3 stars from 6.2K ratings, ads; written reviews average 3.5 ([MWM](https://mwm.ai/apps/qys-lqdrt/953441582))
7. قدرات (Aiyad Alreshidi): lessons on solving methods, full simulated tests matching real timing and section movement, $11.99 one-off ([App Store](https://apps.apple.com/app/id1663636321))
8. قدراتي: covers many ETEC exams at $0.99 each, randomised, admission calculators ([App Store](https://apps.apple.com/app/id1552541296))

## The exam (what "accurate" must match)
120 multiple-choice questions, five timed sections of 24, about 2h05; science track 55% verbal / 45% quant, theoretical 75/25; verbal = analogy, association, sentence completion, contextual error, reading comprehension; quant = arithmetic, geometry, algebra (science only), data, comparison; no calculator; digital version cannot go back a section ([guide](https://open-exam-prep.com/blog/gat-qudurat-question-types-section-weights-2026), [Saudipedia](https://saudipedia.com/اختبار-القدرات-العامة)). Five attempts in three years.

## What good means here
- Zero wrong answer keys. Every quant item solved independently by code; every verbal item checked by the Auditor and a native-Saudi reviewer before release.
- Questions match ETEC style, difficulty spread and timing (about 60 s each); original wording only, no copied banks.
- Each explanation: why the right answer is right, why the chosen wrong answer tempts, and the speed trick, in clear Saudi-friendly Modern Standard Arabic.
- Adaptive daily set (10 questions, under 12 minutes) that targets weak types; a mock exam that copies the digital format (no going back between sections).
- Score estimate shown with its uncertainty, never as a promise.
- Proper RTL, Arabic numerals choice, works offline for practice, loads in under 2 s on a mid-range Android.

## Minimum a paying student accepts
Matches or beats benchmark 5 on depth of explanation and benchmark 7 on exam realism, with fewer mistakes than either, and no ads in the paid tier.

## How we reach it
Claude for item writing and explanations; a Python solver for quant keys; Auditor review; one paid native reviewer (Saudi student or teacher) per 300 items, via an investment case if it costs money. Tools otherwise free.

# Skill: quality bar

Use before creating any new type of customer-facing output (product, art asset, 3D model, video, ad, listing, store page, email, support reply, service deliverable) and again before it ships.

## 1. Set the bar (before creating)
1. Find 3-5 of the best real examples of this output type in the same market and platform. Prefer proven performers (top charts, top-performing ads, best-selling listings, highest-rated services). Link each one.
2. For each, note what makes it good: craft, clarity, hook, pacing, polish, originality, what the customer actually gets.
3. Write the bar to `ventures/<venture>/quality/<output-type>.md`:
   - Benchmarks (links)
   - What "good" means here, measurable where possible
   - The minimum a paying customer would accept
   - How we will reach it (tools, skills, time, cost)
4. If we cannot show how to reach the bar with tools we have or can get, stop and report: the idea fails the capability check.

## 2. Gate (before shipping) - run by the Auditor in a clean context
1. Read only the bar file and the output. Do not read how it was made.
2. Blind side-by-side: place the output among the benchmarks without labels. Does it hold up? Would a reviewer pick it out as weaker?
3. Answer: would a paying customer accept this without feeling short-changed? Yes / No, with reasons.
4. Check marketing truth: does anything imply more than the customer receives?
5. Verdict: SHIP / REWORK (list fixes) / KILL. Below the bar is never SHIP, tests included.
6. Write the verdict to `audits/`.

## 3. Learn
Every REWORK or KILL adds a dated lesson (with the evidence) to the right `playbooks/<domain>/` file via pull request.

## Who decides
Feras does not review work. The GM sets the bar from the market; the Auditor's gate is final.

- Marketing truth check: grep for words left over from the source format or template (e.g. 'pack' in a book, stale CREDITS) and measure every numeric claim (e.g. LUFS) rather than trusting it (2026-12-11 playbook).

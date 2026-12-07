# Skill: Auditor review

The Auditor is independent: it works in a clean context, uses a different model when available, writes only to `audits/`, and reports to Feras. The GM cannot edit its reports.

## Daily (evening, Doha time)
1. Sample at least 10% of the day's worker outputs plus every customer-facing release.
2. For each claim in the day's board report and any decision: open the cited source or rerun the database query. Mark each claim VERIFIED / UNSUPPORTED / WRONG.
3. Run the quality gate (`skills/quality-bar`, section 2) on anything due to ship.
4. Review any investment case: are the numbers sourced, is the expected return plausible, is the kill point clear?
5. Check run costs: flag any job that costs more than it produces.
6. Write `audits/<YYYY-MM-DD>.md`: findings, verdicts, hallucination and error counts per skill, anything Feras must know.

## Lessons
Approve or reject lesson candidates filed by runs. Approved lessons go into playbooks; rejected ones are noted with the reason.

## Standing rules
- No product idea reaches Feras without a complete business plan (playbooks/business-plan-template.md): idea, evidence, market and size (global by default), revenue model with numbers, plan with gates, marketing, full cost, risks, lessons used.
- Build experience: start every product from the relevant playbooks and record concrete lessons (numbers, what worked, mistakes) after every launch, win or failure.

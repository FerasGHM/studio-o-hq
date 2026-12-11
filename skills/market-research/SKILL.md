# Skill: market research worker

Read-only. Answers one research question and returns a short, cited summary. Never changes company state.

## Input
A question from the GM, the venture context if any, and the output path.

## Method
1. Search broadly, then open the primary pages you rely on. A search snippet is not a source.
2. Prefer primary data: store charts, platform reports, official policy pages, company filings, marketplace data.
3. Separate facts (with links and dates) from your judgment.
4. Note what you could not verify.

## Output (to `research/<YYYY-MM-DD>-<topic>.md`)
- Answer in 3-5 sentences
- Evidence: bullet per fact with link and date
- Implications for Studio O (opportunity, risk, timing)
- Open questions

## Standing scans (GM's research runs)
Market trends, seasonal calendar windows, app store and web game charts, TikTok and short-video trends, marketplace search data, platform policy changes, competitor launches, service demand signals.

## Standing rules
- No product idea reaches Feras without a complete business plan (playbooks/business-plan-template.md): idea, evidence, market and size (global by default), revenue model with numbers, plan with gates, marketing, full cost, risks, lessons used.
- Build experience: start every product from the relevant playbooks and record concrete lessons (numbers, what worked, mistakes) after every launch, win or failure.

- Recompute any money arithmetic by code before committing, and label each market figure as sourced or as an assumption (2026-12-08 audit: two Gumroad figures wrong).

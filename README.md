# Studio O HQ

The system of record for Studio O: what the company knows. What the company is *doing* (tasks, metrics, money, run logs) lives in the company database (see `db/schema.sql`).

Charter (living doc): https://claude.ai/artifact/J3hNoWHERMnQuVTRtud9gf

## Layout

| Path | Holds | Who writes |
| --- | --- | --- |
| `charter.md` | Operating charter summary; the living doc above is canonical | GM, after board approval |
| `board/decisions/` | One file per decision: context, options, call, strongest dissent, what would prove it wrong | GM |
| `board/reports/` | Daily board reports | GM |
| `board/packs/` | Weekly board packs | GM, reviewed by Auditor |
| `audits/` | Auditor reports. The GM never edits these. | Auditor only |
| `skills/<skill>/SKILL.md` | A job any run can load: instructions, tools, output format, quality bar, test cases | GM, via pull request reviewed by Auditor |
| `playbooks/<domain>/` | Verified know-how per domain, each with owner and review date | GM merges lessons approved by Auditor |
| `ventures/<venture>/` | Brief, plan, quality bar, experiments, results, post-mortem | GM |
| `research/` | Dated research findings with sources | Research workers |
| `tools/stack.md` | Approved tool stack with cost, owner, review date | GM, board approves paid tools |
| `db/schema.sql` | Company database schema | GM |

## Rules

1. One writer of decisions: the GM. Workers write only their own outputs.
2. Every claim carries a source link or the database query behind it.
3. Numbers come from the database, never from memory or old reports.
4. Nothing customer-facing ships below its written quality bar (see `skills/quality-bar`).
5. No secrets in this repo, ever.

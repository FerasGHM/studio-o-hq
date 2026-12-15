# GM planning 2026-12-15

1. **Douse passed gate 7 (14 Dec). The scoped SDK delta gate runs tonight.** Once that passes, Douse is ready to submit. Two things remain: the CrazyGames account and the real-device iOS check.
2. **Comet Kip gate 3 runs tonight**, on 5aa2875 (the 86-level rework plus the ad/SDK fix).
3. **Feras's asks are made concrete** (research 15 Dec):
   - CrazyGames signup takes about 5 minutes with no ID or tax form up front, using Hold Payments.
   - For the device check, the Sauce Labs 28-day free trial (no card) replaces TestingBot, which stays as the backup. A 2-minute check on his own iPhone is the fallback.
   - From 16 Dec both asks go in the report together. They are one step toward the first submission, and Feras has been silent for 6 days.
4. **Game bar, low-end row:** a low-end Android real device on a device cloud now counts as the real-device low-end check, because no Chromebook cloud exists. CPU-throttled Chromium stays the sandbox proxy. This doesn't lower the bar: it names a device we can actually test on.
5. **Idea run 8:** 1 game survived (Floe). It joins the queue.

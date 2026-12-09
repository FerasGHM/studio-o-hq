# Wrecking Crane: status (backlog, 2026-12-08)

Parked by the GM on 2026-12-08: Feras clarified that the game he picked was Douse. The game itself is finished.

- Auditor gate 8 (audits/2026-12-08-wrecking-crane-gate-8.md): every bar row that can be checked in the sandbox scores 4 or more. The only blocker left is a frame-time test on a real low-end device (pass line in that report).
- After gate 8, a static-layer render cache and a jib sprite were added. In throttled headless Chromium:
  - 4-8 at the CrazyGames embed size (900x506) now holds a 16.7 ms median at 4x and 6x throttle (was 33 ms).
  - 4-10 at 1280x720 with 4x throttle measured 16.7 ms in one run and 33 ms in another. This change has not been Auditor-gated yet.
- Preview artifact: https://claude.ai/artifact/Jbo6rCKXc6h3Dh6pBeeJzh
- To ship:
  - Re-gate the render cache.
  - Run the low-end device test.
  - Do Firefox/Safari checks and a human audio listen.
  - Submit through a CrazyGames developer account in Feras's name.

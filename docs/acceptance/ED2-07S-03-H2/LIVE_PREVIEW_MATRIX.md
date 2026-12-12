# ED2-07S-03-H2 live preview matrix

See full narrative in `docs/reports/ED2-07S-03-H2_INTELLIGENT_SETUP_HARDENING_REPORT.md` §9.

Primary browser evidence: `browser/01-recovery-opens-closes.png` … `06-after-continue.png`, `responsive-*.png`.

| ID | Result |
| --- | --- |
| q.opens_closes valid 06:30–16:00 | PASS — Open for 9 hours 30 minutes |
| q.opens_closes invalid 06:00 | PASS — error, Continue disabled, no Open for |
| q.opens_closes equal 06:30–06:30 | PASS |
| Correction + Continue | PASS — confirmed 06:30/16:00 |
| Structured 7 periods / 280 min | PASS (service matrix) |
| Full suite | 553 / 5323 green |

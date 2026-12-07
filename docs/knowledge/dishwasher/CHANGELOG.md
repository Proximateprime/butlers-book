# dishwasher-core changelog


## 0.2.4 (2026-12-07)

Won't start with a firm door click now has paths. Owner-approved in chat 2026-12-07 (drafts: `knowledge_factory/prototype/candidates/dishwasher-wont-start/`).

- New modes: `dishwasher-no-power-or-control-lock`, `dishwasher-delay-or-start-sequence`, `dishwasher-control-or-door-switch-professional-only` (technician; Confirmed never unlocks Fixed).
- New templates: `dishwasher-power-or-lock` (look only), `dishwasher-panel-state`.
- New inspect: **Look at power and control lock** (wall switch, breaker, under-sink plug, GFCI, lock light; never the kick panel, junction box or a meter).
- Guidance: reset a breaker or GFCI once; if it trips again, stop.

## 0.2.3 (2026-08-22)

Second-pass primary paths (P2-09). No new appliance families. No live-electrical no-power encyclopedia mode (latch path stays observational).

- Drain / standing-water easy checks match inspect: tub filter → door → hose.
- Against-evidence: clear filter excludes filter mode; clear hose excludes drain-path; clear spray holes exclude spray-arms.
- Misdiagnoses: sealed-pump swap before rinsing the filter; meter checks on the latch path (latch look only).
- Latch close path: a firm click can finish as DIY; “otherwise call a technician” is fallback, not a hard pro-only stop.

Human sign-off: [`PACKAGE_RELEASE_CHECKLIST.md`](../PACKAGE_RELEASE_CHECKLIST.md).

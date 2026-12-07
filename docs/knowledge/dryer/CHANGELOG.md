# dryer-core changelog

## 1.4.3 (2026-12-07)

No-heat evidence edits. Same 41 modes. Owner-approved in chat 2026-12-07 (drafts: `knowledge_factory/prototype/candidates/dryer-no-heat/`).

- `thermal-reset-control` **Started again after cooling 30+ minutes** also supports `high-limit-thermostat-open`.
- `timer-heat-portion` **Electronic controls (no timer dial)** excludes `timer-advanced-no-heat-portion`.
- New template `power-event-before-no-heat` (support only) for `missing-leg-240v-supply` and `electric-supply-connection-fault`.
- Electric no-heat interview asks the power-event question, then the breaker look, after the airflow looks.
- Not authored: the low-confidence relay exclude, and the two presentation-only family merges.

Earlier versions: see `docs/qa/PACKAGE_INVENTORY.md`.

# Hosted mode — design doc

Status: **Skeleton** (to be written in W6, see [roadmap](../plan/roadmap.md#phase-3-hosted-backbone-weeks-69)).
Decisions referenced here are recorded as ADRs in [`docs/adr/`](../adr/README.md).
Numbers in this document must follow [`docs/results/README.md`](../results/README.md).

The local, single-user app stays the zero-infrastructure default; hosted mode is opt-in.

## 1. Problem and users

TODO: who uses hosted mode, what problem it solves that the local app does not, and what is out of scope.

## 2. Requirements (functional, NFRs with targets)

TODO: functional requirements as a list, then an NFR table (metric, target, how measured) taken from the roadmap NFR targets.

## 3. Capacity estimates

TODO: users, takes/day, take size, storage/month, peak analysis rate and worker count, with the arithmetic shown.

## 4. Architecture (C4 context and container; upload → analyze → coach sequence)

TODO: C4 context and container diagrams, plus a sequence diagram for upload → analyze → coach.

## 5. Data model and state machine

TODO: core tables and keys, and the take/analysis state machine with every allowed transition.

## 6. Event contracts and versioning

TODO: topics, event JSON Schemas in `contracts/`, required headers, and the compatibility/versioning rules.

## 7. Delivery guarantees (outbox, idempotency, retry/DLQ)

TODO: transactional outbox, idempotency keys and upsert keys, retry topics, DLQ and replay; state the guarantee end to end.

## 8. Retrieval and generation

TODO: how the hosted coach retrieves (hybrid, RRF), generates, verifies claims, caches, and degrades when the LLM is unavailable.

## 9. Scaling and backpressure

TODO: what scales on which signal (e.g. consumer lag), rate limits, queue bounds, and what the system rejects under overload.

## 10. Observability and SLOs

TODO: metrics, traces and logs per service, SLIs/SLOs with targets, dashboards and alerts.

## 11. Failure modes and runbooks

TODO: table of failure → detection → impact → mitigation, with a link to each runbook.

## 12. Security and privacy (retention, deletion)

TODO: auth, upload access, data retention periods, deletion cascade, and what is never stored.

## 13. Results

TODO: measured results (load, chaos, eval) linked to reports in `docs/results/`; leave empty until measured.

## 14. What changes at 100× scale

TODO: which components break first at 100× load and what would replace them.

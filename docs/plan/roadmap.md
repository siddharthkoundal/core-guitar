# core-guitar roadmap (2027)

Goal: turn core-guitar into an SDE 2 flagship that proves backend and distributed-systems
ownership, grounded RAG/LLM engineering, and measured results. The local, single-user app
stays the zero-infrastructure default. Hosted mode is opt-in.

Budget: about 14 h/week (10–11 h project, 3–4 h DSA/interview prep).
Rhythm: Mon/Wed/Thu 2 h build; Sat 5 h hardest task; Sun 3 h measure, write [`docs/log.md`](../log.md), merge.
Each week ends with one merged PR and one recorded metric.

## Definition of done

- Public URL running hosted mode, with 10–20 real users.
- Published design doc and ADRs.
- Reports: analyzer accuracy (M0), RAG eval, load and chaos, and one report per module.
- 3-minute demo video and resume bullets backed by measured numbers.

## Timeline

| Phase | Dates | Outcome | Gate |
|---|---|---|---|
| 0. Setup | Jan 1–3 | CI, docs skeleton, plan as GitHub issues | — |
| 1. Real accuracy (M0) | Jan 4–17 | Analyzer calibrated on real takes | A |
| 2. Grounded coach (RAG v1) | Jan 18 – Feb 7 | Hybrid retrieval, verifier, evals | B |
| 3. Hosted backbone | Feb 8 – Mar 7 | Multi-user, event-driven, deployed | C |
| 4. Scale and harden | Mar 8–28 | Load, chaos, LLM gateway, backfill | D |
| 5. Polish and ship core | Mar 29 – Apr 11 | Buffer, docs, demo, users, resume v1 | Core shipped |
| — Job search | From Apr 12 | Applications and mocks; modules continue at about 10 h/week | — |
| 6. TabGraph | Apr 12 – May 2 | Music-aware song and lick search | nDCG@10 + p95 |
| 7. JamRoom | May 3–30 | Multiplayer shared-clock practice rooms | Clock sync + fan-out |
| 8. ToneLab | May 31 – Jun 20 | Closed-loop tone matching for owned gear | Schema-valid rate + calibration |
| 9. Final polish | Jun 21–27 | Final docs, ADRs 013–020, demo v2, resume v2 | Done |

Hard rule: if the core is not shipped by Apr 11, do not start any module.

## Phase 0: Setup (Jan 1–3)

- GitHub Actions CI: backend (pytest, golden check), frontend (typecheck, lint, Vitest, build),
  e2e (Playwright, nightly + manual).
- PR template: Summary, Changes, Testing, Tradeoffs, Risks, Uncertainties, Metric recorded.
- [`docs/design/hosted-mode.md`](../design/hosted-mode.md) (skeleton), [`docs/adr/`](../adr/README.md)
  (template + index), [`docs/log.md`](../log.md), [`docs/results/README.md`](../results/README.md),
  `docs/plan/roadmap.md` (this file).
- GitHub milestones (one per phase) and one issue per week.
- Exit: CI green on `main`; issue board exists.

## Phase 1: Real accuracy, M0 (Weeks 1–2)

- W1 (Jan 4–10): record 30 takes on MacBook mic, iPhone and USB processor, following
  [`docs/m0-protocol.md`](../m0-protocol.md); label them with
  [`docs/label-template.json`](../label-template.json); add Audacity onset labels
  to at least 10 takes. Add an `ANALYZER_VERSION` constant, include it in the result and the
  analysis envelope, and test it.
- W2 (Jan 11–17): record 20–30 more takes (at least 8 deliberate errors each for late, wrong,
  missed, extra and rushing). Run `coreguitar evaluate` and tune [`config.py`](../../src/coreguitar/config.py) thresholds. Commit
  about 10 short takes of your own playing to `tests/fixtures/real/` (needs a `.gitignore`
  exception) and add a CI regression gate. Write `docs/results/m0-report.md`; rewrite README
  "Known limits" from the data.
- Gate A: per-finding recall, onset F1 and p90 timing error on real audio.

## Phase 2: Grounded coach, RAG v1 (Weeks 3–5)

Follow [`docs/rag/rag-v1-local-first-guide.md`](../rag/rag-v1-local-first-guide.md). Nothing from v2 yet.

- W3: reusable Ollama adapter; 60–100 `knowledge/*.md` docs with `finding_types`
  front-matter; chunking; cached embedder; SQLite FTS5 + vector index; `coreguitar rag index/search`.
- W4: hybrid retrieval (BM25, dense, finding tags → RRF); deterministic findings context;
  refusal gate; JSON-schema output; verifier for citations, numbers and chord spellings, with a
  findings-only fallback; `POST /api/takes/{id}/analyses/{id}/ask`.
- W5: golden datasets (60 retrieval rows, 40 answer rows); recall@k, MRR, verified-claim rate,
  refusal accuracy; ablation table; deterministic CI gate; UI panel with citation playback;
  `docs/results/rag-v1-eval.md`.
- Gate B: ablation table with real numbers.

## Phase 3: Hosted backbone (Weeks 6–9)

- W6: write [`hosted-mode.md`](../design/hosted-mode.md) and [ADRs](../adr/README.md) 001–006 first. Layout: `services/api` (Java 21, Spring
  Boot 3, Gradle), `services/worker` (Python, imports coreguitar), `contracts/` (event JSON
  Schema + OpenAPI), `deploy/docker-compose.hosted.yml` (Postgres 16 + pgvector, Redpanda,
  MinIO, Redis, Grafana/Tempo/Prometheus). Auth, Flyway V1, presigned upload,
  `POST /takes/{id}/complete` with `Idempotency-Key`, Testcontainers.
- W7: outbox relay (`FOR UPDATE SKIP LOCKED`); topics `take.uploaded`, `analysis.requested`,
  `analysis.completed`. Ingest worker (ffmpeg normalize, S3 → S3). Analysis worker runs
  `analyze()` in a subprocess with a timeout. The API is the only Postgres writer and upserts on
  `(take_id, request_hash, analyzer_version)`.
- W8: manual offset commits; retry topics (1 min, 10 min); DLQ with a replay CLI; poison-message
  classification; SSE status via Redis pub/sub; hosted-mode client with `EventSource`;
  OpenTelemetry context in Kafka headers.
- W9: VPS + Caddy TLS; nightly `pg_dump` and one tested restore; dashboards and SLOs; chaos run
  of 1,000 jobs with `kill -9` plus a reconciliation query; invite 5 friends.
- Gate C: public URL, 0 lost and 0 duplicate results, one end-to-end trace.

## Phase 4: Scale and harden (Weeks 10–12)

- W10: k6 steady, spike (10×) and 1-hour soak; py-spy profiling with before/after numbers;
  lag-based worker autoscaling; Redis token-bucket rate limits returning 429 with `Retry-After`.
- W11: hosted coach service with a pgvector adapter; LLM gateway (Ollama + one opt-in cloud
  model, budgets, circuit breaker, exact cache, theory-only semantic cache, cost metering, SSE
  streaming); SQLite-exact vs pgvector-HNSW ablation.
- W12: analyzer v2 via the backfill topic with live p95 unchanged; deletion cascade and 30-day
  S3 lifecycle; final load, chaos and eval runs in `docs/results/hosted-report.md`.
- Gate D: every NFR measured.

## Phase 5: Polish and ship (Mar 29 – Apr 11)

First week is buffer. README rewrite, design doc, ADRs 007–012, demo video, blog post, recruit
10–20 users, resume v1. Stretch: MCP server.

## Phase 6: TabGraph (Weeks 15–17)

Interval n-gram search that works in any key, hybrid ranking and an LLM query parser,
integrated with "Practise this".

- W15: ADRs; score-parse worker on `score.uploaded`; schema; interval encoding with property tests.
- W16: search API (GIN n-gram + text + vector → RRF + difficulty rerank); schema-validated LLM
  query parser; UI.
- W17: 100k synthetic phrases; 40 labeled queries; nDCG ablation; `EXPLAIN ANALYZE` tuning;
  reindex via backfill; `docs/results/tabgraph.md`.
- Copyright: user uploads stay private; the public catalogue is public-domain/CC only.

## Phase 7: JamRoom (Weeks 18–21)

Shared-clock rooms. No network audio: each client generates its own click and backing track.

- W18: ADRs; TypeScript WebSocket gateway; versioned protocol with sequence numbers; presence.
- W19: NTP-style clock sync; scheduled click and backing track; drift harness; AI bandmate.
- W20: multiple nodes, consistent hashing, Redis pub/sub, reconnect and resume, drain on deploy;
  `room.round.ended` → analyses → room comparison.
- W21: k6 WebSocket load (1k sockets/node); gateway chaos; `docs/results/jamroom.md`.

## Phase 8: ToneLab (Weeks 22–24)

- W22: device schemas for owned gear (Soran Dual Stomp, GA15II) plus 2–3 popular modellers;
  knob-sweep calibration of [`tone.py`](../../src/coreguitar/tone.py); Spearman report.
- W23: approved-source list; polite fetcher (robots, ETag, SimHash); `source.fetched` → chunk
  and index; gear entity resolution in Postgres.
- W24: advisor with schema-constrained output and verifier; record → measure → adjust loop; eval.
- No Reddit or forum scraping.

## NFR targets

| NFR | Target |
|---|---|
| Analysis p95 (60 s take, 2 vCPU) | ≤ 6 s |
| Upload to findings p95 | ≤ 10 s |
| Throughput | ≥ 20 takes/min/core, linear to 4 workers |
| 10× burst | Drained < 5 min, < 0.1% API errors |
| Durability | 0 lost, 0 duplicate in 1,000 chaos jobs |
| Retrieval p95 | < 120 ms |
| Coach | First token < 2 s cloud; full answer < 8 s local |
| Grounding | 100% numeric claims verified, otherwise fallback |
| Cost | ≤ $0.002/answer |
| TabGraph | nDCG@10 measured; p95 < 150 ms at 100k phrases |
| JamRoom | Clock error p95 < 5 ms; p99 fan-out < 100 ms at 1k sockets/node |
| ToneLab | 100% schema-valid settings |

## Slip policy

- Cut order: progress sync → MCP server → pgvector ablation → cloud LLM provider → k3s/KEDA;
  then ToneLab crawler → TabGraph vector "feel" → JamRoom AI bandmate.
- Never cut: M0 accuracy, idempotency + outbox, eval harness, load/chaos tests, real users,
  design doc, each module's single measured number.

## Interview-prep track

| Weeks | DSA | Reading |
|---|---|---|
| 1–2 | Arrays, hashing, two pointers | Precision vs recall (own M0 report) |
| 3–5 | Heaps, top-k, binary search | Inverted indexes, BM25, HNSW |
| 6–7 | Graphs, BFS/DFS | DDIA ch. 1–3, 11 |
| 8–9 | Dynamic programming | DDIA ch. 8–9 |
| 10–11 | Intervals, sliding window | Rate limiter, notification system |
| 12–14 | Mixed mocks | "Design core-guitar at 1M users" |

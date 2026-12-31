# Weekly log

One entry per week, newest last. Written on Sunday (see the rhythm in
[`plan/roadmap.md`](plan/roadmap.md)). Numbers follow
[`results/README.md`](results/README.md): each states dataset, hardware, commit SHA, date and
command; synthetic and real-audio results are never mixed.

## Template

```markdown
## Week N — <short title>

- **Dates:** YYYY-MM-DD to YYYY-MM-DD
- **Milestone / issue:** <milestone>, #<issue>

### Shipped

- <PR or commit, one line each>

### Metric recorded

| Metric | Value | Dataset | Hardware | Commit | Date | Command |
|---|---|---|---|---|---|---|
| | | | | | | |

### Blockers

- <what blocked progress, or "None">

### Next week

- <top 1–3 tasks, linked to issues>
```

## Week 0 — Setup

- **Dates:** 2026-12-31 to 2027-01-03
- **Milestone / issue:** Phase 0 Setup, #1

### Shipped

- Branch `chore/phase-0-setup`: GitHub Actions CI (`ci.yml`: backend pytest + golden check on
  Python 3.10 and 3.13, frontend typecheck/lint/Vitest/build; `e2e.yml`: nightly + manual
  Playwright), PR and weekly-milestone templates, docs skeletons (this log, roadmap, hosted-mode
  design doc, ADR template and index, results conventions), and the idempotent
  `scripts/plan/create_issues.sh` for milestones, labels and issues.
- Issue board: the script created 18 labels, 10 milestones and 32 issues (#1–#32); a second
  `--dry-run` reported 0 to create.

### Metric recorded

Local baseline before any Phase 0 change (no application code changed in this branch).
Hardware: Apple M4, 10 cores, 16 GB RAM, macOS 26.7.4, Python 3.13.3 (`.venv`), Node 22.17.0.

| Metric | Value | Dataset | Commit | Date | Command |
|---|---|---|---|---|---|
| Python tests | 128 passed, 1 xfailed, 1 warning in 46.64 s | Synthetic test suite (`tests/`) | `8c43ec1` | 2026-12-31 | `npm test` (pytest step) |
| Vitest tests | 309 passed, 1 failed of 310 (7.25 s) | Frontend unit tests (`web/src`) | `8c43ec1` | 2026-12-31 | `npm test` (Vitest step) |
| Vitest flake rate | 1 failure in 4 full runs; 0 in 3 isolated runs | `web/src/audio/pitch.test.ts` safety-limit test | `8c43ec1` | 2026-12-31 | `npm --prefix web test` |
| Typecheck, lint, build | All pass | Whole repo | `8c43ec1` | 2026-12-31 | `npm run typecheck && npm run lint && npm run build` |

The CI run links for this branch are in its pull request.

### Blockers

- None blocking. Known flaky Vitest test (`pitch.test.ts` "stops at the safety limit, on device
  loss and on context interruption" timed out at 5000 ms once) is filed as #32, not fixed
  here.
- The first CI run showed that the golden CLI snapshots differ on Linux x86_64 (`attack_rise_db`
  `32.798` vs `32.7982`, `cents` `-0.0` vs `0.0`) while passing on macOS arm64 with the same
  package versions. Filed as #34. Until it is fixed, CI deselects that test on Linux and runs it,
  with the drift check, on `macos-latest`.

### Next week

- #2 W01: record and label 30 M0 takes per [`m0-protocol.md`](m0-protocol.md) and add
  `ANALYZER_VERSION`.

# Results conventions

Reports in this folder are evidence for claims made in the README, the design doc and ADRs.
A number without its context is not a result.

## Every number states

| Field | Example of what to write |
|---|---|
| Dataset | Name, size and source (e.g. "30 real takes recorded per `docs/m0-protocol.md`" or "synthetic `TakeSpec` suite") |
| Hardware | Machine, CPU/cores, RAM; for CI, the runner label |
| Commit SHA | Full or short SHA the measurement was taken on |
| Date | `YYYY-MM-DD` |
| Command | The exact command, copy-pasteable from the repository root |

## Synthetic vs real audio

- Results on synthetic takes and on real recordings are **always labeled and reported separately**.
- Never average, merge or compare them in one number; put them in separate tables or sections.
- A synthetic result never counts as evidence for real-audio accuracy.

## Report layout

One file per report (e.g. `m0-report.md`, `rag-v1-eval.md`, `hosted-report.md`), containing:

1. **Question** — what the report measures and why.
2. **Setup** — dataset, hardware, commit SHA, date, command.
3. **Results** — tables with units; include counts, not only percentages.
4. **Limits** — what the result does not show.
5. **Raw output** — exact command output, or a link to the artifact.

Private recordings stay out of git (see [`data/README.md`](../../data/README.md)); reports reference them by label, not by file.

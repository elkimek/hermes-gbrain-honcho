# Production readiness

This stack can be production-ready in stages. Do not use one blanket label for every capability, and do not use “production-ready” to mean “dreams run unattended and mutate the brain whenever they want.” Use it to mean the system has a tested operating envelope, clear failure modes, backups, and promotion gates.

## Release gates

### 1. Service stability

Pass when:

- Hermes gateway/API stays reachable across the watch window.
- Honcho API/context calls are healthy.
- GBrain HTTP MCP is reachable with bearer auth.
- There is exactly one live GBrain service owner for a PGLite brain, or Postgres is used for concurrent access.
- Planned GBrain maintenance does not create noisy false outage alerts.

### 2. Read / retrieval path

Ready means:

- Hermes can discover the GBrain MCP server.
- Honcho is mapped to stable peers/workspaces.
- Real routing checks pass: Honcho-only, GBrain-only, both, and neither.
- GBrain retrieves and cites the expected source pages.
- Missing or stale evidence is surfaced instead of silently invented.
- Backups exist for the Honcho database and the GBrain corpus/database.

This is the first production target.

### 3. Controlled synthesis path

Ready means the read path passes, plus:

- `think` / synthesis uses the intended model lane.
- Important answers are reviewed against cited source pages.
- Contradictions and stale evidence are surfaced, not hidden.
- Durable conclusions are written only after review.

This is suitable for sensitive research and operational work where a human or trusted operator remains in the loop.

### 4. Write / maintenance path

Ready means the controlled synthesis path passes, plus:

- setup scripts default to dry-run/check-only before changing config;
- imports, embeddings, link extraction, and schema changes are tested on the target corpus;
- PGLite maintenance is lock-safe, or Postgres is used for concurrent access;
- mutation-capable tools have backups, audit logs, and a rollback plan;
- write/admin/destructive MCP tools are not exposed by default;
- rollback/recovery has been tested, not merely described.

Do not expose broad write/admin tools to autonomous loops just because MCP can list them.

### 5. Dream / autopilot path

This is a higher bar.

Ready means:

- `gbrain dream --dry-run` proves mutation-capable phases do not write;
- mutation-capable phases either run in dry-run mode or are deliberately excluded;
- unexplained `no_dry_run_support` skips are blockers;
- cheap models may propose candidates, but stronger models or humans judge promotion;
- budget limits and schedules are explicit;
- accepted changes can be reviewed and reverted;
- accepted changes are verified with health/stats and a real retrieval or `think` query.

If any mutation phase lacks dry-run support, call the system guarded or controlled, not full autopilot.

### 6. Evaluation harness

Keep a small regression set in the repo. It should include:

- personal-continuity prompts for Honcho;
- source-backed factual prompts for GBrain;
- mixed prompts that need both;
- negative prompts where the right behavior is “I do not know / source missing”;
- routing tests that prove the agent does not call the wrong layer unnecessarily.

For each case record: expected layer, expected evidence, acceptable answer shape, and failure notes.

Before publishing or calling a deployment production-ready, run:

```bash
bash install.sh --check-only
python3 scripts/run-production-evals.py --check-only
python3 scripts/run-production-evals.py --live
```

Then manually score the eval cases in `evals/production-cases.json`.

The live smoke checks prove transport. The manual scoring proves judgment.

### 7. Security and privacy

Pass when:

- public docs contain no private names, health facts, tokens, internal URLs, or real secrets;
- secrets live in environment variables or a secret manager, not copied into docs;
- tokens are rotated after accidental exposure;
- remote/public quick starts bind local services to `127.0.0.1` by default;
- publishing visibility is an explicit human decision.

## What to say publicly

Safe wording:

> This guide describes a guarded production pattern for combining Hermes, Honcho, and GBrain. The read/retrieval path can be operated locally with health checks and evals. Write, dream, and autopilot modes require additional safety gates.

Avoid wording like:

> Fully autonomous production brain.
> Safe unattended self-modifying memory.
> Drop-in replacement for all memory systems.

Those claims are broader than the guide proves.

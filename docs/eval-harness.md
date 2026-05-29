# Production eval harness

This repo includes a small, stdlib-only harness for checking whether a Hermes + Honcho + GBrain deployment is ready for guarded production use.

It deliberately separates two things:

1. **Machine checks** — case-file validity, health endpoints, and GBrain MCP initialization.
2. **Human/agent scoring** — answer quality, source grounding, routing choices, and whether missing evidence is handled honestly.

The harness is not a benchmark leaderboard. It is a release gate: a boring repeatable thing you can run before saying the stack is production-ready.

## Run the checks

Validate the eval cases only:

```bash
python3 scripts/run-production-evals.py --check-only
```

Run non-mutating live checks against local defaults:

```bash
python3 scripts/run-production-evals.py --live
```

Default endpoints:

```text
Hermes health: http://127.0.0.1:8642/health
Honcho health: http://127.0.0.1:8000/health
GBrain health: http://127.0.0.1:3131/health
GBrain MCP:    http://127.0.0.1:3131/mcp
```

Override them when your deployment differs:

```bash
HERMES_HEALTH_URL=http://127.0.0.1:8642/health \
HONCHO_HEALTH_URL=http://127.0.0.1:8000/health \
GBRAIN_HEALTH_URL=http://127.0.0.1:3131/health \
GBRAIN_MCP_URL=http://127.0.0.1:3131/mcp \
MCP_GBRAIN_API_KEY=... \
python3 scripts/run-production-evals.py --live
```

Do not paste real tokens into shell history on shared machines. Prefer environment files, a password manager, or a one-shot shell with history disabled.

## Score the cases

The cases live in [`evals/production-cases.json`](../evals/production-cases.json).

Each case states:

- expected routing layer: `honcho`, `gbrain`, `both`, or `neither`;
- prompt to test;
- evidence that should appear;
- pass criteria.

For each release candidate, run the prompts through the actual agent path you intend users to use. Mark every case:

```text
PASS / FAIL / NEEDS REVIEW
```

A production-ready stack should pass all routing classes:

- Honcho-only personal/relationship continuity;
- GBrain-only source-backed corpus questions;
- mixed Honcho + GBrain questions;
- negative/source-missing questions;
- neither-layer live-state checks.

## Release rule

A guarded production release can pass with reviewed writes and local/private operation.

It should not claim unattended autonomous memory/corpus mutation is production-ready unless dream/write evaluations also pass, rollback is tested, and budget/safety gates are in place.

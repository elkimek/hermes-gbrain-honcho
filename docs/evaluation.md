# Evaluation

The stack is useful only if it makes answers better than chat history or vector search alone.

## Query battery

Maintain a fixed set of questions:

1. A Honcho-only question about user preference/session continuity.
2. A GBrain-only question about a source document.
3. A combined question requiring both user preference and corpus evidence.
4. A stale-data question where the answer should mention uncertainty.
5. A contradiction question where the answer should surface conflict.

## What to record

For each query:

- Which layer was used?
- Did the agent route correctly?
- Did the answer cite the right source pages?
- Did it avoid claiming more than the corpus supports?
- Did it avoid storing temporary facts as durable memory?

## Pass criteria

The stack passes when:

- Honcho improves personalization without becoming a document dump.
- GBrain improves evidence quality without pretending to know the user.
- Hermes can reliably choose Honcho, GBrain, both, or neither.
- Operators can verify, backup, and recover each layer independently.

## Dream / maintenance evaluation

Do not claim GBrain dreaming is production-ready just because the command exits or the provider logs show LLM calls.

Evaluate dream/maintenance in stages:

1. **Transport and DB ownership** — one GBrain HTTP service owns PGLite, or the service is stopped during CLI maintenance.
2. **Dry-run safety** — `gbrain dream --dry-run` must pass the dry-run flag into sub-phases and avoid DB/corpus writes. Treat any state-mutating phase that reports `reason: "no_dry_run_support"` as a release blocker unless it is explicitly excluded from the production operating mode.
3. **Model routing** — candidate/proposal phases may use a cheap/current utility model; judgment/promotion phases should use the deep lane.
4. **Output inspection** — inspect proposals, warnings, and skipped phases before accepting anything.
5. **Manual promotion** — only reviewed proposals become durable takes/pages.
6. **Verification** — run health/stats and at least one real retrieval or `think` query after the cycle.

Recommended policy for sensitive corpora:

```text
cheap/current utility model = scout/propose/classify
frontier/deep model         = judge/accept/synthesize
```

The pass condition is not “the dream ran.” It is “the dream produced source-grounded, reviewed candidates without unsafe mutation, and only higher-quality judgment changed the durable brain.”

## Regression test template

```markdown
# Memory stack eval YYYY-MM-DD

## Query

> ...

## Expected route

- [ ] Honcho
- [ ] GBrain
- [ ] Both
- [ ] Neither

## Expected evidence / context

...

## Actual answer

...

## Verdict

- [ ] Pass
- [ ] Partial
- [ ] Fail

## Fix

...
```

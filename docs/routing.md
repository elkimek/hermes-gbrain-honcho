# Routing rules

The agent should decide which memory layer to use before answering.

## Decision table

| User/task asks about | Route to |
|---|---|
| Stable user facts, preferences, relationship, recent sessions | Honcho |
| Source documents, notes, papers, citations, project corpus | GBrain |
| “What did we decide?” where decision was in chat only | Honcho first |
| “What does the evidence say?” | GBrain first |
| Personalized advice grounded in documents | Honcho + GBrain |
| Pure external/current facts | Web/search/tools first, then optionally write to GBrain |
| Temporary calculation or one-off command output | Neither, unless durable |

## Recommended agent policy

1. Classify the request.
2. If it needs personal/session context, query Honcho.
3. If it needs source-backed evidence, query GBrain.
4. If both are needed, retrieve from both and keep their roles explicit.
5. Answer with citations when the answer depends on GBrain evidence.
6. Only write durable information when it will still matter later.

## Model routing for GBrain work

GBrain routing is not only “which memory layer?” It is also “which model lane is allowed to affect the corpus?”

Use a risk-based split:

| Work type | Example triggers | Suggested lane |
|---|---|---|
| Mechanical retrieval helpers | query expansion, schema/link/frontmatter extraction, candidate-only classification | Cheap/current utility model |
| Candidate generation | dream proposal scans, unaccepted fact/take candidates | Cheap/current utility model, stored as proposals only |
| Judgment and promotion | accepting takes, contradiction verdicts, branch ranking, durable synthesis pages | Frontier/deep model |
| High-stakes cited synthesis | `think`, medical/legal/business conclusions, “what should we believe?” | Frontier/deep model |
| Embeddings/reranking | vectorization and search rerank | Dedicated embedding/reranking models |

For sensitive corpora, avoid both bad extremes:

- Do not run the frontier model in every automatic loop unless the budget and schedule are explicit.
- Do not let a cheap model promote durable conclusions just because the task is called “extraction.” Some extraction is really judgment in disguise.

A good operating rule is: **cheap scouts, expensive judges**.

## Examples

### Honcho-only

> “How does this user like technical answers formatted?”

Use Honcho. This is preference/session memory.

### GBrain-only

> “Which notes mention the migration plan and what are the unresolved risks?”

Use GBrain. This is corpus retrieval and synthesis.

### Both

> “Given the user’s preferences, summarize the research corpus into an implementation plan.”

Use Honcho for preferences and GBrain for evidence.

## Write policy

### Write to Honcho when

- the user reveals a durable preference
- the user corrects the assistant’s behavior
- a stable personal/workflow fact should shape future sessions

### Write to GBrain when

- there is a source document or note worth citing later
- a synthesis should become part of the research/project record
- a decision matrix, timeline, or runbook should be inspectable later

### Do not write when

- the fact is temporary
- the output is a raw log dump
- the content contains secrets
- the agent is unsure whether the user wants durable storage

# Component guide

This page gives the three projects a little more room than the README. The point is to keep the wiring guide honest: each component has its own philosophy, and the split only makes sense if we respect those jobs.

## Hermes Agent

Hermes is the agent runtime. It receives tasks, talks to models, calls tools, and sends responses.

Hermes can run through:

- terminal sessions;
- messaging gateways;
- OpenAI-compatible API clients;
- webhooks;
- cron jobs;
- background tasks;
- MCP tool servers.

Hermes provides:

- model/provider routing;
- tool execution;
- MCP server integration;
- skills and reusable procedures;
- scheduled automations;
- gateway integrations;
- local action capability;
- prompt/context assembly.

In this stack, Hermes asks: **what kind of context does this task need?**

- If the task needs personal/session context, Hermes consults Honcho.
- If the task needs source-backed corpus context, Hermes consults GBrain.
- If the task needs both, Hermes combines both before answering or acting.

Hermes is the orchestrator. It should not flatten every kind of memory into one bucket.

## Honcho

Honcho is memory infrastructure for stateful agents, but “memory” is too small a word if it makes you think of a vector database.

Upstream describes Honcho as a system for building and maintaining state about changing entities: users, agents, groups, projects, ideas, and more. The key idea is **memory as reasoning**. Honcho stores what happened, then background reasoning turns that history into representations that can be queried later.

### The Honcho loop

1. **Store** — messages, events, documents, and tool traces are written to sessions.
2. **Reason** — background workers process the queue and derive conclusions.
3. **Represent** — Honcho updates peer/session representations: conclusions, summaries, and peer cards.
4. **Query** — agents ask for context, search results, peer cards, or natural-language answers.
5. **Inject** — the result goes into the next model call.

### Why the reasoning layer matters

Plain retrieval can find what someone literally said. Honcho tries to surface what follows from the history:

- explicit facts from messages;
- deductive conclusions from premises;
- inductive patterns across repeated behavior;
- abductive explanations for what is probably going on;
- contradictions and outdated facts that need consolidation.

That is why Honcho is useful for continuity. Preferences, relationship state, trust, habits, and “please don't make me repeat this again” often live between the lines.

### Representations, perspectives, and dreams

Honcho's central artifact is the **peer representation**: the evolving body of reasoning about a peer. It can include conclusions, summaries, and a peer card with grounding facts.

Honcho can also model perspective. With peer-to-peer observation enabled, one peer's representation of another can be limited to what it actually observed. That matters for multi-agent systems, games, classrooms, support flows, or any situation where not every participant should be omniscient.

Honcho also has **dreaming**, an experimental consolidation cycle. The normal “waking” path captures new messages as they arrive. Dreaming periodically reasons over existing conclusions to deduplicate, resolve updates, notice contradictions, and find higher-order patterns.

### Chat and reasoning levels

Honcho's chat endpoint is the natural-language interface to its reasoning. Instead of manually pulling conclusions and stitching them together, an agent can ask a question about a peer and get a synthesized answer based on Honcho's representation.

Requests can choose a `reasoning_level`:

| Level | Use it for |
|---|---|
| `minimal` | Fast factual lookups. |
| `low` | Default balanced requests. |
| `medium` | Ambiguous or multi-step questions. |
| `high` | Complex synthesis over memory. |
| `max` | Deep, expensive memory reasoning. |

In this guide, Honcho is the relationship/session memory layer. It should shape how the agent talks and acts, but it should not become the dumping ground for every paper, source, meeting transcript, or research note.

## GBrain

GBrain is the source-backed brain layer for agent platforms.

Upstream puts it plainly: **search gives you raw pages; GBrain gives you the answer.** It still does search, but the point is not just retrieval. The point is a corpus an agent can read, link, synthesize, cite, and improve over time.

### What GBrain stores

GBrain works over a markdown/page corpus. Pages are chunked, embedded, indexed, linked, and typed. The markdown remains human-readable and git-friendly, while the database gives agents fast retrieval and graph traversal.

Typical material:

- research notes;
- architecture documents;
- project specifications;
- meeting notes;
- imported papers or articles;
- entity pages and timelines;
- long-running investigation trails;
- source-backed claims that should be auditable.

### What makes it more than ordinary RAG

GBrain combines several layers:

- **Hybrid retrieval** — vector similarity plus keyword search, rank fusion, source weighting, and optional reranking.
- **Knowledge graph** — wikilinks, backlinks, entity refs, and typed edges let queries follow relationships, not only similar words.
- **Synthesis** — `think` composes cited answers across retrieved material.
- **Gap analysis** — answers can say what is missing, stale, uncited, or contradictory.
- **Schema packs** — page and link types give structure to the brain, so a person page, meeting page, concept page, and source page are not all treated as the same blob.
- **Agent-facing MCP tools** — Hermes can call GBrain over MCP rather than inventing shell commands every time.

### Search versus think

Use `search` when the agent needs raw material: matching pages, snippets, citation hunting, or “show me the relevant notes.”

Use `think` when the user wants an actual answer: synthesized, sourced, and honest about gaps.

That split is the heart of the GBrain story. It is not just “RAG with markdown.” It is a brain that can tell you what it knows, where it knows it from, and what it still does not know.

### Engines and deployment shape

GBrain can run with PGLite or Postgres/pgvector.

- **PGLite** is the friendly local default: no separate database server, good for pilots and solo setups.
- **Postgres/pgvector** is the scale path: better for concurrency, teams, remote access, and larger brains.

For a long-running Hermes gateway, this guide recommends one persistent GBrain HTTP MCP service. Let that service own the database, then point Hermes at it. That avoids multiple short-lived processes fighting over a local PGLite brain.

## Why the split matters

A strong personal agent needs to know two things:

1. **the person** — context, preferences, goals, style, relationship;
2. **the corpus** — documents, sources, facts, contradictions, evidence.

Honcho gives the agent the first.

GBrain gives the agent the second.

Hermes combines them into useful action.

## Example combined answer path

When the user asks:

> “Given what you know about me, what should I do with these research notes?”

Hermes should:

1. ask Honcho for relevant user/session context;
2. ask GBrain for the relevant research notes and evidence graph;
3. synthesize a response that is personally useful and source-grounded;
4. optionally update notes, create tasks, or schedule follow-up actions.

That is the pattern this repo documents.

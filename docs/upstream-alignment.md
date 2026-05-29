# Upstream alignment

This guide intentionally describes Hermes, Honcho, and GBrain as separate upstream projects with separate jobs. The descriptions below were cross-checked against upstream README/docs snapshots on 2026-05-29.

Audit anchors used for the Honcho/GBrain claims:

- Honcho README: memory infrastructure for stateful agents; background reasoning; peer representations; conclusions, summaries, and peer cards; chat endpoint; reasoning levels; dreaming; self-hosting on port `8000`.
- GBrain README/docs: “search gives you raw pages; GBrain gives you the answer”; `gbrain search` versus `gbrain think`; PGLite default and Postgres/pgvector scale path; hybrid retrieval; graph links; schema packs; MCP over stdio or HTTP; HTTP server with admin/OAuth/scoped access patterns.

## Hermes Agent

Upstream: [NousResearch/hermes-agent](https://github.com/NousResearch/hermes-agent)

Upstream positioning:

- self-improving AI agent by Nous Research;
- terminal/TUI and messaging gateway entry points;
- provider-agnostic model routing;
- tools, toolsets, MCP, cron, skills, session search, memory;
- can use Honcho as a memory backend/integration.

How this guide uses Hermes:

- Hermes is the runtime and orchestrator.
- Hermes receives work from users/platforms/cron/webhooks/API clients.
- Hermes decides when to call Honcho, GBrain, both, or neither.
- Hermes performs actions through its tools and MCP servers.

What this guide does **not** claim:

- It does not claim Hermes itself is the research corpus.
- It does not claim Hermes requires Honcho or GBrain.
- It does not claim this repository is an official Hermes distribution.

## Honcho

Upstream: [plastic-labs/honcho](https://github.com/plastic-labs/honcho)

Upstream positioning:

- memory infrastructure for stateful agents;
- “memory as reasoning”: stores data, then reasons over it in the background;
- models changing people, agents, groups, projects, and ideas over time;
- stores messages/events/documents/tool traces on sessions;
- background reasoning updates peer representations made of conclusions, summaries, and peer cards;
- supports natural-language chat over peer representations, with `reasoning_level` values from `minimal` through `max`;
- supports experimental dreaming: autonomous consolidation over existing conclusions;
- supports perspective/observation modes for peer-to-peer representations;
- managed service or self-hosted FastAPI server;
- SDKs for Python/TypeScript and integrations with MCP-capable agents.

How this guide uses Honcho:

- Honcho is the relationship/session memory layer.
- It holds user/assistant/workspace/session continuity.
- It helps answer questions about preferences, recent context, relationship state, perspectives, and prompt-ready memory.
- It is described as reasoning memory, not only message recall.

What this guide does **not** claim:

- It does not claim Honcho is only a simple vector database.
- It does not claim Honcho should be the whole source-document corpus.
- It does not require the managed Honcho service; self-hosting is valid.

## GBrain

Upstream: [garrytan/gbrain](https://github.com/garrytan/gbrain)

Upstream positioning:

- a personal/company brain layer for agent platforms;
- “search gives you raw pages; GBrain gives you the answer”;
- PGLite by default, Postgres/pgvector for scale;
- markdown/page corpus with import/capture/sync paths;
- hybrid retrieval, search modes, reranking, and source-tier boosts;
- knowledge graph from wikilinks/entity refs/typed edges;
- schema packs for page/link types and safer agent-curated structure;
- `search` for retrieval and `think` for synthesized cited answers with gap analysis;
- brain-agent loop: read before responding, write/update after new signal, then sync;
- MCP server over stdio or HTTP;
- HTTP server supports admin UI, OAuth-style client registration/scoping, and deployment paths;
- topologies include single-machine, cross-machine thin client, and split-engine patterns.

How this guide uses GBrain:

- GBrain is the explicit evidence/corpus layer.
- A local HTTP MCP service is recommended for long-running Hermes gateways.
- PGLite is a good pilot default; Postgres is preferred for concurrency, teams, or large brains.
- GBrain claims should be cited back to pages/sources when they matter.

What this guide does **not** claim:

- It does not claim GBrain replaces Honcho's peer/session memory.
- It does not claim PGLite is best for every deployment.
- It does not claim all GBrain write/admin tools should be exposed to an autonomous agent immediately.

## Integration thesis

The guide's thesis is not “one memory system wins.”

The thesis is:

```text
Honcho = relationship/session/user continuity
GBrain = explicit source/corpus/evidence brain
Hermes = runtime/router/action layer
```

That thesis matches both the upstream projects' stated roles and the operational shape of a local Hermes deployment that uses Honcho for memory while exposing GBrain as a separate MCP research/corpus tool.

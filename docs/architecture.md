# Architecture

## Three systems, three jobs

This stack is built around a simple separation of concerns:

```text
Hermes = runtime and router
Honcho = relationship and session memory
GBrain = explicit evidence and research corpus
```

The goal is not to bolt on “memory” as one vague feature. The goal is to give an agent **layered memory**: one layer for the human relationship, one layer for durable knowledge, and one runtime that knows how to combine them.

## Hermes Agent

Hermes is the **agent operating layer**.

It receives work from:

- CLI sessions;
- OpenAI-compatible API clients;
- Matrix/Telegram/Discord/Slack/etc. gateways;
- webhooks;
- cron jobs and background tasks;
- other automation systems.

Hermes then:

- builds the model prompt;
- selects providers/models;
- exposes tools;
- calls MCP servers;
- manages skills and procedural memory;
- schedules jobs;
- executes local actions where allowed;
- asks the right memory layer for context.

In this pattern Hermes is the **actor**. It should not become the place where every source document, personal conclusion, and long-term research trail is dumped. It coordinates the other layers.

## Honcho

Honcho is the **relationship and continuity layer**.

It models the participants in the interaction: the user, the assistant, and optionally other peers/workspaces. It stores and derives context that helps the agent maintain continuity across sessions.

Honcho is where you want things like:

- stable user preferences;
- peer cards;
- session summaries;
- observations and conclusions;
- recent context;
- “how this user likes to work”;
- “how this assistant tends to work”;
- “what the user appears to expect from this assistant”;
- “what the assistant has observed from its own perspective”;
- “what the assistant should remember about this relationship.”

Honcho is powerful because a useful personal agent is not just answering isolated questions. It is participating in a long-running collaboration. The agent needs to know what has been tried, what the user hates repeating, how direct or verbose to be, and what ongoing context should shape the next move.

The important nuance: Honcho does not only model the user as a static profile. It can model **peers and perspectives**: the user, the assistant, a group, a workspace, or another recurring participant. That means the memory layer can represent relationship-shaped facts such as “how the user sees the assistant,” “how the assistant has learned to behave with this user,” and “what patterns have emerged between them.” Its waking reasoning and experimental dreaming/consolidation loops are about those evolving representations, not just transcript search.

Honcho answers:

- “Who is this user?”
- “What do they prefer?”
- “What did we learn about working together?”
- “What happened recently?”
- “How is the assistant itself being shaped by repeated interactions?”
- “What does one peer appear to know, expect, or believe about another?”
- “What stable conclusions should shape this response?”

## GBrain

GBrain is the **explicit evidence layer**.

It treats knowledge as a corpus: markdown pages, chunks, links, backlinks, embeddings, retrieval results, citations, and graph relationships.

GBrain is where you want things like:

- research notes;
- source documents;
- project specifications;
- architecture docs;
- literature notes;
- meeting notes;
- long-running investigations;
- cited synthesis;
- contradictions and gaps.

GBrain is powerful because it gives the agent something better than vague memory. It gives it an inspectable body of evidence that can be queried, traversed, improved, and audited.

GBrain answers:

- “What does the corpus say?”
- “Which page supports this claim?”
- “How are these notes connected?”
- “What conflicts with this?”
- “What is missing?”

## High-level flow

```text
User / API / gateway / cron
        │
        ├── optional n8n reflex layer
        │     └─ heartbeat checks, webhook glue, retry/debounce
        │
        ▼
Hermes Agent
        │
        ├── Honcho
        │     └─ relationship, peer, session, preference context
        │
        ├── GBrain
        │     └─ corpus search, graph links, citations, synthesis
        │
        └── Tools / MCP / models
              └─ action, retrieval, generation, automation
        │
        ▼
Response, action, document update, or scheduled workflow
```

## Why not use only Honcho?

Honcho is excellent for continuity. It is not the right place to dump an entire research library.

If you use Honcho as the only memory layer, you risk:

- burying source documents inside conversation summaries;
- losing citation boundaries;
- mixing personal facts with external evidence;
- creating answers that feel remembered but are hard to audit;
- overloading a relational memory system with corpus-management work.

Honcho should remember the collaboration, not pretend to be a full research database.

## Why not use only GBrain?

GBrain is excellent for source-backed knowledge. It is not the right place to infer the user's relationship context every turn.

If you use GBrain as the only memory layer, you risk:

- forcing the agent to rediscover the user from notes;
- losing conversational nuance;
- making the agent cold and generic;
- mixing “the user prefers concise answers” with “this paper claims X”;
- treating all memory as documents instead of lived interaction.

GBrain should remember the evidence, not impersonate a relationship model.

## Why the combination works

The combination is powerful because real agent work often needs both kinds of context.

A good answer may need to know:

1. what the source material says;
2. which claims are well supported;
3. what the user already knows;
4. what the user cares about;
5. how direct, cautious, technical, or brief the answer should be;
6. whether this connects to an ongoing plan.

That is not one retrieval problem. It is layered context assembly.

| Question | Honcho contributes | GBrain contributes |
|---|---|---|
| “What should I do next?” | goals, preferences, recent state | evidence, open questions, project notes |
| “Explain this paper in my language.” | style, level, prior knowledge | paper notes and citations |
| “Are we contradicting ourselves?” | previous decisions | corpus links and source claims |
| “Prepare a plan for this project.” | working style and constraints | specs, docs, references, dependencies |
| “What changed since last time?” | session continuity | updated pages, new imports, graph changes |

## Local-first topology

Recommended starting topology:

```text
Hermes gateway/API     http://127.0.0.1:8642
Honcho API             http://127.0.0.1:8000
GBrain HTTP MCP        http://127.0.0.1:3131/mcp
optional n8n UI/API    http://127.0.0.1:5678
optional reflex probe  http://127.0.0.1:<local-port>/heartbeat
```

The important plumbing choice is that **one persistent GBrain HTTP service owns the brain database**. Hermes connects to that service over MCP. This is safer for long-running gateways than spawning a fresh stdio GBrain process for every agent session, especially with PGLite.

n8n is optional. When included, treat it as a reflex layer: it schedules checks and forwards compact events. Hermes still decides; Honcho still carries relationship memory; GBrain still carries source-backed evidence.

Start with localhost. Do not expose memory or corpus services publicly until authentication, TLS, backups, and audit boundaries are in place.

## Operating principle

The agent should not blindly call every memory tool every turn.

Use:

- **Honcho** when identity, preference, relationship, or recent conversation context matters;
- **GBrain** when documents, citations, search, graph links, or evidence matter;
- **both** when the user asks for personalized judgment over a source-backed corpus;
- **neither** for simple tasks where no durable context is needed.

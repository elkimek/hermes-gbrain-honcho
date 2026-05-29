# Configuration

This page shows generic config shapes. Exact file paths and config keys may change with upstream versions; prefer upstream docs if they conflict.

## Honcho in Hermes

Hermes can use Honcho as its persistent memory provider. The important concepts are:

- `base_url` / `baseUrl`: where the Honcho API is reachable;
- `workspace`: the logical workspace for this agent deployment;
- `peerName`: the stable human/user peer name;
- `aiPeer`: the stable assistant peer name;
- `pinUserPeer`: whether gateway/platform runtime IDs should collapse into one stable user peer.

Example shape:

```json
{
  "base_url": "http://127.0.0.1:8000",
  "workspace": "hermes",
  "peerName": "user",
  "aiPeer": "assistant",
  "pinUserPeer": true
}
```

Why `pinUserPeer` matters: gateway/platform IDs can vary by platform. Pinning makes the same human map to the same Honcho peer across CLI, Matrix, Telegram, API, or other inputs.

Template: `templates/honcho.json`.

## GBrain as a Hermes MCP server

Recommended local HTTP MCP shape:

```yaml
mcp_servers:
  gbrain:
    url: "http://127.0.0.1:3131/mcp"
    transport: http
    headers:
      Authorization: "Bearer ${GBRAIN_MCP_TOKEN}"
    toolsets:
      - gbrain
```

Create or obtain `GBRAIN_MCP_TOKEN` from your GBrain HTTP server/admin/auth flow, then put it in `~/.hermes/.env` or your service manager environment. Do not commit it.

If your GBrain server uses stdio instead:

```yaml
mcp_servers:
  gbrain:
    command: "gbrain"
    args: ["serve"]
    transport: stdio
    toolsets:
      - gbrain
```

For a long-running Hermes gateway, HTTP is usually easier to operate because the GBrain service has one stable process owner. With PGLite, this matters: multiple stdio `gbrain serve` processes can fight over the same local database.

Template: `templates/hermes-mcp-gbrain.yaml`.

## Environment variables

Keep secrets in `.env` or your service manager, not in committed YAML.

Common values:

```text
GBRAIN_MCP_TOKEN: <token issued/accepted by your GBrain HTTP MCP server>
OPENAI_API_KEY: <provider-key-if-used>
OPENROUTER_API_KEY: <provider-key-if-used>
ZEROENTROPY_API_KEY: <provider-key-if-used>
ANTHROPIC_API_KEY: <provider-key-if-used>
HONCHO_API_KEY: <managed-honcho-key-if-used>
```

Use only the provider keys required by your chosen models/embeddings/rerankers.

## Tool exposure tiers

Start conservative.

### Tier 1 — read-only / safe

- identity
- stats
- health
- doctor
- list pages
- get page
- search/query
- links/backlinks

### Tier 2 — synthesis

- think / summarize / cited synthesis

### Tier 3 — write/admin

- page writes
- schema mutation
- imports
- embedding maintenance
- deletions
- job/admin tools

Do not expose Tier 3 to autonomous loops until you have backups, audit logs, and a rollback plan.

## Model/provider boundary

Self-hosting Honcho and GBrain keeps their databases local. It does not automatically make generation, embeddings, or reranking local. If GBrain or Hermes calls cloud LLM/embedding providers, request content may leave the machine.

Choose providers deliberately:

- local models for maximum privacy;
- hosted API models for convenience and quality;
- cheap retrieval + expensive judgment for cost control;
- explicit escalation only for high-stakes synthesis.

### Example GBrain model lanes

For sensitive research corpora, split model use by risk rather than using one model everywhere:

```text
cheap/current utility model = scout/propose/classify
frontier/deep model         = judge/accept/synthesize
```

Example OpenRouter-style config:

```bash
gbrain config set chat_model openrouter:google/gemini-3-flash-preview
gbrain config set models.chat openrouter:google/gemini-3-flash-preview
gbrain config set models.expansion openrouter:google/gemini-3-flash-preview
gbrain config set facts.extraction_model openrouter:google/gemini-3-flash-preview
gbrain config set models.dream.propose_takes openrouter:google/gemini-3-flash-preview

gbrain config set models.dream.grade_takes openrouter:openai/gpt-5.5
gbrain config set models.dream.extract_patterns openrouter:openai/gpt-5.5
gbrain config set models.drift openrouter:openai/gpt-5.5
gbrain config set models.auto_think openrouter:openai/gpt-5.5
gbrain config set models.think openrouter:openai/gpt-5.5

gbrain config set embedding_model openrouter:openai/text-embedding-3-small
gbrain config set search.reranker.enabled true
gbrain config set search.reranker.model zeroentropyai:zerank-2
```

Treat cheap-lane extraction as proposal generation. Durable corpus changes should be manually reviewed or judged by the deep lane.

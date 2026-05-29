# Install for agents

This is the short path for an AI coding/ops agent that was handed this repo and asked to set up Hermes + Honcho + GBrain.

Read `AGENTS.md` first. Then follow this file.

## 0. Do not start by changing things

Start with inspection:

```bash
command -v hermes || true
command -v gbrain || true
command -v bun || true
curl -fsS http://127.0.0.1:8642/health || true
curl -fsS http://127.0.0.1:8000/health || curl -fsS http://127.0.0.1:8000/openapi.json >/dev/null || true
curl -fsS http://127.0.0.1:3131/health || true
```

Then run the repo's safe checks:

```bash
bash install.sh --dry-run
bash install.sh --check-only
```

## 1. Decide what path the user needs

| Situation | Path |
|---|---|
| Hermes is missing | Install Hermes from upstream first. |
| Honcho is missing | Use managed Honcho or self-host it from upstream/the user's chosen guide. |
| GBrain is missing | Install GBrain CLI, usually with Bun. |
| All pieces exist | Configure Hermes to use Honcho and the GBrain MCP service. |
| Existing setup is already working | Do not reinstall; only add missing config or docs. |

## 2. Bootstrap conservatively

Default apply mode:

```bash
bash install.sh
```

This does not start services or install missing runtimes by default.

Use these only with user approval:

```bash
bash install.sh --install-missing
bash install.sh --start-services
bash install.sh --force-overwrite
```

## 3. Configure the pieces

Use these templates as examples, not blind replacements:

```text
templates/honcho.json
templates/hermes-mcp-gbrain.yaml
templates/gbrain-http.service
templates/agent-routing-policy.md
```

For a long-running Hermes gateway, prefer GBrain over HTTP MCP:

```text
http://127.0.0.1:3131/mcp
```

Do not spawn multiple stdio GBrain servers against the same local PGLite database unless you know the lock behavior is safe.

## 4. Verify

Run:

```bash
curl -fsS http://127.0.0.1:8642/health
curl -fsS http://127.0.0.1:8000/health || curl -fsS http://127.0.0.1:8000/openapi.json >/dev/null
gbrain doctor
hermes mcp list
hermes mcp test gbrain
```

Then test behavior:

1. A preference/session question should use Honcho.
2. A source/corpus question should use GBrain.
3. A personalized evidence question should use both.

## 5. Report back like a human

Give the user:

- what was already working;
- what changed;
- what still needs manual secrets/API keys;
- what commands passed;
- what to do next.

Do not paste huge logs unless asked.

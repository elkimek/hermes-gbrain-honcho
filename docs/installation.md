# Installation

This guide assumes Linux with systemd user services. Adapt the service files for macOS, WSL, Docker-only, or remote servers.

## Prerequisites

Required for the full stack:

- Git
- curl
- Python 3.10+
- Hermes Agent installed and working
- Honcho, either managed or self-hosted
- GBrain CLI and its runtime dependencies
- systemd user services if you want persistent local daemons

Useful checks:

```bash
git --version
curl --version
python3 --version
hermes --version
```

If self-hosting Honcho, you will usually also need Docker and Docker Compose:

```bash
docker --version
docker compose version
```

## Option A: safe bootstrap script

Download the script:

```bash
curl -fsSL https://raw.githubusercontent.com/elkimek/hermes-gbrain-honcho/main/install.sh -o /tmp/hermes-gbrain-honcho-install.sh
```

Run a no-side-effects preview first:

```bash
bash /tmp/hermes-gbrain-honcho-install.sh --dry-run
```

Run read-only checks:

```bash
bash /tmp/hermes-gbrain-honcho-install.sh --check-only
```

Apply the conservative bootstrap:

```bash
bash /tmp/hermes-gbrain-honcho-install.sh
```

The default apply mode is intentionally cautious. It prepares a guide checkout, prepares a markdown corpus directory, and writes only missing placeholder files. It does **not** start services, overwrite an existing service file, or install missing runtimes unless you opt in.

### Bootstrap flags

| Flag | Effect |
|---|---|
| `--dry-run` | Print commands that would run; make no changes. |
| `--check-only` | Check local commands/endpoints; make no changes. |
| `--install-missing` | Install missing Bun/GBrain user-space tooling where possible. |
| `--start-services` | Enable/start the optional GBrain user service. |
| `--force-overwrite` | Replace generated service/template files if they already exist. |

Environment overrides:

```bash
INSTALL_DIR=~/hermes-gbrain-honcho \
BRAIN_DIR=~/brain \
HONCHO_URL=http://127.0.0.1:8000 \
GBRAIN_PORT=3131 \
bash /tmp/hermes-gbrain-honcho-install.sh --dry-run
```

## Option B: manual install

### 1. Install or verify Hermes

Follow upstream Hermes docs:

```bash
curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash
hermes doctor
```

Hermes is the runtime that will call Honcho and GBrain. Make sure ordinary Hermes chat/tool use works before adding extra memory layers.

### 2. Install Honcho

You can use managed Honcho or self-host it.

Managed Honcho is simpler. Self-hosted Honcho keeps the database on your own infrastructure.
For self-hosting, start with the upstream Honcho guide: [Honcho self-hosting](https://github.com/plastic-labs/honcho#self-hosting). It covers the Docker path, local development path, required database, and model/API-key environment variables. This repo only shows where Honcho plugs into Hermes after it is running.

The service should expose a local API such as:

```text
http://127.0.0.1:8000
```

Verify:

```bash
curl -fsS http://127.0.0.1:8000/health || curl -fsS http://127.0.0.1:8000/openapi.json >/dev/null
```

### 3. Install GBrain

Typical CLI install:

```bash
bun install -g github:garrytan/gbrain
# or follow the current upstream GBrain install docs
```

Initialize a local brain with PGLite in or near your chosen corpus directory:

```bash
mkdir -p ~/brain
cd ~/brain
gbrain init --pglite
gbrain doctor
```

Create a markdown corpus:

```bash
cat > ~/brain/README.md <<'EOF'
# Brain

This is the markdown source of truth for GBrain.
EOF

gbrain import ~/brain
gbrain query "what is in this brain?"
```

### 4. Run GBrain as an HTTP MCP service

For Hermes MCP integration, run GBrain on localhost over HTTP:

```bash
gbrain serve --http --bind 127.0.0.1 --port 3131
```

For persistent service setup, see `templates/gbrain-http.service`.

### 5. Configure Hermes

Add Honcho memory config and GBrain MCP config. See [Configuration](configuration.md).

Then reload/restart the relevant Hermes process:

```bash
hermes mcp list
hermes mcp test gbrain
hermes gateway restart
```

## Verification checklist

- Hermes responds normally.
- Honcho health endpoint responds.
- GBrain doctor passes.
- GBrain can import/query a small markdown corpus.
- Hermes can discover GBrain MCP tools.
- A Honcho memory/context call works through Hermes.
- A combined task can use both personal/session context and corpus evidence.

## Safe testing without touching an existing install

The safest tests are:

```bash
bash install.sh --dry-run
bash install.sh --check-only
bash -n install.sh
```

For a more realistic sandbox, point the script at temporary directories and do **not** pass `--start-services`:

```bash
TMP=$(mktemp -d)
INSTALL_DIR="$TMP/guide" BRAIN_DIR="$TMP/brain" bash install.sh --dry-run
INSTALL_DIR="$TMP/guide" BRAIN_DIR="$TMP/brain" bash install.sh
```

That exercises file creation/import paths without overwriting existing service files or starting daemons. If you also pass `--install-missing`, the script may install user-space tooling, so keep that opt-in deliberate.

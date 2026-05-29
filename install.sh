#!/usr/bin/env bash
set -euo pipefail

REPO_URL="${REPO_URL:-}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/hermes-gbrain-honcho}"
BRAIN_DIR="${BRAIN_DIR:-$HOME/brain}"
GBRAIN_PORT="${GBRAIN_PORT:-3131}"
HONCHO_URL="${HONCHO_URL:-http://127.0.0.1:8000}"
DRY_RUN=0
CHECK_ONLY=0
START_SERVICES=0
FORCE_OVERWRITE=0
INSTALL_MISSING=0

say() { printf '\n\033[1;36m%s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m%s\033[0m\n' "$*"; }
info() { printf '%s\n' "$*"; }
need() { command -v "$1" >/dev/null 2>&1; }

usage() {
  cat <<EOF
Hermes + Honcho + GBrain bootstrap

Usage:
  bash install.sh [options]

Safe modes:
  --dry-run          Print what would happen; make no changes
  --check-only       Check local prerequisites and endpoints; make no changes

Opt-in side effects:
  --install-missing  Install missing Bun and GBrain CLI user-space tooling
  --start-services   Enable/start the optional gbrain-http user service
  --force-overwrite  Overwrite existing generated service/template files

Configuration:
  INSTALL_DIR=...    Guide checkout path        (default: ~/hermes-gbrain-honcho)
  REPO_URL=...        Optional guide repo URL for cloning templates
  BRAIN_DIR=...      Markdown corpus path       (default: ~/brain)
  HONCHO_URL=...     Honcho API URL             (default: http://127.0.0.1:8000)
  GBRAIN_PORT=...    GBrain HTTP MCP port       (default: 3131)

Recommended first run:
  bash install.sh --dry-run
  bash install.sh --check-only
EOF
}

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --check-only) CHECK_ONLY=1 ;;
    --install-missing) INSTALL_MISSING=1 ;;
    --start-services) START_SERVICES=1 ;;
    --force-overwrite) FORCE_OVERWRITE=1 ;;
    -h|--help) usage; exit 0 ;;
    *) warn "Unknown option: $arg"; usage; exit 2 ;;
  esac
done

if [ "$CHECK_ONLY" = "1" ]; then DRY_RUN=1; fi

run() {
  if [ "$DRY_RUN" = "1" ]; then
    printf '[dry-run]'
    for a in "$@"; do printf ' %q' "$a"; done
    printf '\n'
  else
    "$@"
  fi
}

run_shell() {
  if [ "$DRY_RUN" = "1" ]; then
    printf '[dry-run] %s\n' "$*"
  else
    bash -lc "$*"
  fi
}

say "Hermes + Honcho + GBrain bootstrap"
info "Mode: $([ "$CHECK_ONLY" = "1" ] && echo check-only || { [ "$DRY_RUN" = "1" ] && echo dry-run || echo apply; })"
info "Install dir: $INSTALL_DIR"
info "Brain dir:   $BRAIN_DIR"
info "Honcho URL:  $HONCHO_URL"
info "GBrain MCP:  http://127.0.0.1:$GBRAIN_PORT/mcp"

say "Checking prerequisites"
for cmd in git curl; do
  if need "$cmd"; then
    info "ok: $cmd"
  else
    warn "missing: $cmd is required"
    exit 1
  fi
done

say "Checking Hermes"
if need hermes; then
  hermes --version || true
else
  warn "Hermes CLI not found. Install Hermes first:"
  info "curl -fsSL https://raw.githubusercontent.com/NousResearch/hermes-agent/main/scripts/install.sh | bash"
fi
if curl -fsS --max-time 3 "http://127.0.0.1:8642/health" >/dev/null 2>&1; then
  info "Hermes API appears reachable at http://127.0.0.1:8642"
else
  warn "Hermes API is not reachable at http://127.0.0.1:8642. This is okay if the gateway/API is not running yet."
fi

say "Checking Honcho"
if curl -fsS --max-time 3 "$HONCHO_URL/health" >/dev/null 2>&1 || curl -fsS --max-time 3 "$HONCHO_URL/openapi.json" >/dev/null 2>&1; then
  info "Honcho appears reachable at $HONCHO_URL"
else
  warn "Honcho is not reachable at $HONCHO_URL. This is okay if you have not installed/configured it yet."
fi

say "Checking Bun / GBrain"
if need bun; then
  info "ok: bun"
elif [ "$INSTALL_MISSING" = "1" ]; then
  warn "Bun not found. Installing Bun user-space because --install-missing was passed."
  run_shell "curl -fsSL https://bun.sh/install | bash"
  export PATH="$HOME/.bun/bin:$PATH"
else
  warn "Bun not found. Re-run with --install-missing if you want this script to install it."
fi

if need gbrain; then
  info "ok: gbrain"
elif [ "$INSTALL_MISSING" = "1" ]; then
  if ! need bun; then
    warn "Cannot install GBrain because Bun is still not available in PATH."
  else
    say "Installing GBrain CLI because --install-missing was passed"
    run bun install -g github:garrytan/gbrain
    export PATH="$HOME/.bun/bin:$PATH"
  fi
else
  warn "GBrain CLI not found. Re-run with --install-missing or install it manually."
fi

if curl -fsS --max-time 3 "http://127.0.0.1:$GBRAIN_PORT/health" >/dev/null 2>&1; then
  info "GBrain HTTP service appears reachable at http://127.0.0.1:$GBRAIN_PORT"
else
  warn "GBrain HTTP service is not reachable at http://127.0.0.1:$GBRAIN_PORT. This is okay before setup, but Hermes MCP will need it later."
fi

if [ "$CHECK_ONLY" = "1" ]; then
  say "Check-only complete"
  exit 0
fi

say "Preparing guide checkout"
if [ -d "$INSTALL_DIR/.git" ]; then
  if [ "$DRY_RUN" = "1" ]; then
    run git -C "$INSTALL_DIR" pull --ff-only
  else
    git -C "$INSTALL_DIR" pull --ff-only || warn "Could not fast-forward guide repo; continuing with local copy."
  fi
elif [ -d "$INSTALL_DIR" ]; then
  info "Using existing non-git guide directory at $INSTALL_DIR"
elif [ -n "$REPO_URL" ]; then
  run git clone "$REPO_URL" "$INSTALL_DIR"
else
  warn "No guide checkout found at $INSTALL_DIR and REPO_URL is not set; continuing with built-in templates."
fi

say "Preparing markdown corpus"
run mkdir -p "$BRAIN_DIR"
if [ ! -f "$BRAIN_DIR/README.md" ]; then
  if [ "$DRY_RUN" = "1" ]; then
    info "[dry-run] create $BRAIN_DIR/README.md"
  else
    cat > "$BRAIN_DIR/README.md" <<'EOF'
# Brain

This markdown repository is the source of truth for GBrain.
EOF
  fi
else
  info "ok: existing $BRAIN_DIR/README.md left untouched"
fi

say "Initializing/checking GBrain"
if need gbrain; then
  run_shell "cd \"$BRAIN_DIR\" && gbrain init --pglite"
  run_shell "cd \"$BRAIN_DIR\" && gbrain doctor || true"
  run_shell "cd \"$BRAIN_DIR\" && gbrain import \"$BRAIN_DIR\" || true"
else
  warn "Skipping GBrain initialization because gbrain is not installed."
fi

say "Preparing optional GBrain user service"
SERVICE_DIR="$HOME/.config/systemd/user"
SERVICE_PATH="$SERVICE_DIR/gbrain-http.service"
ENV_DIR="$HOME/.gbrain"
ENV_PATH="$ENV_DIR/gbrain.env"
run mkdir -p "$SERVICE_DIR" "$ENV_DIR"

if [ -f "$SERVICE_PATH" ] && [ "$FORCE_OVERWRITE" != "1" ]; then
  warn "Existing $SERVICE_PATH left untouched. Pass --force-overwrite to replace it."
elif [ -f "$INSTALL_DIR/templates/gbrain-http.service" ]; then
  if [ "$DRY_RUN" = "1" ]; then
    info "[dry-run] render $INSTALL_DIR/templates/gbrain-http.service to $SERVICE_PATH with port $GBRAIN_PORT"
  else
    sed "s/--port 3131/--port ${GBRAIN_PORT}/g" "$INSTALL_DIR/templates/gbrain-http.service" > "$SERVICE_PATH"
  fi
else
  if [ "$DRY_RUN" = "1" ]; then
    info "[dry-run] write built-in gbrain-http.service to $SERVICE_PATH"
  else
    cat > "$SERVICE_PATH" <<EOF
[Unit]
Description=GBrain HTTP MCP service
After=network.target

[Service]
Type=simple
WorkingDirectory=%h
EnvironmentFile=-%h/.gbrain/gbrain.env
ExecStart=%h/.bun/bin/gbrain serve --http --bind 127.0.0.1 --port ${GBRAIN_PORT}
Restart=on-failure
RestartSec=5

[Install]
WantedBy=default.target
EOF
  fi
fi

if [ ! -f "$ENV_PATH" ]; then
  if [ "$DRY_RUN" = "1" ]; then
    info "[dry-run] create $ENV_PATH with optional provider-key placeholders"
  else
    cat > "$ENV_PATH" <<EOF
# Optional provider/model keys used by your GBrain configuration.
# Do not commit real secrets.
# OPENAI_API_KEY=
# ANTHROPIC_API_KEY=
# ZEROENTROPY_API_KEY=
EOF
    chmod 600 "$ENV_PATH"
  fi
else
  info "ok: existing $ENV_PATH left untouched"
fi

if [ "$START_SERVICES" = "1" ]; then
  if command -v systemctl >/dev/null 2>&1; then
    run systemctl --user daemon-reload
    run systemctl --user enable --now gbrain-http.service
  else
    warn "systemctl not found; start GBrain manually."
  fi
else
  warn "Not starting services by default. To enable/start GBrain HTTP service, re-run with --start-services."
fi

say "Next: configure Hermes"
cat <<EOF
1. Copy/merge templates/honcho.json into your Hermes Honcho config.
2. Merge templates/hermes-mcp-gbrain.yaml into ~/.hermes/config.yaml.
3. Create/obtain a GBrain MCP token and store it in Hermes as GBRAIN_MCP_TOKEN.
4. Reload MCP or restart the relevant Hermes process.

Useful checks:
  hermes mcp list
  hermes mcp test gbrain
  hermes gateway restart
EOF

say "Bootstrap complete"

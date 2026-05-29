# Operations

## Daily health checks

Hermes:

```bash
hermes status --all
curl -fsS http://127.0.0.1:8642/health
```

Honcho:

```bash
curl -fsS http://127.0.0.1:8000/health || curl -fsS http://127.0.0.1:8000/openapi.json >/dev/null
```

GBrain:

```bash
gbrain doctor
curl -fsS http://127.0.0.1:3131/health || true
```

Optional n8n/reflex probe:

```bash
curl -fsS http://127.0.0.1:<local-port>/health || true
```

A heartbeat workflow should stay silent on success and alert only after debounce/retry. If n8n Code nodes wedge in `running`, move probe logic into a local service and call it through an HTTP Request node.

## GBrain import/embed maintenance

If GBrain uses PGLite, avoid multiple processes owning the same database during maintenance.

Safe pattern:

```bash
systemctl --user stop gbrain-http.service || true

gbrain import ~/brain
gbrain doctor

gbrain embed || true

systemctl --user start gbrain-http.service
```

Why: a long-running HTTP service plus a CLI maintenance command can fight over PGLite locks. A server-backed Postgres setup is better for multi-process operation.

## GBrain dream maintenance

Treat dream/autopilot as a maintenance operation, not as ordinary retrieval.

For PGLite pilots:

```bash
systemctl --user stop gbrain-http.service || true
gbrain dream --dry-run --json > dream-dry-run.json
systemctl --user start gbrain-http.service
curl -fsS http://127.0.0.1:3131/health
```

Inspect the dry-run before accepting or scheduling anything. A useful routing pattern is:

| Phase | Lane |
|---|---|
| propose candidate takes/facts/patterns | cheap/current utility model |
| grade, accept, promote, synthesize durable conclusions | frontier/deep model |
| embed/rerank | dedicated embedding/reranking models |

This keeps cost under control without letting a cheap model quietly rewrite the research corpus.

## Corpus discipline

Use a git-tracked markdown repo as the source of truth.

Suggested layout:

```text
brain/
  sources/       imported source notes and documents
  concepts/      synthesized concepts and models
  projects/      project notes and specs
  meetings/      meeting notes
  daily/         daily notes
  references/    runbooks and architecture docs
```

Commit meaningful changes:

```bash
cd ~/brain
git status --short
git add <intentional-files>
git commit -m "docs: update brain notes"
```

## Backups

Back up all three layers:

| Layer | Back up |
|---|---|
| Hermes | config, `.env`, sessions, skills, cron jobs |
| Honcho | PostgreSQL database volume/dump |
| GBrain | markdown corpus repo, GBrain DB, config |

Example Honcho dump:

```bash
docker compose exec database pg_dump -U honcho honcho > honcho-backup.sql
```

Example GBrain corpus backup:

```bash
cd ~/brain
git status --short
git push
```

## Restart order

When changing configuration:

1. Update config files.
2. Restart the affected service only.
3. Verify health endpoints.
4. Run one real end-to-end query.

Avoid restarting every layer unless necessary.

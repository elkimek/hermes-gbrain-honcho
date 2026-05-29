# Troubleshooting

## Hermes cannot see GBrain tools

Check:

```bash
hermes mcp list
hermes mcp test gbrain
curl -fsS http://127.0.0.1:3131/health || true
```

Common causes:

- GBrain HTTP service is not running.
- URL path is wrong (`/mcp` vs root URL).
- Bearer token mismatch.
- Hermes gateway has not been restarted/reloaded after config changes.

## GBrain CLI works but HTTP service fails

Check the service logs:

```bash
systemctl --user status gbrain-http.service --no-pager
journalctl --user -u gbrain-http.service -n 100 --no-pager
```

If using PGLite, stop other GBrain processes before maintenance commands.

## PGLite lock or corruption warnings

Use a single owner during maintenance:

```bash
systemctl --user stop gbrain-http.service || true
gbrain doctor
gbrain import ~/brain
systemctl --user start gbrain-http.service
```

For multi-process or multi-user setups, prefer Postgres + pgvector instead of PGLite.

## Honcho memory does not reflect the right user

Check the Hermes Honcho config:

```json
{
  "peerName": "user",
  "aiPeer": "assistant",
  "pinUserPeer": true
}
```

If platform-specific runtime IDs create separate peers, pin the user peer and restart Hermes.

## `git push` fails but GitHub API works

This is usually credential helper or global URL rewrite confusion. For small docs repos, the GitHub Contents API can bootstrap files safely. Long term, fix Git authentication so the local repo can push normally.

## Answers cite weak or stale GBrain pages

Improve the corpus:

- split overly long pages
- add explicit links/backlinks
- add source dates
- mark stale notes
- create synthesis pages that summarize clusters
- run a fixed query battery after changes

## Agent overuses one memory layer

Add explicit routing instructions to the agent/system prompt:

```text
Use Honcho for relational/session memory.
Use GBrain for explicit source-backed corpus memory.
Use both only when the answer requires both personal context and evidence.
```

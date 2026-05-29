# Reflex automation with n8n

Hermes, Honcho, and GBrain are the thinking stack. n8n can sit beside them as a small reflex layer.

Use n8n for boring, deterministic checks:

- service heartbeat checks;
- webhook fan-in;
- retry/debounce logic;
- cheap scheduled scouts;
- direct alerts that do not need an LLM.

Do not use n8n to make the assistant chatter on a timer. Silence is the success path.

## Recommended shape

```text
n8n schedule/webhook
  -> cheap deterministic probe
  -> if healthy: stop silently
  -> if failing: POST compact JSON to Hermes webhook
  -> Hermes decides what to say or do
```

For local private deployments, keep everything on loopback:

```text
n8n                http://127.0.0.1:5678
Hermes API         http://127.0.0.1:8642/health
Hermes webhook     http://127.0.0.1:8644/health
Honcho             http://127.0.0.1:8000/health
GBrain             http://127.0.0.1:3131/health
optional probe     http://127.0.0.1:<local-port>/heartbeat
```

## Code-node caution

n8n Code nodes are convenient, but they depend on n8n's task-runner path. If scheduled Code-node executions start and stay `running` with only the trigger node recorded, move the deterministic work out of the Code node.

The low-risk fallback is:

1. Put the probe logic in a tiny local service, cron job, or script.
2. Have n8n call it with a plain HTTP Request node.
3. Let that probe service POST to Hermes only on failure.
4. Keep successful checks silent.

This preserves n8n as the scheduler/reflex layer without making the whole watchdog depend on Code-node execution.

## Alert prompt shape

For a normal Hermes webhook, keep the payload compact:

```json
{
  "event": "infra_heartbeat_failed",
  "severity": "warning",
  "failed": [
    {"name": "GBrain", "status": 0, "error": "connect ECONNREFUSED"}
  ],
  "checked_at": "2026-01-01T00:00:00Z"
}
```

A good webhook prompt is:

```text
Infra heartbeat event from n8n.
Severity: {severity}
Failed checks: {failed}
Checked at: {checked_at}

Respond only if this is worth interrupting the user. Be brief and concrete. If the failure looks like planned maintenance or has already recovered, say so.
```

For pure forwarding, use Hermes webhook direct delivery / deliver-only mode if available, so healthy automation costs zero LLM tokens.

## Debounce planned maintenance

GBrain maintenance may briefly stop the HTTP service, especially with PGLite. Avoid false alarms by using one of:

- retry once after 30–60 seconds before alerting;
- require two consecutive failures;
- send recovery notices only when a previous alert was sent.

## Public safety

Do not publish workflow exports containing:

- webhook secrets;
- bearer tokens;
- real chat IDs;
- personal service names;
- private endpoint hostnames.

Use placeholders and describe the shape instead.

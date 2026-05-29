# Security

## Localhost first

Bind local services to loopback until you know exactly what you are exposing:

```text
127.0.0.1:8642   Hermes API
127.0.0.1:8000   Honcho API
127.0.0.1:3131   GBrain MCP
```

If you expose a service remotely, use TLS, authentication, firewall rules, and least-privilege tokens.

## Secrets handling

Never commit or print:

- API keys
- bearer tokens
- GitHub tokens
- database passwords
- OAuth refresh tokens
- session cookies
- private keys

Use `.env`, systemd `EnvironmentFile=`, Docker secrets, or a secret manager.

## MCP boundaries

MCP tools can be powerful. Treat them like an API surface.

Recommended rollout:

1. Read-only GBrain tools.
2. Synthesis tools.
3. Write tools only after backups and audit logging.
4. Admin/schema/delete tools only for trusted operators.

## Public guide hygiene

A public integration guide should never include:

- personal names or private identifiers
- private server IPs/domains
- real tokens, even masked in a reversible way
- private medical/project notes
- screenshots with account data
- internal-only operational details that reveal infrastructure

Use placeholders:

```text
your-user
your-workspace
/path/to/brain
127.0.0.1
Bearer <token>
```

## LLM provider privacy

Self-hosting Honcho/GBrain keeps the database local. It does **not** automatically make model inference local.

If you use cloud LLMs or embedding providers, request content may leave your machine. For maximum privacy, use local OpenAI-compatible inference for generation and a local embedding/reranking stack where possible.

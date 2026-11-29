# How Claude Code authenticates to the Backstage MCP server

**Demo default: a static token.** `backend.auth.externalAccess` in `aice-backstage/app-config.yaml`
accepts `BACKSTAGE_MCP_TOKEN` (subject `claude-code-harness`). Each repo's `.mcp.json` sends it as
`Authorization: Bearer ${BACKSTAGE_MCP_TOKEN}`, and the hooks use the same token. It is reliable on stage
and needs no browser round-trip.

**Production: per-developer OAuth.** Enable `auth.clientIdMetadataDocuments.enabled: true` (or Dynamic
Client Registration) and remove the `headers` block from `.mcp.json`. Claude Code then runs the OAuth flow
in the browser, and every tool call executes **as the developer**, with their catalog permissions,
scaffolder RBAC and an audit trail. The hooks would use a per-user token from the same flow.

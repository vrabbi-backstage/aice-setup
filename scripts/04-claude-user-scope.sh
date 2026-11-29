#!/usr/bin/env bash
# Make the Backstage MCP server and the baseline platform skills available in
# Claude Code everywhere (user scope) - e.g. in ./workspace where you ask
# Claude to create a brand-new service. The skills come from the catalog.
source "$(dirname "$0")/lib.sh"
load_env
claude mcp remove backstage --scope user >/dev/null 2>&1 || true
#claude mcp add --scope user --transport http backstage "$BACKSTAGE_URL/api/mcp-actions/v1" \
#  --header "Authorization: Bearer $BACKSTAGE_MCP_TOKEN"
claude mcp add --scope user --transport http backstage "$BACKSTAGE_URL/api/mcp-actions/v1"
ok "registered MCP server 'backstage' (user scope)"
node "$SETUP_DIR/scripts/install-user-skills.mjs"

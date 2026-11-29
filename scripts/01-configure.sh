#!/usr/bin/env bash
# Create ~/.config/aice/env: everything Backstage and the Claude Code hooks need.
#   - BACKSTAGE_MCP_TOKEN: static token the harness (MCP client + hooks) uses
#   - GITHUB_TOKEN: Backstage GitHub integration (discovery, publish:github) - taken from gh
#   - AUTH_GITHUB_CLIENT_ID/SECRET: GitHub OAuth app for sign-in (see docs/github-oauth-app.md)
source "$(dirname "$0")/lib.sh"

[ -f "$ENV_FILE" ] && info "updating $ENV_FILE" || info "creating $ENV_FILE"

current() { grep -s "^$1=" "$ENV_FILE" | head -1 | cut -d= -f2- | tr -d '"' || true; }

[ -n "$(current BACKSTAGE_URL)" ] || set_env_var BACKSTAGE_URL "${BACKSTAGE_URL:-http://localhost:7007}"

if [ -z "$(current BACKSTAGE_MCP_TOKEN)" ]; then
  set_env_var BACKSTAGE_MCP_TOKEN "$(node -e 'console.log(require("crypto").randomBytes(24).toString("base64url"))')"
  ok "generated BACKSTAGE_MCP_TOKEN"
fi

set_env_var GITHUB_TOKEN "$(gh auth token)"
ok "GITHUB_TOKEN from gh"

if [ -z "$(current AUTH_GITHUB_CLIENT_ID)" ]; then
  echo "GitHub OAuth app for Backstage sign-in (callback: http://localhost:7007/api/auth/github/handler/frame)"
  read -rp "  Client ID: " cid; read -rsp "  Client secret: " csec; echo
  set_env_var AUTH_GITHUB_CLIENT_ID "$cid"; set_env_var AUTH_GITHUB_CLIENT_SECRET "$csec"
fi

[ -n "$(current AWS_REGION)" ] || set_env_var AWS_REGION "${AWS_REGION:-us-east-1}"
ok "env written to $ENV_FILE (chmod 600). Hooks read it automatically; scripts source it."

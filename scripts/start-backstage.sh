#!/usr/bin/env bash
# Start Backstage (frontend :3000, backend :7007).
#   start-backstage.sh            GitHub mode: discovers vrabbi/aice-* repos (the live demo)
#   start-backstage.sh offline    reads sibling folders from disk (rehearsal / bad Wi-Fi)
# AWS ingestion + Kubernetes are added automatically when app-config.aws.yaml exists
# (written by 10-bootstrap-aws.sh).
source "$(dirname "$0")/lib.sh"
load_env
MODE="${1:-github}"
cd "$ROOT_DIR/aice-backstage"
CONFIGS=(--config app-config.yaml --config "app-config.$MODE.yaml")
[ -f app-config.aws.yaml ] && CONFIGS+=(--config app-config.aws.yaml) && info "AWS ingestion + EKS enabled"
[ -f app-config.local.yaml ] && CONFIGS+=(--config app-config.local.yaml)
info "Backstage in $MODE mode -> http://localhost:3000  (MCP: $BACKSTAGE_URL/api/mcp-actions/v1)"
exec node .yarn/releases/yarn-*.cjs start "${CONFIGS[@]}"

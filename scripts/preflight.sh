#!/usr/bin/env bash
# Run before going on stage: proves Backstage, MCP, every custom tool and every hook work.
source "$(dirname "$0")/lib.sh"
load_env
fail=0
check() { if eval "$2" >/tmp/aice-preflight.out 2>&1; then ok "$1"; else warn "$1"; sed 's/^/     /' /tmp/aice-preflight.out | head -5; fail=1; fi; }

mcp() { node "$SETUP_DIR/scripts/mcp-call.mjs" "$@"; }
check "Backstage MCP reachable at $BACKSTAGE_URL"           "mcp tools/list | grep -q get-service-context"
check "catalog has the 4 demo services"                    "mcp query-catalog-entities '{\"query\":{\"kind\":\"Component\",\"spec.type\":\"service\"},\"fields\":[\"metadata.name\"]}' | grep -c '\"name\"' | grep -qE '[4-9]'"
check "golden-path template registered"                    "mcp get-catalog-entity '{\"kind\":\"Template\",\"name\":\"node-microservice\"}'"
check "AI resources in catalog"                            "mcp match-ai-resources '{\"agent\":\"claude-code\",\"facts\":[\"typescript\",\"aws-lambda\"]}' | grep -q aws-lambda-node"
check "service context (orders-service)"                   "mcp get-service-context '{\"repoSlug\":\"$GH_OWNER/aice-orders-service\"}' | grep -q inventory-api"
check "reuse-before-build finds notifications-service"     "mcp find-similar-capabilities '{\"query\":\"send an order confirmation email to the customer\"}' | grep -q notifications-service"
check "blast radius (inventory-api has 3 consumers)"       "mcp api-blast-radius '{\"apiRef\":\"inventory-api\"}' | grep -q analytics-pipeline"

cd "$ROOT_DIR/aice-orders-service"
export CLAUDE_PROJECT_DIR="$PWD"
check "hook: session-start (orders-service)"              "echo '{}' | AICE_SKIP_SYNC=1 node .claude/hooks/session-start.mjs | grep -q 'Platform context'"
check "hook: reuse-before-build"                          "echo '{\"prompt\":\"send the customer an order confirmation email when an order is placed\"}' | node .claude/hooks/reuse-before-build.mjs | grep -q notifications"
if [ -d "$ROOT_DIR/aice-orders-service/.git" ]; then
  [ -z "$(git status --porcelain)" ] && ok "orders-service working tree clean" || warn "orders-service has local changes (run demo-reset.sh)"
fi
[ $fail -eq 0 ] && ok "PREFLIGHT PASSED" || die "preflight failed"

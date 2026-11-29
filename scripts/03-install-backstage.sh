#!/usr/bin/env bash
# Install Backstage dependencies and the service repos' npm dependencies.
source "$(dirname "$0")/lib.sh"
cd "$ROOT_DIR/aice-backstage"
info "yarn install (Backstage) - takes a few minutes the first time"
node .yarn/releases/yarn-*.cjs install
node .yarn/releases/yarn-*.cjs tsc
ok "Backstage installed and type-checks"
for r in "${SERVICE_REPOS[@]}"; do
  (cd "$ROOT_DIR/$r" && npm install --no-audit --no-fund --silent) && ok "npm install $r"
done

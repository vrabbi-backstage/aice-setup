#!/usr/bin/env bash
# Shared helpers for the AI Context Engine demo setup scripts.
set -euo pipefail

SETUP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ROOT_DIR="$(dirname "$SETUP_DIR")"          # the main demo folder (all repos are siblings)
GH_OWNER="${GH_OWNER:-vrabbi-backstage}"
ENV_FILE="${AICE_ENV_FILE:-$HOME/.config/aice/env}"

REPOS=(aice-setup aice-backstage aice-templates aice-ai-resources \
       aice-orders-service aice-inventory-service aice-payments-service aice-notifications-service)
SERVICE_REPOS=(aice-notifications-service aice-payments-service aice-inventory-service aice-orders-service)
# Repos the demo changes (services + AI resources) - pinned to a git tag by demo-baseline.sh
DEMO_REPOS=("${SERVICE_REPOS[@]}" aice-ai-resources aice-templates)
BASELINE_TAG="${BASELINE_TAG:-demo-baseline}"

info()  { printf '\033[36m==>\033[0m %s\n' "$*"; }
ok()    { printf '\033[32m ok\033[0m %s\n' "$*"; }
warn()  { printf '\033[33m !!\033[0m %s\n' "$*"; }
die()   { printf '\033[31mERR\033[0m %s\n' "$*" >&2; exit 1; }

need() { command -v "$1" >/dev/null 2>&1 || die "missing required tool: $1 ($2)"; }

load_env() {
  [ -f "$ENV_FILE" ] || die "no env file at $ENV_FILE - run scripts/01-configure.sh first"
  set -a; # shellcheck disable=SC1090
  . "$ENV_FILE"; set +a
}

set_env_var() { # set_env_var KEY VALUE  (idempotent upsert into $ENV_FILE)
  mkdir -p "$(dirname "$ENV_FILE")"; touch "$ENV_FILE"; chmod 600 "$ENV_FILE"
  if grep -q "^$1=" "$ENV_FILE"; then
    sed -i.bak "s|^$1=.*|$1=\"$2\"|" "$ENV_FILE" && rm -f "$ENV_FILE.bak"
  else
    echo "$1=\"$2\"" >> "$ENV_FILE"
  fi
}

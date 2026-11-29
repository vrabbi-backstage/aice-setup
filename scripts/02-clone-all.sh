#!/usr/bin/env bash
# Clone (or update) every demo repo as a sibling of aice-setup.
source "$(dirname "$0")/lib.sh"
cd "$ROOT_DIR"
for r in "${REPOS[@]}"; do
  if [ -d "$r/.git" ]; then
    git -C "$r" pull --ff-only --quiet && ok "updated $r"
  else
    gh repo clone "$GH_OWNER/$r" "$r" -- --quiet && ok "cloned $r"
  fi
done
# Enable the shared policy gate as a plain git pre-commit hook in the service repos
for r in "${SERVICE_REPOS[@]}"; do git -C "$r" config core.hooksPath .githooks; done
mkdir -p "$ROOT_DIR/workspace"
ok "all repos in $ROOT_DIR (workspace/ is where you start Claude Code to scaffold new services)"

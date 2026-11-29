#!/usr/bin/env bash
# Put the demo back to its starting state between rehearsals / sessions.
#   - resets the 4 service clones to origin/main and clears hook state
#   - deletes services scaffolded during the demo (repos aice-* not in the base set) - asks first
#   - unregisters their catalog entities
source "$(dirname "$0")/lib.sh"
load_env
for r in "${SERVICE_REPOS[@]}" aice-ai-resources; do
  d="$ROOT_DIR/$r"; [ -d "$d/.git" ] || continue
  git -C "$d" fetch --quiet origin && git -C "$d" reset --quiet --hard origin/main && git -C "$d" clean -qfd -e node_modules
  rm -f "$d/.aice/state.json" "$d/.aice/hooks.log"
  ok "reset $r"
done

base=" ${REPOS[*]} "
mapfile -t extra < <(gh repo list "$GH_OWNER" --limit 300 --json name -q '.[].name' | grep '^aice-' || true)
for r in "${extra[@]}"; do
  [[ "$base" == *" $r "* ]] && continue
  read -rp "Delete scaffolded repo $GH_OWNER/$r (and its catalog entities)? [y/N] " yn
  [ "$yn" = "y" ] || continue
  name="${r#aice-}"
  node "$SETUP_DIR/scripts/mcp-call.mjs" unregister-entity "{\"type\":{\"locationUrl\":\"https://github.com/$GH_OWNER/$r/blob/main/catalog-info.yaml\"}}" >/dev/null 2>&1 \
    || warn "could not unregister $name via MCP (remove it in the Backstage UI)"
  gh repo delete "$GH_OWNER/$r" --yes && ok "deleted $r"
  rm -rf "$ROOT_DIR/workspace/$r"
done
ok "demo reset"

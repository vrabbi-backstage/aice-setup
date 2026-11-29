#!/usr/bin/env bash
# Deploy the four services through their own GitHub Actions pipelines (in dependency order),
# then publish every API base URL into the cluster as the shopflow-endpoints ConfigMap.
source "$(dirname "$0")/lib.sh"
load_env
for r in "${SERVICE_REPOS[@]}"; do   # notifications -> payments -> inventory -> orders
  info "deploying $r via GitHub Actions"
  gh workflow run ci.yml -R "$GH_OWNER/$r" --ref main
  sleep 5
  run_id=$(gh run list -R "$GH_OWNER/$r" --workflow ci.yml --limit 1 --json databaseId -q '.[0].databaseId')
  gh run watch "$run_id" -R "$GH_OWNER/$r" --exit-status --interval 10 >/dev/null && ok "$r deployed" || die "$r pipeline failed: gh run view $run_id -R $GH_OWNER/$r --log-failed"
done
"$(dirname "$0")/sync-endpoints.sh"

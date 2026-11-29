#!/usr/bin/env bash
# Return the demo to its baseline (see demo-baseline.sh), so you can run it again from scratch:
#   1. services scaffolded on stage: tear down their AWS resources, unregister them, delete the repo
#   2. demo repos: force main back to the demo-baseline tag on GitHub, delete any other branches
#      (pushing main re-triggers CI, which redeploys the baseline code)
#   3. local clones: hard reset to the baseline, clear hook state; empty ./workspace
#   4. ask Backstage to refresh the entities so the catalog shows the baseline right away
#
#   demo-reset.sh            asks before deleting anything
#   demo-reset.sh --yes      no questions (e.g. between back-to-back runs)
#   demo-reset.sh --local    only reset local clones (no GitHub/AWS changes)
source "$(dirname "$0")/lib.sh"
load_env
YES=false; LOCAL_ONLY=false
for a in "$@"; do case "$a" in --yes|-y) YES=true;; --local) LOCAL_ONLY=true;; esac; done
confirm() { $YES && return 0; read -rp "$1 [y/N] " yn; [ "$yn" = "y" ]; }
mcp() { node "$SETUP_DIR/scripts/mcp-call.mjs" "$@" >/dev/null 2>&1; }

# ---------------------------------------------------------------- 1. scaffolded services
if ! $LOCAL_ONLY; then
  base=" ${REPOS[*]} "
  mapfile -t extra < <(gh repo list "$GH_OWNER" --limit 300 --json name -q '.[].name' | grep '^aice-' || true)
  for r in "${extra[@]}"; do
    [[ "$base" == *" $r "* ]] && continue
    confirm "Remove scaffolded service $GH_OWNER/$r (AWS resources, catalog entities, repo)?" || continue
    name="${r#aice-}"
    tmp="$(mktemp -d)"
    if gh repo clone "$GH_OWNER/$r" "$tmp/$r" -- --quiet --depth 1 2>/dev/null && [ -d "$tmp/$r/infra/terraform" ] && [ -n "${TF_STATE_BUCKET:-}" ]; then
      info "destroying AWS resources of $name"
      if [ -d "$tmp/$r/deploy/k8s" ]; then
        kubectl -n shopflow delete deploy,svc,sa -l "backstage.io/kubernetes-id=$name" --ignore-not-found >/dev/null 2>&1 || true
      fi
      # Lambda services zip dist/index.mjs at plan time; a placeholder is enough to destroy
      mkdir -p "$tmp/$r/dist" && [ -f "$tmp/$r/dist/index.mjs" ] || echo 'export const handler = async () => ({});' > "$tmp/$r/dist/index.mjs"
      tfvars=(-var "region=$AWS_REGION")
      grep -q 'variable "cluster_name"' "$tmp/$r/infra/terraform/main.tf" && tfvars+=(-var "cluster_name=${EKS_CLUSTER_NAME:-shopflow}")
      if (cd "$tmp/$r/infra/terraform" &&
          terraform init -input=false -reconfigure \
            -backend-config="bucket=$TF_STATE_BUCKET" -backend-config="key=services/$name.tfstate" -backend-config="region=$AWS_REGION" >/dev/null &&
          terraform destroy -auto-approve -input=false "${tfvars[@]}" >/dev/null); then
        ok "AWS resources of $name destroyed"
      else
        warn "terraform destroy for $name failed - check the AWS console"
      fi
      aws s3 rm "s3://$TF_STATE_BUCKET/services/$name.tfstate" --region "$AWS_REGION" >/dev/null 2>&1 || true
    fi
    rm -rf "$tmp"
    mcp unregister-entity "{\"type\":{\"locationUrl\":\"https://github.com/$GH_OWNER/$r/blob/main/catalog-info.yaml\"}}" \
      && ok "unregistered $name from the catalog" || warn "could not unregister $name (remove it in the Backstage UI)"
    gh repo delete "$GH_OWNER/$r" --yes && ok "deleted repo $r"
  done
fi

# ---------------------------------------------------------------- 2 + 3. demo repos
for r in "${DEMO_REPOS[@]}"; do
  d="$ROOT_DIR/$r"; [ -d "$d/.git" ] || { warn "$r not cloned, skipping"; continue; }
  git -C "$d" fetch --quiet --force --tags origin
  git -C "$d" rev-parse -q --verify "refs/tags/$BASELINE_TAG" >/dev/null \
    || die "$r has no $BASELINE_TAG tag - run scripts/demo-baseline.sh once first"
  target="$(git -C "$d" rev-parse "$BASELINE_TAG^{commit}")"

  if ! $LOCAL_ONLY; then
    if [ "$(git -C "$d" rev-parse origin/main)" != "$target" ]; then
      confirm "Force $GH_OWNER/$r main back to $BASELINE_TAG ($(git -C "$d" rev-parse --short "$target"))?" \
        && git -C "$d" push --quiet --force origin "$target:refs/heads/main" && ok "$r: main reset on GitHub (CI redeploys the baseline)"
    fi
    for b in $(git -C "$d" ls-remote --heads origin | awk '{print $2}' | sed 's#refs/heads/##' | grep -v '^main$' || true); do
      git -C "$d" push --quiet origin --delete "$b" && ok "$r: deleted branch $b"
    done
    for pr in $(gh pr list -R "$GH_OWNER/$r" --state open --json number -q '.[].number' 2>/dev/null); do
      gh pr close "$pr" -R "$GH_OWNER/$r" --delete-branch >/dev/null 2>&1 && ok "$r: closed PR #$pr"
    done
  fi

  git -C "$d" checkout --quiet -B main "$target"
  git -C "$d" branch --quiet --set-upstream-to=origin/main main 2>/dev/null || true
  git -C "$d" reset --quiet --hard "$target"
  git -C "$d" clean -qfdx -e node_modules -e .terraform -e dist
  rm -f "$d/.aice/state.json" "$d/.aice/hooks.log"
  for b in $(git -C "$d" for-each-ref --format='%(refname:short)' refs/heads | grep -v '^main$' || true); do git -C "$d" branch -qD "$b"; done
  ok "$r: local clone at $BASELINE_TAG"
done

# workspace/ is where new services get scaffolded and cloned on stage
find "$ROOT_DIR/workspace" -mindepth 1 -maxdepth 1 -exec rm -rf {} + 2>/dev/null || true
ok "workspace emptied"

# ---------------------------------------------------------------- 4. catalog
if ! $LOCAL_ONLY; then
  for e in orders-service inventory-service payments-service notifications-service; do
    mcp refresh-catalog-entity "{\"kind\":\"Component\",\"name\":\"$e\"}" || true
  done
  mcp refresh-catalog-entity '{"kind":"Location","name":"shopflow-ai-resources"}' || true
  ok "asked Backstage to refresh (entities update within a minute)"
fi
ok "demo reset to $BASELINE_TAG - run scripts/preflight.sh"

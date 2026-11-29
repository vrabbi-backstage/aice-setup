#!/usr/bin/env bash
# Give a newly scaffolded repo the GitHub Actions variables it needs to deploy:  set-repo-vars.sh aice-shipping-service
source "$(dirname "$0")/lib.sh"
load_env
r="${1:?repo name}"
for v in AWS_REGION AWS_DEPLOY_ROLE_ARN TF_STATE_BUCKET EKS_CLUSTER_NAME; do
  gh variable set "$v" -R "$GH_OWNER/$r" -b "${!v}"
done
ok "variables set on $GH_OWNER/$r - re-run its pipeline: gh workflow run ci.yml -R $GH_OWNER/$r"

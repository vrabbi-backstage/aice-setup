#!/usr/bin/env bash
# Tear down everything the demo created in AWS.
source "$(dirname "$0")/lib.sh"
load_env
export AWS_REGION
read -rp "Destroy all ShopFlow demo resources in $AWS_REGION? [y/N] " yn; [ "$yn" = "y" ] || exit 0
for r in aice-orders-service aice-inventory-service aice-payments-service aice-notifications-service; do
  d="$ROOT_DIR/$r/infra/terraform"; [ -d "$d" ] || continue
  info "destroy $r"
  [ -f "$ROOT_DIR/$r/dist/index.mjs" ] || (cd "$ROOT_DIR/$r" && npm run build --if-present >/dev/null 2>&1 || true)
  terraform -chdir="$d" init -input=false -reconfigure \
    -backend-config="bucket=$TF_STATE_BUCKET" -backend-config="key=services/${r#aice-}.tfstate" -backend-config="region=$AWS_REGION" >/dev/null
  terraform -chdir="$d" destroy -auto-approve -input=false -var "region=$AWS_REGION" || warn "destroy $r failed"
done
kubectl delete namespace shopflow --ignore-not-found
terraform -chdir="$SETUP_DIR/terraform/platform" destroy -auto-approve -input=false -var "region=$AWS_REGION" -var "github_owner=$GH_OWNER"
rm -f "$ROOT_DIR/aice-backstage/app-config.aws.yaml"
ok "AWS resources destroyed"

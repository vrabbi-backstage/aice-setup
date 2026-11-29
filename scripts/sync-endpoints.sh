#!/usr/bin/env bash
# SSM /shopflow/apis/<NAME>_API_URL  ->  ConfigMap shopflow-endpoints (envFrom in every EKS deployment)
source "$(dirname "$0")/lib.sh"
load_env
args=()
while IFS=$'\t' read -r name value; do
  args+=(--from-literal="${name##*/}=$value")
done < <(aws ssm get-parameters-by-path --path /shopflow/apis --region "$AWS_REGION" --query 'Parameters[].[Name,Value]' --output text)
kubectl -n shopflow create configmap shopflow-endpoints "${args[@]}" --dry-run=client -o yaml | kubectl apply -f -
kubectl -n shopflow rollout restart deploy >/dev/null 2>&1 || true
ok "shopflow-endpoints: ${#args[@]} API URLs"

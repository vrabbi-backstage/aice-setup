#!/usr/bin/env bash
# Check the tools the demo needs.
source "$(dirname "$0")/lib.sh"

need git    "https://git-scm.com"
need node   "Node.js 24 LTS - Backstage 1.57 requires >= 24.15"
need gh     "GitHub CLI - https://cli.github.com (gh auth login, scopes: repo, workflow, delete_repo)"
need claude "Claude Code - https://docs.claude.com/en/docs/claude-code"
node -e 'const [M,m]=process.versions.node.split(".").map(Number); if (M<24 || (M===24 && m<15)) { console.error("Node "+process.versions.node+" is too old (need >= 24.15)"); process.exit(1) }' \
  || die "upgrade Node.js"
command -v corepack >/dev/null && ok "corepack present (Backstage uses the yarn release checked into .yarn/releases)"
gh auth status >/dev/null 2>&1 || die "gh is not logged in (gh auth login)"
ok "git, node $(node -v), gh, claude"

if [ "${1:-}" = "--aws" ]; then
  need aws       "AWS CLI v2"
  need terraform "Terraform >= 1.6"
  need kubectl   "kubectl"
  aws sts get-caller-identity >/dev/null || die "AWS credentials not configured (aws configure sso / AWS_PROFILE)"
  ok "aws ($(aws sts get-caller-identity --query Arn --output text)), terraform, kubectl"
fi

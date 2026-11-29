#!/usr/bin/env python3
"""Assemble shared files + the harness into each demo service repo."""
import json, os, shutil, sys
from pathlib import Path

GEN = Path(__file__).resolve().parent
ROOT = GEN.parent.parent  # the main demo folder (aice-setup is inside it)
HARNESS = ROOT / "aice-ai-resources" / "harness"

SERVICES = {
    "aice-orders-service": dict(NAME="orders-service", TITLE="Orders Service", TEAM="team-orders", RUNTIME="eks", API_ENV="ORDERS_API_URL",
        DESCRIPTION="Takes customer orders - reserves stock with inventory and charges with payments."),
    "aice-inventory-service": dict(NAME="inventory-service", TITLE="Inventory Service", TEAM="team-inventory", RUNTIME="eks", API_ENV="INVENTORY_API_URL",
        DESCRIPTION="Source of truth for stock levels and order reservations."),
    "aice-payments-service": dict(NAME="payments-service", TITLE="Payments Service", TEAM="team-payments", RUNTIME="lambda", API_ENV="PAYMENTS_API_URL",
        DESCRIPTION="Charges and refunds customer payments; emails receipts through notifications.",
        ENVIRONMENT='{ NOTIFICATIONS_API_URL = data.aws_ssm_parameter.notifications_url.value }', DDB="null"),
    "aice-notifications-service": dict(NAME="notifications-service", TITLE="Notifications Service", TEAM="team-comms", RUNTIME="lambda", API_ENV="NOTIFICATIONS_API_URL",
        DESCRIPTION="Sends transactional email and SMS to customers (order confirmations, receipts, shipping updates).",
        ENVIRONMENT="{}", DDB="null"),
}

def subst(text: str, vals: dict, repo: str) -> str:
    for k, v in {**vals, "REPO": repo}.items():
        text = text.replace(f"__{k}__", v)
    return text

def copy_tree(src: Path, dst: Path, vals, repo):
    for p in src.rglob("*"):
        if p.is_dir():
            continue
        rel = p.relative_to(src)
        target = dst / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(subst(p.read_text(), vals, repo))

def install_harness(dst: Path):
    hooks_dst = dst / ".claude" / "hooks"
    if hooks_dst.exists():
        shutil.rmtree(hooks_dst)
    shutil.copytree(HARNESS / "hooks", hooks_dst, ignore=shutil.ignore_patterns("catalog-info.yaml"))
    shutil.copy(HARNESS / "settings.json", dst / ".claude" / "settings.json")
    shutil.copy(HARNESS / "mcp.json", dst / ".mcp.json")
    (dst / ".githooks").mkdir(exist_ok=True)
    shutil.copy(HARNESS / "githooks" / "pre-commit", dst / ".githooks" / "pre-commit")
    os.chmod(dst / ".githooks" / "pre-commit", 0o755)

def main():
    for repo, vals in SERVICES.items():
        dst = ROOT / repo
        runtime_dir = GEN / vals["RUNTIME"]
        copy_tree(runtime_dir, dst, vals, repo)
        copy_tree(GEN / "common", dst, vals, repo)
        commands = (
            "- `npm run dev` - run locally on :8080 (set INVENTORY_API_URL / PAYMENTS_API_URL as needed)\n- Deploy: push to `main` (GitHub Actions -> ECR -> EKS)"
            if vals["RUNTIME"] == "eks"
            else "- `npm run local` - run the Lambda as a local HTTP server on :3001\n- `npm run build` - bundle with esbuild\n- Deploy: push to `main` (GitHub Actions -> Terraform -> Lambda + API Gateway)"
        )
        claude_md = dst / "CLAUDE.md"
        claude_md.write_text(claude_md.read_text().replace("__COMMANDS__", commands))
        install_harness(dst)
        print(f"assembled {repo}")

if __name__ == "__main__":
    main()

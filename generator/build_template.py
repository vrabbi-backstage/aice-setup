#!/usr/bin/env python3
"""Build the node-microservice golden-path skeleton from the same sources the demo services use."""
import os, shutil
from pathlib import Path

GEN = Path(__file__).resolve().parent
ROOT = GEN.parent.parent  # the main demo folder (aice-setup is inside it)
HARNESS = ROOT / "aice-ai-resources" / "harness"
OUT = ROOT / "aice-templates" / "templates" / "node-microservice" / "skeleton"

MAP = {
    "__NAME__": "${{ values.name }}",
    "__TITLE__": "${{ values.title }}",
    "__TEAM__": "${{ values.team }}",
    "__REPO__": "${{ values.repo }}",
    "__API_ENV__": "${{ values.apiEnv }}",
    "__APINAME__": "${{ values.apiName }}",
    "__DESCRIPTION__": "${{ values.description }}",
    "__SYSTEM__": "${{ values.system }}",
    "__RUNTIME__": "${{ values.runtime }}",
    "__RUNTIME_ANNOTATION__": "${{ 'eks' if values.runtime == 'eks' else 'aws-lambda' }}",
    "__RUNTIME_TAG__": "${{ 'eks' if values.runtime == 'eks' else 'aws-lambda' }}",
    "__ENVIRONMENT__": "{}",
    "__DDB__": "null",
    "__K8S_ANNOTATION__": "{% if values.runtime == 'eks' %}    backstage.io/kubernetes-id: ${{ values.name }}\n{% endif %}",
    "__CONSUMES__": "{% if values.consumesApis and values.consumesApis.length %}  consumesApis: [${{ values.consumesApis | join(', ') }}]\n{% endif %}",
    "__COMMANDS__": "{% if values.runtime == 'eks' %}- `npm run dev` - run locally on :8080\n- Deploy: push to `main` (GitHub Actions -> ECR -> EKS){% else %}- `npm run local` - run the Lambda as a local HTTP server on :3001\n- `npm run build` - bundle with esbuild\n- Deploy: push to `main` (GitHub Actions -> Terraform -> Lambda + API Gateway){% endif %}",
}

def convert(text: str) -> str:
    text = text.replace("${{", "${{ '${{' }}")  # GitHub Actions expressions stay literal
    for k, v in MAP.items():
        text = text.replace(k, v)
    return text

def emit_tree(src: Path, dst: Path, skip=()):
    for p in sorted(src.rglob("*")):
        if p.is_dir() or any(part in skip for part in p.relative_to(src).parts):
            continue
        target = dst / p.relative_to(src)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(convert(p.read_text()))

def main():
    if OUT.exists():
        shutil.rmtree(OUT)
    base = OUT / "base"
    emit_tree(GEN / "common", base)
    emit_tree(GEN / "tpl" / "base", base)
    # harness wiring (hooks themselves are installed by aice:ai-resources:install from the catalog)
    (base / ".claude").mkdir(parents=True, exist_ok=True)
    shutil.copy(HARNESS / "settings.json", base / ".claude" / "settings.json")
    shutil.copy(HARNESS / "mcp.json", base / ".mcp.json")
    (base / ".githooks").mkdir(exist_ok=True)
    shutil.copy(HARNESS / "githooks" / "pre-commit", base / ".githooks" / "pre-commit")
    for runtime in ("eks", "lambda"):
        emit_tree(GEN / runtime, OUT / runtime)
        emit_tree(GEN / "tpl" / runtime, OUT / runtime)
    print(f"skeleton written to {OUT}")

if __name__ == "__main__":
    main()

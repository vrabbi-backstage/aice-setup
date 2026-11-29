# AI Context Engine demo: setup

Setup, IaC and runbooks for the talk **"Your Platform Is Already an AI Context Engine"**.

In the demo, Backstage acts as the context engine for Claude Code. A single MCP server gives the agent
the catalog, API contracts, ownership, golden paths, AI skills and rules, AWS infrastructure and
runtime signals. Hooks put that context in front of the agent at the right moments.

## The repos (all under github.com/vrabbi-backstage)

| Repo | What it is |
| --- | --- |
| `aice-setup` | **This repo.** Scripts, Terraform for the AWS landing zone, demo runbooks, the deck |
| `aice-backstage` | Backstage 1.57 app: GitHub auth, MCP actions backend, `AiResource` kind, AWS ingestion, Kubernetes, and the custom `ai-context` plugin (the app-centric MCP tools) |
| `aice-ai-resources` | Skills, rules and the Claude Code hook harness, each registered in the catalog as an `AiResource` entity |
| `aice-templates` | The `node-microservice` golden path (EKS or Lambda), which bakes in matching AI resources |
| `aice-orders-service` | Orders (EKS), consumes inventory-api and payments-api |
| `aice-inventory-service` | Inventory (EKS), whose `inventory-api` has 3 consumers (the blast-radius demo) |
| `aice-payments-service` | Payments (Lambda + API Gateway), consumes notifications-api |
| `aice-notifications-service` | Notifications (Lambda + API Gateway), the "reuse before build" target |

After `02-clone-all.sh` your main folder looks like this:

```
ai-context-engine/
├── aice-setup/          <- you are here
├── aice-backstage/
├── aice-ai-resources/
├── aice-templates/
├── aice-orders-service/ … aice-notifications-service/
└── workspace/           <- start `claude` here to scaffold new services on stage
```

## Quick start (local only, about 15 min)

Prereqs: Node 24.15+, git, `gh` (logged in with `repo`, `workflow`, `delete_repo` scopes), Claude Code,
and bash (Git Bash or WSL on Windows).

```bash
git clone https://github.com/vrabbi-backstage/aice-setup ai-context-engine/aice-setup
cd ai-context-engine/aice-setup
scripts/00-prereqs.sh
scripts/01-configure.sh        # tokens -> ~/.config/aice/env  (needs a GitHub OAuth app, see docs/github-oauth-app.md)
scripts/02-clone-all.sh        # clones every repo next to this one
scripts/03-install-backstage.sh
scripts/start-backstage.sh     # http://localhost:3000  (leave running)
# new terminal:
scripts/04-claude-user-scope.sh  # MCP server + baseline skills at Claude Code user scope
scripts/preflight.sh             # proves every tool and hook works
```

No network on stage? Run `scripts/start-backstage.sh offline`, which reads the sibling folders from disk.

## AWS (for the AWS session, about 25 min, mostly EKS)

```bash
scripts/00-prereqs.sh --aws       # aws, terraform, kubectl, valid credentials
scripts/10-bootstrap-aws.sh       # state bucket, GitHub OIDC role, Backstage read-only role, VPC + EKS
scripts/11-deploy-services.sh     # deploys the 4 services through their own GitHub Actions
scripts/start-backstage.sh        # now also ingests Lambda/EKS/ECR/DynamoDB and shows EKS workloads
```

* `terraform/platform` holds the landing zone. Its state stays local on your machine.
* `terraform/modules/lambda-http-service` is the platform module that Lambda services use.
* Every AWS resource is tagged `owner` / `system` / `dependencyOf`. Backstage's AWS ingestion
  (`@roadiehq/catalog-backend-module-aws`) turns those tags into ownership and graph edges. The IaC that
  deploys a service also wires its infrastructure into the catalog.
* Cost: an EKS control plane, 2 t3.medium nodes and 1 NAT gateway come to about $6-7/day. Run `scripts/99-destroy-aws.sh` afterwards.
* For services scaffolded on stage, run `scripts/set-repo-vars.sh aice-<name>` to let their pipeline deploy.

## Running the talk

* `demo/runbook-30min.md` covers the AWS event (4 short demos, AWS ingestion highlighted).
* `demo/runbook-60min.md` covers the deep dive (adds the harness evolving, runtime signals, the policy gate and the plugin code).
* `demo/prompts.md` holds every prompt, ready to paste.
* `presentation/` has the deck. Slides marked **[60 only]** in their speaker notes are skipped in the 30-minute version.
* **Reset between runs.** Once everything is the way you want it on stage, run `scripts/demo-baseline.sh`. It
  tags `main` of every demo repo as `demo-baseline`. After each run, `scripts/demo-reset.sh` returns to exactly that
  state. It tears down the AWS resources of services scaffolded on stage, unregisters them from the catalog and deletes their
  repos. It then force-resets `main` of the services, `aice-ai-resources` and `aice-templates` to the tag (CI redeploys the
  baseline code), deletes extra branches and open PRs, resets your local clones, and empties `workspace/`. Use `--yes` to skip
  the prompts and `--local` to touch only your machine. `main` must allow force-pushes (no branch protection or ruleset
  blocking it) for the reset to work.

## How the pieces fit

```
Claude Code ──(MCP, one server)──► Backstage /api/mcp-actions/v1
   │                                  ├─ catalog tools     (entities, validation)
   │ hooks (.claude/hooks)            ├─ scaffolder tools  (execute-template)
   │  SessionStart  → context + sync  └─ ai-context tools  (service context, reuse, blast radius,
   │  UserPrompt    → reuse check                         API contracts, AI resources, runtime signals)
   │  PostToolUse   → blast radius, catalog-info sync         │
   │  PreToolUse    → policy gate on git commit                ▼
   ▼                                              Catalog ◄── GitHub discovery (repos)
 .claude/skills, .claude/rules ◄── AiResource      ◄── AWS ingestion (Lambda, EKS, ECR …)
 (installed + kept current from the catalog)       ◄── Kubernetes / CloudWatch (runtime)
```

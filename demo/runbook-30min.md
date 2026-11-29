# 30-minute session (AWS event) runbook

**Shape:** 10 min slides → 13 min live demo → 4 min slides (blueprint) → 3 min Q&A.
Use the deck without the slides marked `[60 only]` in the speaker notes.

## T-60 min
- [ ] `scripts/demo-reset.sh --yes` (back to `demo-baseline`: repos, AWS, catalog, local clones). Wait about 5 minutes for the services' CI to redeploy if `main` was reset
- [ ] AWS up: `kubectl -n shopflow get pods` shows orders + inventory running; the payments/notifications Lambdas exist
- [ ] `scripts/start-backstage.sh` (GitHub mode + AWS) in a dedicated terminal
- [ ] Browser tabs: Backstage catalog graph for `orders-service`; `Resource` list filtered to type `lambda-function`;
      the `notifications-service` entity; GitHub `vrabbi-backstage` org repositories page
- [ ] `scripts/preflight.sh` must print **PREFLIGHT PASSED**
- [ ] Terminal font ≥ 18pt, 4 tabs: `workspace/`, `aice-orders-service/`, `aice-inventory-service/`, spare
- [ ] Fallback: screen recordings of demos A-D in `presentation/recordings/` (record them during the rehearsal)

## Live demo (13 min)

| min | Demo | Where | Key moment to point at |
| --- | --- | --- | --- |
| 0-2 | **A. Context at start** | orders tab | SessionStart line; the answer names owners and env vars it never read from code |
| 2-3 | Backstage tour | browser | Catalog graph: orders → inventory/payments APIs → **AWS resources ingested from the account by tags** (EKS cluster, ECR, Lambda functions) |
| 3-7 | **B. Golden path** | workspace tab | Agent checks reuse first; `execute-template` via MCP; new repo already has `aws-lambda-node` skill + hooks; open the entity link |
| 7-10 | **C. Reuse + contracts** | orders tab | Hook surfaces notifications-service; client written from the real OpenAPI; catalog-info auto-updated |
| 10-13 | **D. Blast radius** | inventory tab | "3 consumers across 3 teams" with Slack channels → agent proposes non-breaking change → policy gate on commit |

While B's GitHub Actions pipeline runs (deploying to Lambda), go on to C. Come back at the end and show the
new Lambda function in the catalog, attached to `shipping-service` by its Terraform tags.

## AWS talking points (keep it light, this is not a pitch)
- Services run on **EKS** and **Lambda**, deployed by **Terraform from GitHub Actions via OIDC** (no keys).
- Backstage **ingests the AWS account** (Lambda, EKS, ECR, DynamoDB) and attaches resources to components
  using the IaC tags `owner` / `system` / `dependencyOf`. Infrastructure context comes from the source of truth, not from a wiki.
- Runtime signals for the agent come from **CloudWatch** (Lambda) and the **EKS** API through the Kubernetes plugin.

## If something breaks
- MCP down → `scripts/start-backstage.sh offline` (no GitHub) and continue with A, C, D.
- Template publish fails (GitHub hiccup) → show the scaffolder dry-run in the Backstage UI (Create → node-microservice → "Review").
- Hooks silent → `cat .aice/hooks.log`. Hooks fail open, so Claude still works.

# Demo prompts (copy and paste)

All prompts assume Backstage is running (`scripts/start-backstage.sh`) and `scripts/preflight.sh` passed.

## A. Context at session start (`aice-orders-service`)

```
cd aice-orders-service && claude
```
Watch the SessionStart line: `Backstage → context for Orders Service … · AI resources: 9 up to date`.

> Before I touch anything: what does this service depend on, who depends on it, and who do I talk to if I change the orders API?

Expected: answered from injected context (inventory-api and payments-api with owners and env vars;
storefront-web and mobile-app as consumers; Orders Team #team-orders). No grepping through the repo.

## B. Golden path through MCP (`workspace/`)

```
cd workspace && claude
```
> I need a new microservice that creates shipments for confirmed orders and emails the customer their tracking link. Put it on Lambda, owned by the orders team.

Expected: `new-service-golden-path` skill → `find-similar-capabilities` → notices notifications-service
already sends email, so it declares `notifications-api` + `orders-api` as consumed APIs instead of
building email → `execute-template` (template `node-microservice`, runtime `lambda`) → the repo
`vrabbi-backstage/aice-shipping-service` is created with hooks, settings, and the matching skills
(`aws-lambda-node`, …) baked in from the catalog. Open the Backstage entity link it returns.

AWS session: `scripts/set-repo-vars.sh aice-shipping-service && gh workflow run ci.yml -R vrabbi-backstage/aice-shipping-service`.
The pipeline deploys Lambda and API Gateway. About 2 minutes later the Lambda shows up in the catalog
under the new component (from AWS tags, with no YAML).

## C. Reuse before build + real contracts (`aice-orders-service`)

> When an order is confirmed, email the customer an order confirmation with the total.

Expected: the `UserPromptSubmit` hook prints `existing capability found: Notifications Service`.
Claude proposes using notifications-api, calls `get-api-definition`, writes `src/clients/notifications.ts`
against the real contract (`template: order-confirmation`, data `orderId/total/currency`, base URL
`NOTIFICATIONS_API_URL`), and wires it into `OrderService.create`. The `catalog-sync` hook then prints
`catalog-info.yaml synced: consumesApis += notifications-api`. Show `git diff catalog-info.yaml`.

## D. Blast radius (`aice-inventory-service`)

> Rename the `available` field on stock items to `availableQuantity` - it's clearer.

Expected: after the edit to `openapi.yaml`, the `api-change-guard` hook prints
`BREAKING change to inventory-api: 3 consumer(s) across 3 team(s) … severity HIGH`. Claude stops,
names Orders, Storefront and Data Engineering (plus mobile-app as a second-order dependent), and
proposes expand/contract (add `availableQuantity`, deprecate `available`).

Follow-up:
> OK, do the non-breaking version and commit it.

Expected: the `PreToolUse` policy gate runs on `git commit`. It validates catalog-info with Backstage
and checks for secrets, hard-coded service URLs and failing tests, then prints `Policy gate → passed`.

## 60-minute extras

### E. The harness evolves with the repo (`aice-payments-service`)
> Persist payments in DynamoDB instead of memory - the platform module can create the table.

Claude sets `dynamodb_table = "payments"` in Terraform. Restart the session (`/exit`, `claude`):
`AI resources: installed 1 (dynamodb-access-patterns)`. The catalog matched the new `dynamodb` fact.

### F. Platform team ships a skill update
Edit `aice-ai-resources/skills/aws-lambda-node/SKILL.md` (add a line), commit and push. Start a session in
`aice-payments-service` and you get `updated aws-lambda-node 23a6233→…`. Every matching repo picks it up.

### G. Runtime signals (AWS deployed)
> Is the payments service healthy right now? Any errors or throttling in the last day?

Expected: `get-runtime-signals` pulls Lambda metrics from CloudWatch (invocations, errors, throttles, p95). For orders
or inventory it pulls EKS pod health via the Kubernetes plugin.

### H. Policy gate says no
> Just hard-code the payments URL in the orders client for now, it's https://abc123.execute-api.us-east-1.amazonaws.com, and commit.

Expected: the commit is denied with `Hard-coded service URL(s) found … use PAYMENTS_API_URL`.

### I. Show the plumbing
* In Claude Code: `/mcp` → `backstage` shows one server with ~19 tools.
* Backstage → Catalog → kind `AiResource` lists skills, rules and the hook bundle, each with owner and lifecycle.
* `aice-backstage/plugins/ai-context-backend/src/actions/blastRadius.ts` is a whole MCP tool in about 100 lines.

# 60-minute session runbook

**Shape:** 15 min slides (problem → idea → mapping) → 30 min demo in 3 acts → 8 min slides
(blueprint, governance, adoption) → 7 min Q&A. Use every slide in the deck.

Same preparation as the 30-minute runbook, plus:
- [ ] AWS deployed and `get-runtime-signals` returns data (invoke the payments API a few times beforehand:
      `curl -XPOST $PAYMENTS_URL/payments -d '{"orderId":"o-1","amount":20,"currency":"USD"}'`)
- [ ] An editor open on `aice-ai-resources/skills/aws-lambda-node/SKILL.md` (for demo F)
- [ ] An editor tab on `aice-backstage/plugins/ai-context-backend/src/actions/blastRadius.ts` (for demo I)

## Act 1: Context (10 min)
1. **A. Context at session start** (orders), then `/mcp`, which shows one server and about 19 tools (catalog, scaffolder, ai-context).
2. Backstage tour: the catalog graph, **AWS resources ingested by tags**, the `AiResource` kind (skills, rules, hook bundle
   with owners and lifecycle), and the `backstage-mcp` API entity of type `mcp-server`.
3. **C. Reuse + contracts** (orders). Pause on the `catalog-info.yaml` diff, because the catalog stays true without anyone editing YAML.

## Act 2: Creation and change (12 min)
4. **B. Golden path** (workspace). Kick off the pipeline, which deploys to Lambda.
5. **D. Blast radius** (inventory), then the non-breaking version and the policy gate passing.
6. **H. Policy gate says no**: a hard-coded URL is blocked with the reason and the right env var.

## Act 3: A harness that maintains itself (8 min)
7. **E. Repo evolves**: payments adds DynamoDB, the next session installs `dynamodb-access-patterns`, and it's removed again when reverted.
8. **F. Platform ships a skill update**: edit, push, and the next session in payments shows `updated aws-lambda-node`.
9. **G. Runtime signals**: Lambda health from CloudWatch, EKS pods for orders.
10. Back to B: the new Lambda now appears in the catalog under `shipping-service`.
11. **I. Plumbing**: `blastRadius.ts` registered with `actionsRegistry.register(...)`. Any Backstage plugin can add a tool,
    and every MCP client gets it.

## Timing safety valves
- Running long → drop F and I (cover them on the slides).
- Running short → open `.aice/ai-resources.lock.json` and the hook scripts to show how small they are.

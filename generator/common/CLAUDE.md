# __TITLE__

__DESCRIPTION__

This repository is part of **ShopFlow** and is registered in Backstage as `component:default/__NAME__`
(owner: `__TEAM__`). Backstage is the source of truth for architecture - use the `backstage` MCP server
instead of guessing:

- Context for this repo is injected at session start (owners, APIs, consumers, infra).
- Skills and rules in `.claude/skills` and `.claude/rules` are installed from the catalog and kept up to
  date automatically (`.aice/ai-resources.lock.json`). Do not edit them here; change them in
  `vrabbi-backstage/aice-ai-resources`.
- `catalog-info.yaml` is kept in sync with the code by a hook. Commit its changes.
- Commits pass through the platform policy gate (catalog validity, secrets, contracts, tests).

## Commands

- `npm test` - unit tests
- `npm run typecheck`
__COMMANDS__

# __TITLE__

__DESCRIPTION__

Created from the ShopFlow `node-microservice` golden path (runtime: __RUNTIME__).

- Backstage: http://localhost:3000/catalog/default/component/__NAME__
- Owner: __TEAM__

Open the repo in Claude Code: the SessionStart hook loads platform context from Backstage and keeps the
skills/rules in `.claude/` in sync with the catalog. Commits run through the platform policy gate
(`git config core.hooksPath .githooks` to enable it for plain git too).

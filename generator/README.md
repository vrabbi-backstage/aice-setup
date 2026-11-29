# generator

Shared sources for the demo services and the golden-path skeleton, so they never drift.

- `common/`, `eks/`, `lambda/`: files shared by every service of that runtime (`__PLACEHOLDERS__`)
- `tpl/`: generic source for freshly scaffolded services
- `assemble.py`: refreshes shared files and the harness (`aice-ai-resources/harness`) in the 4 service repos
- `build_template.py`: regenerates `aice-templates/templates/node-microservice/skeleton` (placeholders → nunjucks)

Run from anywhere: `python3 aice-setup/generator/assemble.py && python3 aice-setup/generator/build_template.py`

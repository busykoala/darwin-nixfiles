---
paths:
  - "**/*.py"
  - "**/pyproject.toml"
---

# Python

- uv runs everything: `uv run`, `uv add`, `uv sync`. Never call pip or a bare `python`.
- ruff lints and formats; pytest tests. Type-check with the checker the repo configures (basedpyright unless it pins another). If it configures none, do not add one unasked.
- Follow the repo's pinned versions and line length. Do not reformat files you did not change.

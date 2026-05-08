# Architecture Decision Records

This log captures key decisions made during the development of pdf2md-macos.

| ADR | Decision |
|-----|----------|
| [0001](0001-use-uv-not-brew-for-python-tools.md) | Use uv tool install instead of Homebrew for Marker and Docling |
| [0002](0002-docling-slim-not-docling.md) | Use docling-slim instead of docling package |
| [0003](0003-yaml-frontmatter-via-llm.md) | Auto-generate YAML frontmatter using an LLM |
| [0004](0004-ollama-first-claude-fallback.md) | Prefer Ollama over Claude API for frontmatter generation |
| [0005](0005-project-name-pdf2md-macos.md) | Name the project pdf2md-macos |
| [0006](0006-bundle-automator-workflow.md) | Bundle the Automator workflow in the repo and auto-install it |
| [0007](0007-find-over-globstar.md) | Use find instead of globstar for nested markdown discovery |
| [0008](0008-mktemp-for-frontmatter.md) | Use mktemp for frontmatter temp files |

# Architecture Decision Records

This log captures key decisions made during the development of pdf2md-macos.

| ADR | Decision | Status |
|-----|----------|--------|
| [0001](0001-use-uv-not-brew-for-python-tools.md) | Use uv tool install instead of Homebrew for Marker and Docling | Accepted (refined by 0011) |
| [0002](0002-docling-slim-not-docling.md) | Use docling-slim instead of docling package | Accepted |
| [0003](0003-yaml-frontmatter-via-llm.md) | Auto-generate YAML frontmatter using an LLM | Accepted (refined by 0014) |
| [0004](0004-ollama-first-claude-fallback.md) | Prefer Ollama over Claude API for frontmatter generation | Superseded by 0010 |
| [0005](0005-project-name-pdf2md-macos.md) | Name the project pdf2md-macos | Accepted |
| [0006](0006-bundle-automator-workflow.md) | Bundle the Automator workflow in the repo and auto-install it | Accepted |
| [0007](0007-find-over-globstar.md) | Use find instead of globstar for nested markdown discovery | Accepted |
| [0008](0008-mktemp-for-frontmatter.md) | Use mktemp for frontmatter temp files | Accepted |
| [0009](0009-five-tier-escalation-profiles.md) | Five-tier escalation profile model (replaces ten-profile menu) | Accepted |
| [0010](0010-omlx-over-ollama.md) | oMLX over Ollama as the local model server (supersedes 0004) | Accepted |
| [0011](0011-pep723-helpers-for-libraries.md) | PEP 723 inline-deps helper scripts for non-CLI Python libraries (refines 0001) | Accepted |
| [0012](0012-auto-router-architecture.md) | Auto-router profile — analyze PDF, dispatch to internal profile | Accepted |
| [0013](0013-hybrid-two-pass-architecture.md) | Hybrid profile — olmOCR-2 first, Claude rescues flagged pages | Accepted |
| [0014](0014-text-model-and-locked-schema-for-frontmatter.md) | Text-only model + locked schema + validated fallback for YAML frontmatter (refines 0003) | Accepted |

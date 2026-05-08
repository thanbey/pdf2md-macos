# ADR-0006: Bundle the Automator workflow in the repo and auto-install it

**Date:** 2026-05-08
**Status:** Accepted

## Context

The Finder Quick Action (right-click PDF → convert) requires an Automator workflow file at `~/Library/Services/pdf2md.workflow`. Originally, users had to create this manually via a 6-step Automator walkthrough.

The workflow is not custom to any individual system — it simply calls `$HOME/bin/pdf2md-finder.sh "$@"`, which resolves correctly on any Mac.

## Decision

Include `pdf2md.workflow` in the repository. Have `install.sh` copy it to `~/Library/Services/` automatically during installation.

## Consequences

- One-step install — no manual Automator setup required.
- The README's Finder section is now a short paragraph instead of a 6-step guide.
- Reinstalling or updating is seamless: `install.sh` overwrites the workflow with the latest version.
- The workflow bundle is a directory with a plist and a thumbnail; adds ~3 files to the repo.

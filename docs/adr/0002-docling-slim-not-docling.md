# ADR-0002: Use docling-slim instead of docling package

**Date:** 2026-05-08
**Status:** Accepted

## Context

The `docling` PyPI package no longer provides an executable CLI. Running `uv tool install docling` fails with "No executables are provided by package `docling`."

The `docling` CLI binary now ships via the `docling-slim` dependency package.

## Decision

Replace all references to `uv tool install docling` with `uv tool install docling-slim` across install.sh, README.md, and profile documentation.

## Consequences

- The install script works correctly.
- Upgrade instructions reference the correct package name.
- If upstream reverses this change, we'll need to update again.

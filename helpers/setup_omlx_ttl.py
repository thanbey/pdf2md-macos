#!/usr/bin/env -S uv run --script
# /// script
# requires-python = ">=3.11"
# dependencies = ["httpx>=0.27"]
# ///
"""
Apply per-model TTL + pinned settings on a running oMLX server.

oMLX keeps loaded models resident in RAM until evicted (LRU when memory
runs low). For pdf2md we want the olmOCR model to auto-unload after some
idle period so it doesn't hog memory between conversions.

This helper PUTs ModelSettingsRequest to /admin/api/models/<id>/settings,
authenticating with the api_key from ~/.omlx/settings.json.

Usage:
    uv run --script setup_omlx_ttl.py <model_id> [<ttl_seconds> [<is_pinned>]]

Defaults: ttl_seconds=1800 (30 min), is_pinned=false.

Exit codes:
    0  applied successfully (or already at desired values)
    2  api_key not configured in ~/.omlx/settings.json
       (set it via the menubar app: Settings → Security → API Key)
    3  oMLX not reachable on its server URL
    4  model not found on /v1/models
    5  HTTP error from admin API
"""
from __future__ import annotations

import json
import os
import sys
from pathlib import Path

import httpx

OMLX_SETTINGS = Path(os.environ.get("OMLX_SETTINGS", Path.home() / ".omlx" / "settings.json"))


def load_omlx_config() -> tuple[str, str | None]:
    """Return (server_url, api_key) from oMLX settings.json."""
    if not OMLX_SETTINGS.exists():
        print(f"error: oMLX settings file not found at {OMLX_SETTINGS}", file=sys.stderr)
        sys.exit(3)
    s = json.loads(OMLX_SETTINGS.read_text())
    host = s.get("server", {}).get("host", "127.0.0.1")
    port = s.get("server", {}).get("port", 8000)
    return f"http://{host}:{port}", s.get("auth", {}).get("api_key")


def main() -> int:
    if len(sys.argv) < 2:
        print("usage: setup_omlx_ttl.py <model_id> [<ttl_seconds> [<is_pinned>]]", file=sys.stderr)
        return 2

    model_id = sys.argv[1]
    ttl_seconds = int(sys.argv[2]) if len(sys.argv) > 2 else 1800
    is_pinned = sys.argv[3].lower() in ("1", "true", "yes") if len(sys.argv) > 3 else False

    base_url, api_key = load_omlx_config()

    if not api_key:
        print(
            "→ Skipped: oMLX has no api_key configured (~/.omlx/settings.json: auth.api_key is null).\n"
            "  Set one in the oMLX menubar app (Settings → Security → API Key) and re-run\n"
            "  this script. Until then, the model will stay resident until LRU eviction.",
            file=sys.stderr,
        )
        return 2

    auth_headers = {"Authorization": f"Bearer {api_key}"}
    with httpx.Client(base_url=base_url, timeout=10.0, headers=auth_headers) as client:
        # Reachability check — Bearer is fine for /v1.
        try:
            r = client.get("/v1/models")
            r.raise_for_status()
        except (httpx.ConnectError, httpx.HTTPStatusError) as exc:
            print(f"error: oMLX not reachable at {base_url}: {exc}", file=sys.stderr)
            return 3

        # Login → session cookie. Admin endpoints want a session, not bearer.
        login = client.post("/admin/api/login", json={"api_key": api_key})
        if login.status_code == 401:
            print("error: api_key in ~/.omlx/settings.json is wrong (401 from /admin/api/login)", file=sys.stderr)
            return 5
        login.raise_for_status()

        # The full discovery list lives behind /admin/api/models — /v1/models
        # only lists lazy-loaded ones, so use the admin endpoint to check
        # whether the target was discovered at all.
        try:
            disco = client.get("/admin/api/models")
            disco.raise_for_status()
            disco_data = disco.json()
            # API shape can be {"models": [...]} or [...] depending on version.
            entries = disco_data.get("models", disco_data) if isinstance(disco_data, dict) else disco_data
            served = {(m.get("id") or m.get("name") or m.get("model_id")) for m in entries}
            served.discard(None)
        except (httpx.HTTPStatusError, ValueError, AttributeError):
            # Discovery probe failed — skip the preflight check and let
            # the PUT below surface any error directly.
            served = None

        if served is not None and model_id not in served:
            print(
                f"error: model {model_id!r} not in oMLX discovery (have: {sorted(served)})",
                file=sys.stderr,
            )
            return 4

        # Apply per-model settings
        body = {"ttl_seconds": ttl_seconds, "is_pinned": is_pinned}
        put = client.put(f"/admin/api/models/{model_id}/settings", json=body)
        if not put.is_success:
            print(f"error: PUT /admin/api/models/{model_id}/settings → {put.status_code}: {put.text[:300]}", file=sys.stderr)
            return 5

    print(f"✓ {model_id}: ttl_seconds={ttl_seconds} is_pinned={str(is_pinned).lower()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())

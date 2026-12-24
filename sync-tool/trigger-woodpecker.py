#!/usr/bin/env python3
"""Trigger a single Woodpecker CI relay sync pipeline for all rules in a sync-config file."""

import json
import os
import pathlib
import sys
import time
import urllib.error
import urllib.request

try:
    import yaml  # type: ignore
except ImportError:
    yaml = None


def parse_rules(path: str) -> dict:
    with open(path, "r", encoding="utf-8") as fh:
        content = fh.read()

    if yaml is not None:
        data = yaml.safe_load(content)
        if not isinstance(data, dict) or not data:
            raise ValueError(f"Expected non-empty YAML mapping in {path}")
        return data

    # 无 PyYAML 时回退到简单单行 "src: dst" 解析
    mappings: dict[str, str] = {}
    for raw_line in content.splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if ": " not in line:
            raise ValueError(f"Invalid mapping line in {path} (install PyYAML for extended rules): {raw_line!r}")
        src, dst = line.split(": ", 1)
        mappings[src.strip().strip("'\"")] = dst.strip().strip("'\"")
    if not mappings:
        raise ValueError(f"No image mappings found in {path}")
    return mappings


def build_pipeline_message(cache_name: str, rules: dict) -> str:
    sources = list(rules.keys())
    if len(sources) == 1:
        summary = sources[0]
    else:
        preview = ", ".join(sources[:2])
        if len(sources) > 2:
            preview += f", +{len(sources) - 2} more"
        summary = f"{len(sources)} sources ({preview})"

    run_id = os.environ.get("GITHUB_RUN_ID", "").strip()
    suffix = f" [GH #{run_id}]" if run_id else ""
    return f"sync [{cache_name}] {summary}{suffix}"


def trigger_pipeline(
    server: str,
    repo_id: str,
    token: str,
    branch: str,
    rules: dict,
    cache_name: str,
    dry_run: bool = False,
    retries: int = 3,
) -> dict:
    url = f"{server.rstrip('/')}/api/repos/{repo_id}/pipelines"
    message = build_pipeline_message(cache_name, rules)
    variables = {
        "SYNC_IMAGES": json.dumps(rules, separators=(",", ":")),
        "CACHE_NAME": cache_name,
    }
    if dry_run:
        variables["DRY_RUN"] = "true"
        message = "[DRY-RUN] " + message

    payload = json.dumps(
        {
            "branch": branch,
            "message": message,
            "variables": variables,
        }
    ).encode("utf-8")

    last_err: Exception | None = None
    for attempt in range(1, retries + 1):
        req = urllib.request.Request(
            url,
            data=payload,
            method="POST",
            headers={
                "Authorization": f"Bearer {token}",
                "Content-Type": "application/json",
                "User-Agent": "image-build-relay-trigger/2.1",
            },
        )
        try:
            with urllib.request.urlopen(req, timeout=30) as resp:
                return json.loads(resp.read().decode("utf-8"))
        except (urllib.error.URLError, urllib.error.HTTPError, TimeoutError) as err:
            last_err = err
            detail = ""
            if isinstance(err, urllib.error.HTTPError):
                detail = err.read().decode("utf-8", errors="replace")
            print(
                f"[attempt {attempt}/{retries}] trigger failed ({cache_name}): {err} {detail}",
                file=sys.stderr,
            )
            if attempt < retries:
                time.sleep(3 * attempt)
    raise RuntimeError(f"Failed to trigger Woodpecker pipeline after {retries} attempts: {last_err}")


def main() -> int:
    if len(sys.argv) != 2:
        print(f"Usage: {sys.argv[0]} <sync-config.yaml>", file=sys.stderr)
        return 2

    config_path = sys.argv[1]
    token = os.environ.get("WPK_TOKEN", "").strip()
    if not token:
        print("ERROR: WPK_TOKEN environment variable is required", file=sys.stderr)
        return 1

    server = os.environ.get("WPK_SERVER", "https://wpk.misakacloud.dev").strip()
    repo_id = os.environ.get("WPK_REPO_ID", "1").strip()
    branch = os.environ.get("WPK_BRANCH", "main").strip()
    cache_name = os.environ.get("WPK_CACHE_NAME", "").strip() or pathlib.Path(config_path).stem
    dry_run = os.environ.get("SYNCER_DRY_RUN", "").strip().lower() in ("1", "true", "yes")

    rules = parse_rules(config_path)
    result = trigger_pipeline(server, repo_id, token, branch, rules, cache_name, dry_run=dry_run)
    number = result.get("number")
    status = result.get("status")
    pipeline_url = f"{server.rstrip('/')}/repos/{repo_id}/pipeline/{number}"
    print(f"Triggered batch relay sync ({len(rules)} source(s), cache={cache_name}, dry_run={dry_run}):")
    for src, target_spec in rules.items():
        print(f"  - {src} -> {target_spec}")
    print(f"Woodpecker pipeline #{number} ({status}): {pipeline_url}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())

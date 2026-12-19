#!/usr/bin/env python3
"""Build-time bundler for JFlix's default CloudStream 3 repositories.

Fetches the 8 curated CloudStream repositories from official_addons_registry.dart,
downloads every working non-NSFW `.cs3` archive, verifies SHA-256 (when provided)
and archive integrity (`classes.dex` + `manifest.json`), and writes a single
`assets/default_cs3/default_repos.zip` asset that Android unpacks on first launch.

Uses Python standard library only. Never fails the build if a single plugin or
repository is temporarily unreachable; the app retries any missing repo at runtime.
"""

from __future__ import annotations

import concurrent.futures
import hashlib
import io
import json
import os
import re
import ssl
import sys
import time
import urllib.error
import urllib.request
import zipfile
from pathlib import Path
from typing import Any

USER_AGENT = "JFlix-RepoBundler/2.0.1"
TIMEOUT_SECONDS = 30
MAX_RETRIES = 3
WORKERS = 8

# Keep in exact sync with lib/features/addons/data/official_addons_registry.dart.
OFFICIAL_REPOS: list[dict[str, str]] = [
    {
        "id": "cs_megix",
        "name": "Megix Repo",
        "shortcode": "megix",
        "languageBadge": "Hindi + English",
        "description": (
            "Hindi & English CloudStream repository (CineStream, Bollyflix, "
            "VegaMovies, UHDMovies, and multi-audio extractors)."
        ),
        "repoUrl": "https://raw.githubusercontent.com/SaurabhKaperwan/CSX/builds/CS.json",
    },
    {
        "id": "cs_cnc",
        "name": "CNC Repo",
        "shortcode": "cncverse",
        "languageBadge": "All Language",
        "description": (
            "CNCVerse multi-language CloudStream repository spanning global cinema, "
            "OTT mirrors, anime, and international streams."
        ),
        "repoUrl": (
            "https://raw.githubusercontent.com/NivinCNC/"
            "CNCVerse-Cloud-Stream-Extension/refs/heads/builds/CNC.json"
        ),
    },
    {
        "id": "cs_phisher",
        "name": "Phisher Repo",
        "shortcode": "phisher98",
        "languageBadge": "English + Multi",
        "description": (
            "Phisher98 community CloudStream repository featuring StreamPlay, "
            "HiAnime, SuperStream, and dozens of active scrapers."
        ),
        "repoUrl": (
            "https://raw.githubusercontent.com/phisher98/"
            "cloudstream-extensions-phisher/refs/heads/builds/repo.json"
        ),
    },
    {
        "id": "cs_cinephile",
        "name": "Cinephile",
        "shortcode": "cinephile",
        "languageBadge": "English + Regional",
        "description": (
            "Curated cinema & series CloudStream repository by rockhero1234 "
            "with direct 1080p/4K stream extractors."
        ),
        "repoUrl": (
            "https://raw.githubusercontent.com/rockhero1234/"
            "cinephile/refs/heads/builds/repo.json"
        ),
    },
    {
        "id": "cs_reflex",
        "name": "Reflex Repo",
        "shortcode": "reflex",
        "languageBadge": "English",
        "description": (
            "Reflex755 CloudStream repository with fast English movie and TV "
            "series resolvers."
        ),
        "repoUrl": (
            "https://raw.githubusercontent.com/Reflex755/"
            "ReflexRepo/refs/heads/builds/repo.json"
        ),
    },
    {
        "id": "cs_raghav",
        "name": "Raghav Repo",
        "shortcode": "raghav",
        "languageBadge": "Hindi + Anime",
        "description": (
            "Raghav CloudStream extension repository featuring anime, dual-audio "
            "releases, and regional Indian sources."
        ),
        "repoUrl": (
            "https://raw.githubusercontent.com/KSHITIJ8473/"
            "raghav/builds/repo.json"
        ),
    },
    {
        "id": "cs_allforu",
        "name": "AllForU",
        "shortcode": "allforu",
        "languageBadge": "Multi-Language",
        "description": (
            "AllForU CloudStream repository with multi-language movies, series, "
            "and regional providers."
        ),
        "repoUrl": (
            "https://raw.githubusercontent.com/RVRBEAST76/"
            "allforu-repo/builds/repo.json"
        ),
    },
    {
        "id": "cs_recloudstream",
        "name": "CloudStream Providers Repository",
        "shortcode": "recloudstream",
        "languageBadge": "Official Base",
        "description": (
            "Baseline recloudstream/extensions provider repository maintained "
            "alongside the core CloudStream runtime."
        ),
        "repoUrl": (
            "https://raw.githubusercontent.com/recloudstream/"
            "extensions/master/repo.json"
        ),
    },
]

_SSL_CTX = ssl.create_default_context()


def sanitize_segment(raw: str) -> str:
    cleaned = re.sub(r"[^A-Za-z0-9._-]", "_", raw or "")
    return cleaned if cleaned else "plugin"


def fetch_bytes(url: str) -> bytes:
    last_err: Exception | None = None
    for attempt in range(1, MAX_RETRIES + 1):
        try:
            req = urllib.request.Request(
                url,
                headers={"User-Agent": USER_AGENT, "Accept": "*/*"},
            )
            with urllib.request.urlopen(req, timeout=TIMEOUT_SECONDS, context=_SSL_CTX) as resp:
                return resp.read()
        except Exception as exc:
            last_err = exc
            if attempt < MAX_RETRIES:
                time.sleep(1.5 * attempt)
    assert last_err is not None
    raise last_err


def fetch_json(url: str) -> Any:
    return json.loads(fetch_bytes(url).decode("utf-8", errors="replace"))


def is_nsfw_plugin(plugin: dict[str, Any]) -> bool:
    tv_types = plugin.get("tvTypes") or []
    return any(isinstance(t, str) and t.strip().lower() == "nsfw" for t in tv_types)


def normalize_plugin_meta(raw: dict[str, Any]) -> dict[str, Any]:
    name = str(raw.get("name") or raw.get("internalName") or "Plugin")
    internal_name = str(raw.get("internalName") or raw.get("name") or "plugin")
    out: dict[str, Any] = {
        "name": name,
        "internalName": internal_name,
        "url": str(raw.get("url") or "").strip(),
        "version": int(raw.get("version") or 0),
        "apiVersion": int(raw.get("apiVersion") or 1),
        "language": str(raw.get("language") or "en"),
        "status": int(raw.get("status") if raw.get("status") is not None else 1),
        "fileSize": int(raw.get("fileSize") or 0),
    }
    tv_types = [t for t in (raw.get("tvTypes") or []) if isinstance(t, str)]
    if tv_types:
        out["tvTypes"] = tv_types
    if raw.get("iconUrl"):
        out["iconUrl"] = str(raw["iconUrl"])
    authors = [a for a in (raw.get("authors") or []) if isinstance(a, str)]
    if authors:
        out["authors"] = authors
    if raw.get("description"):
        out["description"] = str(raw["description"])
    if raw.get("fileHash"):
        out["fileHash"] = str(raw["fileHash"])
    if raw.get("repositoryUrl"):
        out["repositoryUrl"] = str(raw["repositoryUrl"])
    return out


def validate_cs3_archive(data: bytes, expected_hash: str | None) -> tuple[bool, str | None]:
    if expected_hash:
        norm = expected_hash.strip()
        if norm.lower().startswith("sha256-"):
            norm = norm[7:]
        norm = norm.lower()
        if norm:
            actual = hashlib.sha256(data).hexdigest().lower()
            if actual != norm:
                return False, "sha256 mismatch"
    try:
        with zipfile.ZipFile(io.BytesIO(data), "r") as zf:
            names = set(zf.namelist())
            if "classes.dex" not in names or "manifest.json" not in names:
                return False, "missing classes.dex or manifest.json"
            if zf.getinfo("classes.dex").file_size <= 0:
                return False, "empty classes.dex"
            manifest = json.loads(zf.read("manifest.json").decode("utf-8", errors="replace"))
            if not str(manifest.get("pluginClassName") or "").strip():
                return False, "missing pluginClassName"
    except Exception as exc:
        return False, f"invalid zip: {exc}"
    return True, None


def download_and_validate(
    repo_id: str,
    meta: dict[str, Any],
) -> tuple[dict[str, Any] | None, bytes | None, str | None]:
    url = meta["url"]
    internal_name = meta["internalName"]
    try:
        blob = fetch_bytes(url)
    except Exception as exc:
        return None, None, f"{repo_id}/{internal_name}: download failed ({exc})"
    ok, err = validate_cs3_archive(blob, meta.get("fileHash"))
    if not ok:
        return None, None, f"{repo_id}/{internal_name}: {err}"
    safe_repo = sanitize_segment(repo_id)
    safe_name = sanitize_segment(internal_name)
    zip_entry = f"plugins/{safe_repo}/{safe_name}.cs3"
    plugin_record: dict[str, Any] = {
        "uid": f"{repo_id}::{internal_name}",
        "repoId": repo_id,
        "internalName": internal_name,
        "name": meta["name"],
        "downloadUrl": url,
        "zipEntry": zip_entry,
        "version": meta["version"],
        "apiVersion": meta["apiVersion"],
        "language": meta["language"],
        "fileSize": len(blob),
        "enabled": True,
    }
    if meta.get("tvTypes"):
        plugin_record["tvTypes"] = meta["tvTypes"]
    if meta.get("iconUrl"):
        plugin_record["iconUrl"] = meta["iconUrl"]
    if meta.get("fileHash"):
        plugin_record["fileHash"] = meta["fileHash"]
    return plugin_record, blob, None


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    out_dir = root / "assets" / "default_cs3"
    out_dir.mkdir(parents=True, exist_ok=True)
    out_zip = out_dir / "default_repos.zip"
    tmp_zip = out_dir / "default_repos.zip.tmp"

    now_ms = int(time.time() * 1000)
    repos_manifest: list[dict[str, Any]] = []
    download_jobs: list[tuple[str, dict[str, Any]]] = []
    skipped_errors: list[str] = []

    print(f"Indexing {len(OFFICIAL_REPOS)} default CloudStream repositories...")
    for official in OFFICIAL_REPOS:
        repo_id = official["id"]
        repo_url = official["repoUrl"]
        try:
            repo_doc = fetch_json(repo_url)
            if not isinstance(repo_doc, dict):
                raise ValueError("repo.json is not a JSON object")
            plugin_lists = [
                str(u).strip()
                for u in (repo_doc.get("pluginLists") or [])
                if isinstance(u, str) and str(u).strip()
            ]
            if not plugin_lists:
                raise ValueError("no pluginLists declared")
        except Exception as exc:
            msg = f"{repo_id}: repo index failed ({exc})"
            skipped_errors.append(msg)
            print(f"  [WARN] {msg}")
            continue

        by_internal: dict[str, dict[str, Any]] = {}
        for pl_url in plugin_lists:
            try:
                raw_list = fetch_json(pl_url)
                if not isinstance(raw_list, list):
                    continue
                for raw_item in raw_list:
                    if not isinstance(raw_item, dict):
                        continue
                    meta = normalize_plugin_meta(raw_item)
                    if not meta["url"]:
                        continue
                    key = meta["internalName"]
                    prev = by_internal.get(key)
                    if prev is None or meta["version"] > prev["version"]:
                        by_internal[key] = meta
            except Exception as exc:
                msg = f"{repo_id}: plugin list {pl_url} failed ({exc})"
                skipped_errors.append(msg)
                print(f"  [WARN] {msg}")

        all_plugins = sorted(
            by_internal.values(),
            key=lambda p: p["name"].lower(),
        )
        working_non_nsfw = [
            p for p in all_plugins if p["status"] == 1 and p["url"] and not is_nsfw_plugin(p)
        ]

        repo_entry: dict[str, Any] = {
            "id": repo_id,
            "name": official["name"],
            "description": official["description"],
            "repoUrl": repo_url,
            "shortcode": official["shortcode"],
            "languageBadge": official["languageBadge"],
            "isOfficial": True,
            "pluginLists": plugin_lists,
            "plugins": all_plugins,
            "lastSyncedAtMs": now_ms,
        }
        if repo_doc.get("iconUrl"):
            repo_entry["iconUrl"] = str(repo_doc["iconUrl"])
        repos_manifest.append(repo_entry)

        print(f"  [OK] {repo_id}: {len(working_non_nsfw)} working non-NSFW plugins queued")
        for meta in working_non_nsfw:
            download_jobs.append((repo_id, meta))

    print(f"Downloading {len(download_jobs)} .cs3 archives with {WORKERS} workers...")
    bundled_plugins: list[dict[str, Any]] = []
    seen_entries: set[str] = set()
    total_raw_bytes = 0

    with zipfile.ZipFile(tmp_zip, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        with concurrent.futures.ThreadPoolExecutor(max_workers=WORKERS) as pool:
            futures = [
                pool.submit(download_and_validate, repo_id, meta)
                for repo_id, meta in download_jobs
            ]
            for fut in concurrent.futures.as_completed(futures):
                rec, blob, err = fut.result()
                if err is not None:
                    skipped_errors.append(err)
                    continue
                assert rec is not None and blob is not None
                entry_path = rec["zipEntry"]
                if entry_path in seen_entries:
                    continue
                seen_entries.add(entry_path)
                zf.writestr(entry_path, blob)
                bundled_plugins.append(rec)
                total_raw_bytes += len(blob)

        bundled_plugins.sort(key=lambda p: p["uid"])
        manifest = {
            "version": 1,
            "generatedAtMs": now_ms,
            "repos": repos_manifest,
            "plugins": bundled_plugins,
        }
        zf.writestr(
            "manifest.json",
            json.dumps(manifest, separators=(",", ":")).encode("utf-8"),
        )

    os.replace(tmp_zip, out_zip)
    zip_mb = out_zip.stat().st_size / (1024 * 1024)
    raw_mb = total_raw_bytes / (1024 * 1024)
    print(
        f"Bundled {len(repos_manifest)}/{len(OFFICIAL_REPOS)} repos and "
        f"{len(bundled_plugins)}/{len(download_jobs)} plugins "
        f"({raw_mb:.2f} MB raw -> {zip_mb:.2f} MB zip) at {out_zip}"
    )
    if skipped_errors:
        print(f"Skipped {len(skipped_errors)} item(s):")
        for err in skipped_errors[:25]:
            print(f"  - {err}")
        if len(skipped_errors) > 25:
            print(f"  ... and {len(skipped_errors) - 25} more")
    return 0


if __name__ == "__main__":
    sys.exit(main())

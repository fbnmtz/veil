#!/usr/bin/env python3
"""Fetch and parse the Omarchy community themes catalog from omarchy.org/themes/.

Only fetches from the fixed HTTPS endpoint https://omarchy.org/themes/ with a
strict timeout and response size cap, validates GitHub repository URLs, and
outputs sanitized JSON for Veil's Theme Manager UI.
"""

import html
import json
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path

CATALOG_URL = "https://omarchy.org/themes/"
MAX_BYTES = 1024 * 1024  # 1 MiB cap
TIMEOUT_SECS = 10
GITHUB_REPO_RE = re.compile(r"^https://github\.com/([A-Za-z0-9._-]+)/([A-Za-z0-9._-]+)$")
CARD_RE = re.compile(
    r'<a\s+href="(https://github\.com/[^"]+)"[^>]*>.*?<span[^>]*>([^<]+)</span>\s*</a>',
    re.DOTALL,
)


def derive_slug(repo_name: str) -> str:
    slug = repo_name.removesuffix(".git").lower()
    if slug.startswith("omarchy-"):
        slug = slug[len("omarchy-"):]
    if slug.endswith("-theme"):
        slug = slug[: -len("-theme")]
    return slug


def clean_text(value: str, max_len: int = 80) -> str:
    text = html.unescape(value or "")
    text = " ".join(text.replace("\0", "").splitlines()).strip()
    return text[:max_len]


def parse_catalog(raw_html: str) -> list[dict]:
    seen = set()
    items = []
    for url, label in CARD_RE.findall(raw_html):
        clean_url = url.strip().rstrip("/")
        m = GITHUB_REPO_RE.match(clean_url)
        if not m:
            continue
        owner, repo = m.group(1), m.group(2)
        if clean_url in seen:
            continue
        seen.add(clean_url)
        slug = derive_slug(repo)
        if not slug or ".." in slug:
            continue
        name = clean_text(label, 80) or slug
        items.append({
            "name": name,
            "slug": slug,
            "owner": clean_text(owner, 64),
            "repo": clean_text(repo, 96),
            "url": clean_url,
        })
    items.sort(key=lambda item: item["name"].lower())
    return items


def fetch_catalog() -> dict:
    req = urllib.request.Request(
        CATALOG_URL,
        headers={"User-Agent": "veil-omarchy-plugin/2.1"},
    )
    try:
        with urllib.request.urlopen(req, timeout=TIMEOUT_SECS) as resp:
            raw = resp.read(MAX_BYTES + 1)
            if len(raw) > MAX_BYTES:
                return {"ok": False, "error": "catalog response exceeded 1 MiB limit", "themes": []}
            text = raw.decode("utf-8", errors="replace")
    except (urllib.error.URLError, TimeoutError, OSError) as err:
        return {"ok": False, "error": str(err), "themes": []}

    themes = parse_catalog(text)
    return {"ok": True, "count": len(themes), "themes": themes}


def main(argv) -> int:
    if len(argv) >= 2 and argv[0] == "parse-file":
        raw = Path(argv[1]).read_text(encoding="utf-8", errors="replace")[:MAX_BYTES]
        themes = parse_catalog(raw)
        print(json.dumps({"ok": True, "count": len(themes), "themes": themes}, ensure_ascii=False))
        return 0

    result = fetch_catalog()
    print(json.dumps(result, ensure_ascii=False))
    return 0 if result.get("ok") else 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

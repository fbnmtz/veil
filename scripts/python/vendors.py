#!/usr/bin/env python3
"""Multi-vendor discovery and lockscreen customization resolver for Veil.

Discovers vendor projects under ./vendors/ (both built-in adapters such as
adi1090x/dynamic-wallpaper and declarative vendor.json manifests) and safely
resolves background images and optional lockscreen customizations.
"""

import json
import re
import sys
from datetime import datetime
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parents[2]
VENDORS_DIR = BASE_DIR / "vendors"
ALLOWED_IMAGE_EXTS = (".jpg", ".jpeg", ".png", ".webp")
VALID_ID_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$")
VALID_CAPABILITIES = {"background", "widgets", "password", "user", "appearance"}
MAX_MANIFEST_BYTES = 262144
MAX_STYLES = 128


def is_safe_id(value) -> bool:
    return isinstance(value, str) and bool(VALID_ID_RE.match(value)) and ".." not in value


def clamp_str(value, max_len: int = 240) -> str:
    if not isinstance(value, str):
        return ""
    cleaned = " ".join(value.replace("\0", "").splitlines()).strip()
    return cleaned[:max_len]


def format_label(slug: str) -> str:
    parts = [p for p in re.split(r"[-_]+", slug) if p]
    if not parts:
        return slug
    return " ".join(p[:1].upper() + p[1:] for p in parts)


def safe_subpath(root: Path, rel: str) -> Path | None:
    if not isinstance(rel, str) or not rel or rel.startswith("/") or "\0" in rel:
        return None
    if any(part in ("", ".", "..") for part in Path(rel).parts):
        return None
    root_resolved = root.resolve()
    candidate = root_resolved / rel
    try:
        resolved = candidate.resolve()
    except OSError:
        return None
    if not resolved.is_relative_to(root_resolved):
        return None
    # Reject symlinks anywhere along the relative segment.
    cur = root_resolved
    for part in Path(rel).parts:
        cur = cur / part
        if cur.is_symlink():
            return None
    return resolved


def current_hour() -> int:
    return datetime.now().hour


def find_hourly_image(style_dir: Path, hour: int) -> Path | None:
    if not style_dir.is_dir() or style_dir.is_symlink():
        return None
    hour = max(0, min(23, int(hour)))
    order = list(range(hour, -1, -1)) + list(range(23, hour, -1))
    for h in order:
        for ext in ALLOWED_IMAGE_EXTS:
            candidate = style_dir / f"{h}{ext}"
            if candidate.is_file() and not candidate.is_symlink():
                return candidate
    files = sorted(
        f for f in style_dir.iterdir()
        if f.is_file()
        and not f.is_symlink()
        and not f.name.startswith(".")
        and f.suffix.lower() in ALLOWED_IMAGE_EXTS
    )
    return files[0] if files else None


def list_hourly_frames(style_dir: Path) -> list[dict]:
    """Return ordered unique frame paths for an hourly vendor style."""
    if not style_dir.is_dir() or style_dir.is_symlink():
        return []
    raw_frames: list[tuple[int, Path, tuple[int, int] | None]] = []
    for h in range(24):
        for ext in ALLOWED_IMAGE_EXTS:
            candidate = style_dir / f"{h}{ext}"
            if candidate.is_file() and not candidate.is_symlink():
                try:
                    st = candidate.stat()
                    identity = (st.st_dev, st.st_ino)
                except OSError:
                    identity = None
                raw_frames.append((h, candidate, identity))
                break

    if not raw_frames:
        files = sorted(
            f for f in style_dir.iterdir()
            if f.is_file()
            and not f.is_symlink()
            and not f.name.startswith(".")
            and f.suffix.lower() in ALLOWED_IMAGE_EXTS
        )
        for idx, f in enumerate(files):
            try:
                st = f.stat()
                identity = (st.st_dev, st.st_ino)
            except OSError:
                identity = None
            raw_frames.append((idx, f, identity))

    if not raw_frames:
        return []

    # Collapse consecutive hardlinked duplicate hours (and wrap-around repeats)
    # so Loop mode produces a visible transition on every step.
    deduped: list[tuple[int, Path, tuple[int, int] | None]] = []
    for item in raw_frames:
        if deduped and item[2] is not None and deduped[-1][2] == item[2]:
            continue
        deduped.append(item)
    while len(deduped) > 1 and deduped[0][2] is not None and deduped[-1][2] == deduped[0][2]:
        deduped.pop()

    return [{"hour": h, "path": str(path)} for h, path, _ in deduped]


def count_hourly_images(style_dir: Path) -> int:
    """Count distinct image files in an hourly style directory."""
    if not style_dir.is_dir() or style_dir.is_symlink():
        return 0
    seen_inodes: set[tuple[int, int]] = set()
    fallback_count = 0
    for f in style_dir.iterdir():
        if (
            not f.is_file()
            or f.is_symlink()
            or f.name.startswith(".")
            or f.suffix.lower() not in ALLOWED_IMAGE_EXTS
        ):
            continue
        try:
            st = f.stat()
            seen_inodes.add((st.st_dev, st.st_ino))
        except OSError:
            fallback_count += 1
    return len(seen_inodes) + fallback_count


def format_image_count_description(count: int) -> str:
    unit = "image" if count == 1 else "images"
    return f"24-hour cycle ({count} {unit})"


def discover_dynamic_wallpaper(vendor_dir: Path, hour: int) -> dict | None:
    images_dir = vendor_dir / "images"
    if not images_dir.is_dir() or images_dir.is_symlink():
        return None

    styles = []
    for entry in sorted(images_dir.iterdir(), key=lambda p: p.name.lower()):
        if not entry.is_dir() or entry.is_symlink() or not is_safe_id(entry.name):
            continue
        total = count_hourly_images(entry)
        if total == 0:
            continue
        preview = find_hourly_image(entry, hour)
        styles.append({
            "id": entry.name,
            "label": format_label(entry.name),
            "description": format_image_count_description(total),
            "supportsHour": True,
            "capabilities": ["background"],
            "previewPath": str(preview) if preview else "",
            "_bgMode": "hourly",
            "_bgDir": str(entry.resolve()),
        })

    if not styles:
        return None

    return {
        "id": vendor_dir.name,
        "name": "Dynamic Wallpaper",
        "version": "3.0",
        "author": "adi1090x",
        "license": "GPL-3.0",
        "description": "Time-of-day dynamic wallpapers that shift automatically with the hour.",
        "capabilities": ["background"],
        "supportsHour": True,
        "styles": styles,
    }


def discover_manifest_vendor(vendor_dir: Path, hour: int) -> dict | None:
    manifest_path = vendor_dir / "vendor.json"
    if not manifest_path.is_file() or manifest_path.is_symlink():
        return None
    try:
        if manifest_path.stat().st_size > MAX_MANIFEST_BYTES:
            return None
        data = json.loads(manifest_path.read_text(encoding="utf-8"))
    except (OSError, ValueError, TypeError):
        return None

    if not isinstance(data, dict) or data.get("schemaVersion") != 1:
        return None

    raw_styles = data.get("styles")
    if not isinstance(raw_styles, list) or not raw_styles:
        return None

    vendor_id = vendor_dir.name
    if not is_safe_id(vendor_id):
        return None

    styles = []
    vendor_caps = set()
    vendor_supports_hour = False

    for item in raw_styles[:MAX_STYLES]:
        if not isinstance(item, dict):
            continue
        sid = item.get("id")
        if not is_safe_id(sid):
            continue

        style_caps = []
        supports_hour = False
        preview_path = ""
        bg_mode = ""
        bg_target = ""

        bg = item.get("background")
        if isinstance(bg, dict):
            mode = bg.get("mode", "static")
            if mode == "hourly":
                target = safe_subpath(vendor_dir, str(bg.get("dir", "")))
                if target and target.is_dir():
                    img = find_hourly_image(target, hour)
                    if img:
                        preview_path = str(img)
                    bg_mode = "hourly"
                    bg_target = str(target)
                    supports_hour = True
                    vendor_supports_hour = True
                    style_caps.append("background")
                    if not item.get("description"):
                        item = dict(item)
                        item["description"] = format_image_count_description(count_hourly_images(target))
            elif mode == "static":
                target = safe_subpath(vendor_dir, str(bg.get("path", "")))
                if target and target.is_file() and target.suffix.lower() in ALLOWED_IMAGE_EXTS:
                    preview_path = str(target)
                    bg_mode = "static"
                    bg_target = str(target)
                    style_caps.append("background")

        customizations = {}
        if isinstance(item.get("widgets"), list):
            customizations["widgets"] = item["widgets"]
            style_caps.append("widgets")
        if isinstance(item.get("password"), dict):
            customizations["password"] = item["password"]
            style_caps.append("password")
        if isinstance(item.get("user"), dict):
            customizations["user"] = item["user"]
            style_caps.append("user")
        if isinstance(item.get("appearance"), dict):
            customizations["appearance"] = item["appearance"]
            style_caps.append("appearance")

        if not style_caps:
            continue

        vendor_caps.update(style_caps)
        styles.append({
            "id": sid,
            "label": clamp_str(item.get("label") or format_label(sid), 80),
            "description": clamp_str(item.get("description", ""), 200),
            "supportsHour": supports_hour,
            "capabilities": style_caps,
            "previewPath": preview_path,
            "hasCustomizations": any(k in customizations for k in ("widgets", "password", "user", "appearance")),
            "_bgMode": bg_mode,
            "_bgDir": bg_target if bg_mode == "hourly" else "",
            "_bgFile": bg_target if bg_mode == "static" else "",
            "_customizations": customizations,
        })

    if not styles:
        return None

    return {
        "id": vendor_id,
        "name": clamp_str(data.get("name") or format_label(vendor_id), 80),
        "version": clamp_str(data.get("version", ""), 24),
        "author": clamp_str(data.get("author", ""), 64),
        "license": clamp_str(data.get("license", ""), 32),
        "description": clamp_str(data.get("description", ""), 240),
        "capabilities": sorted(c for c in vendor_caps if c in VALID_CAPABILITIES),
        "supportsHour": vendor_supports_hour,
        "styles": styles,
    }


def discover_vendors(hour: int | None = None) -> list[dict]:
    if not VENDORS_DIR.is_dir():
        return []
    h = current_hour() if hour is None else max(0, min(23, int(hour)))
    vendors = []
    for entry in sorted(VENDORS_DIR.iterdir(), key=lambda p: p.name.lower()):
        if not entry.is_dir() or entry.is_symlink() or entry.name.startswith("."):
            continue
        if not is_safe_id(entry.name):
            continue
        vendor = None
        if (entry / "vendor.json").is_file():
            vendor = discover_manifest_vendor(entry, h)
        elif entry.name == "dynamic-wallpaper" and (entry / "images").is_dir():
            vendor = discover_dynamic_wallpaper(entry, h)
        if vendor:
            vendors.append(vendor)
    return vendors


def public_vendor(vendor: dict) -> dict:
    styles = []
    for s in vendor["styles"]:
        styles.append({
            "id": s["id"],
            "label": s["label"],
            "description": s.get("description", ""),
            "supportsHour": bool(s.get("supportsHour", False)),
            "capabilities": list(s.get("capabilities", [])),
            "previewPath": s.get("previewPath", ""),
            "hasCustomizations": bool(s.get("hasCustomizations", False)),
        })
    return {
        "id": vendor["id"],
        "name": vendor["name"],
        "version": vendor.get("version", ""),
        "author": vendor.get("author", ""),
        "license": vendor.get("license", ""),
        "description": vendor.get("description", ""),
        "capabilities": list(vendor.get("capabilities", [])),
        "supportsHour": bool(vendor.get("supportsHour", False)),
        "styles": styles,
    }


def resolve_vendor(vendor_id: str, style_id: str, hour_mode: str = "auto", manual_hour: int = 12) -> dict:
    if hour_mode not in ("auto", "manual", "loop"):
        hour_mode = "auto"
    hour = current_hour() if hour_mode != "manual" else max(0, min(23, int(manual_hour)))
    vendors = discover_vendors(hour)
    if not vendors:
        return {"ok": False, "error": "no vendors installed", "hour": hour}

    vendor = None
    if vendor_id:
        for v in vendors:
            if v["id"] == vendor_id:
                vendor = v
                break
    if vendor is None:
        return {"ok": False, "error": f"vendor not found: {vendor_id}", "hour": hour}

    styles = vendor["styles"]
    style = None
    if style_id:
        for s in styles:
            if s["id"] == style_id:
                style = s
                break
    if style is None:
        style = styles[0]

    image_path = ""
    frames = []
    if style.get("_bgMode") == "hourly" and style.get("_bgDir"):
        bg_dir = Path(style["_bgDir"])
        frames = list_hourly_frames(bg_dir)
        if hour_mode == "loop" and frames:
            hour = int(frames[0]["hour"])
            image_path = str(frames[0]["path"])
        else:
            img = find_hourly_image(bg_dir, hour)
            if img:
                image_path = str(img)
    elif style.get("_bgMode") == "static" and style.get("_bgFile"):
        image_path = style["_bgFile"]

    customizations = style.get("_customizations") or {}
    return {
        "ok": True,
        "vendorId": vendor["id"],
        "vendorName": vendor["name"],
        "styleId": style["id"],
        "styleLabel": style["label"],
        "hourMode": hour_mode,
        "hour": hour,
        "supportsHour": bool(style.get("supportsHour", False)),
        "imagePath": image_path,
        "frames": frames,
        "hasCustomizations": bool(style.get("hasCustomizations", False)),
        "customizations": customizations,
    }


def main(argv) -> int:
    if len(argv) >= 1 and argv[0] == "list":
        hour = None
        if len(argv) >= 2:
            try:
                hour = int(argv[1])
            except ValueError:
                hour = None
        vendors = [public_vendor(v) for v in discover_vendors(hour)]
        print(json.dumps({"vendors": vendors, "hour": current_hour() if hour is None else max(0, min(23, hour))}, ensure_ascii=False))
        return 0

    if len(argv) >= 2 and argv[0] == "resolve":
        vendor_id = argv[1]
        style_id = argv[2] if len(argv) >= 3 else ""
        hour_mode = argv[3] if len(argv) >= 4 else "auto"
        try:
            manual_hour = int(argv[4]) if len(argv) >= 5 else 12
        except ValueError:
            manual_hour = 12
        print(json.dumps(resolve_vendor(vendor_id, style_id, hour_mode, manual_hour), ensure_ascii=False))
        return 0

    print("usage: vendors.py list [hour] | resolve <vendor_id> [style_id] [auto|manual|loop] [hour]", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

#!/usr/bin/env python3
"""Safe reader/writer for ~/.config/omarchy/lock.json.

Used by the veil bar widget. Values are validated against an
allowlist before anything is written, and QML calls this with an argument
array (no shell), so no user input is ever interpolated into a command.
"""

import json
import os
import sys
from pathlib import Path

import schema
import vendors as vendor_registry
from schema import DEFAULTS, VALIDATORS, as_font_family, as_slug_or_empty, as_widgets


def config_path() -> Path:
    root = os.environ.get("XDG_CONFIG_HOME") or str(Path.home() / ".config")
    return Path(root) / "omarchy" / "lock.json"


def read_config(path: Path) -> dict:
    try:
        text = path.read_text(encoding="utf-8")
    except FileNotFoundError:
        return {}
    try:
        data = json.loads(text)
    except (ValueError, TypeError):
        return {}
    return data if isinstance(data, dict) else {}


def write_config(path: Path, data: dict) -> None:
    # Atomic write: serialize to a sibling temp file, fsync, then os.replace
    # into place, so a crash mid-write cannot leave truncated JSON while still
    # triggering Quickshell's FileView watch on fileChanged.
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp." + str(os.getpid()))
    try:
        with tmp.open("w", encoding="utf-8") as handle:
            json.dump(data, handle, ensure_ascii=False, indent=2)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(tmp, path)
    except BaseException:
        try:
            tmp.unlink()
        except OSError:
            pass
        raise


# Validators live in schema.py so lockctl.py and vendors.py share one source of truth.


def merge(base: dict, override: dict) -> dict:
    result = dict(base)
    for key, value in override.items():
        if isinstance(value, dict) and isinstance(result.get(key), dict):
            result[key] = merge(result[key], value)
        else:
            result[key] = value
    return result


DEFAULT_WIDGETS = [
    {"id": "clock", "type": "clock", "zone": "bottom-center", "style": "text",
     "order": 0, "enabled": True, "size": "hero"},
    {"id": "date", "type": "date", "zone": "bottom-center", "style": "text",
     "order": 1, "enabled": True},
    {"id": "weather", "type": "weather", "zone": "bottom-center", "style": "text",
     "order": 2, "enabled": True},
]


def effective_config(data: dict, saved: dict) -> dict:
    """The config as the lock sees it."""
    merged = merge(DEFAULTS, saved or {})
    merged = merge(merged, data or {})
    if not isinstance(merged.get("widgets"), list):
        merged["widgets"] = json.loads(json.dumps(DEFAULT_WIDGETS))
    return merged


def apply_vendor(argv) -> int:
    if len(argv) < 2:
        print("usage: lockctl.py apply-vendor <vendor_id> <style_id>", file=sys.stderr)
        return 2
    vendor_id = as_slug_or_empty(argv[0])
    style_id = as_slug_or_empty(argv[1])
    if not vendor_id:
        print("missing vendor id", file=sys.stderr)
        return 2

    resolved = vendor_registry.resolve_vendor(vendor_id, style_id)
    if not resolved.get("ok"):
        print(resolved.get("error", "unknown vendor"), file=sys.stderr)
        return 2

    path = config_path()
    saved = read_config(path)
    data = merge(DEFAULTS, saved)
    vendor_cfg = dict(data.get("vendor") or {})
    vendor_cfg["enabled"] = True
    vendor_cfg["id"] = resolved["vendorId"]
    vendor_cfg["style"] = resolved["styleId"]
    data["vendor"] = vendor_cfg

    customizations = resolved.get("customizations") or {}
    if "widgets" in customizations:
        data["widgets"] = as_widgets(customizations["widgets"])
    if isinstance(customizations.get("password"), dict):
        # Start from defaults so omitted style keys do not leak from a prior preset.
        pw_group = dict(DEFAULTS["password"])
        for field, raw_val in customizations["password"].items():
            validator = VALIDATORS.get(f"password.{field}")
            if validator is not None:
                pw_group[field] = validator(raw_val)
        data["password"] = pw_group
    if isinstance(customizations.get("user"), dict):
        # Preserve the user's identity (avatar/name) while resetting visual styling keys.
        prev_user = dict(data.get("user") or {})
        user_group = dict(DEFAULTS["user"])
        for ident_field in schema.USER_IDENTITY_FIELDS:
            if ident_field in prev_user:
                user_group[ident_field] = prev_user[ident_field]
        for field, raw_val in customizations["user"].items():
            validator = VALIDATORS.get(f"user.{field}")
            if validator is not None:
                user_group[field] = validator(raw_val)
        data["user"] = user_group
    if isinstance(customizations.get("appearance"), dict):
        app = customizations["appearance"]
        bg_group = dict(data.get("background") or {})
        anim_group = dict(data.get("animations") or {})
        for field in schema.APPEARANCE_BG_FIELDS:
            bg_group[field] = DEFAULTS["background"][field]
            if field in app:
                validator = VALIDATORS.get(f"background.{field}")
                if validator is not None:
                    bg_group[field] = validator(app[field])
        for field in schema.APPEARANCE_ANIM_FIELDS:
            anim_group[field] = DEFAULTS["animations"][field]
            if field in app:
                validator = VALIDATORS.get(f"animations.{field}")
                if validator is not None:
                    anim_group[field] = validator(app[field])
        data["fontFamily"] = as_font_family(app["fontFamily"]) if "fontFamily" in app else DEFAULTS["fontFamily"]
        data["background"] = bg_group
        data["animations"] = anim_group

    try:
        write_config(path, data)
    except OSError as error:
        print(f"could not write config: {error}", file=sys.stderr)
        return 1

    print("ok")
    return 0


def main(argv) -> int:
    path = config_path()
    if len(argv) == 1 and argv[0] == "get":
        saved = read_config(path)
        print(json.dumps(effective_config(saved, saved), ensure_ascii=False))
        return 0

    if len(argv) >= 1 and argv[0] == "apply-vendor":
        try:
            return apply_vendor(argv[1:])
        except (ValueError, TypeError) as error:
            print(f"invalid vendor customization: {error}", file=sys.stderr)
            return 2

    if len(argv) != 3 or argv[0] != "set":
        print("usage: lockctl.py get | set <dotted.key> <json-value> | apply-vendor <vendor> <style>", file=sys.stderr)
        return 2

    key, raw = argv[1], argv[2]
    validator = VALIDATORS.get(key)
    if validator is None:
        print(f"unknown key: {key}", file=sys.stderr)
        return 2

    try:
        value = validator(json.loads(raw))
    except (ValueError, TypeError) as error:
        print(f"invalid value for {key}: {error}", file=sys.stderr)
        return 2

    saved = read_config(path)
    was_vendor_enabled = bool((saved.get("vendor") or {}).get("enabled", False))
    data = merge(DEFAULTS, saved)
    section, _, field = key.partition(".")
    if value is None:
        # Only the widgets override uses None, to hand control back to the
        # default widgets.
        if field:
            group = dict(data.get(section) or {})
            group.pop(field, None)
            data[section] = group
        else:
            data.pop(section, None)
    elif field:
        group = dict(data.get(section) or {})
        group[field] = value
        data[section] = group
    else:
        data[section] = value

    # Returning from Vendor mode to Theme mode restores default login styling so
    # vendor-specific password, user, and font settings do not leak into theme mode.
    if key == "vendor.enabled" and value is False and was_vendor_enabled:
        data["password"] = dict(DEFAULTS["password"])
        data["user"] = dict(DEFAULTS["user"])
        data["fontFamily"] = DEFAULTS["fontFamily"]

    try:
        write_config(path, data)
    except OSError as error:
        print(f"could not write config: {error}", file=sys.stderr)
        return 1

    print("ok")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

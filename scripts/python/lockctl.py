#!/usr/bin/env python3
"""Safe reader/writer for ~/.config/omarchy/lock.json.

Used by the veil bar widget. Values are validated against an
allowlist before anything is written, and QML calls this with an argument
array (no shell), so no user input is ever interpolated into a command.
"""

import json
import os
import re
import sys
from pathlib import Path

import vendors as vendor_registry

DEFAULTS = {
    "enabled": True,
    "fontFamily": "",
    "background": {
        "source": "theme",
        "theme": "",
        "videoKind": "intro",
        "videoIndex": 0,
        "videoPath": "",
        "imagePath": "",
        "blur": 0,
        "dim": 0.35,
        "scrim": True,
        "animation": "glint",
    },
    "password": {
        "style": "outline",
        "width": 381,
        "height": 67,
        "radius": -1,
        "borderWidth": 3,
        "padding": 18,
        "background": "",
        "borderColor": "",
        "textColor": "",
        "placeholderColor": "",
        "fontScale": 1.0,
    },
    "animations": {"enabled": True, "glint": True, "fade": 220},
    "clock": {"seconds": False},
    "display": {"blankAfterSeconds": 180, "blankCustom": False},
    "currency": {"from": "USD", "to": "BRL"},
    "vendor": {
        "enabled": False,
        "id": "dynamic-wallpaper",
        "style": "firewatch",
        "hourMode": "auto",
        "manualHour": 12,
        "loopInterval": 0.5,
    },
    "user": {
        "enabled": False,
        "showAvatar": True,
        "showName": True,
        "nameMode": "auto",
        "customName": "",
        "avatarPath": "",
        "layout": "above",
        "avatarShape": "circle",
        "avatarSize": 88,
        "borderWidth": 2,
        "borderColor": "",
        "background": "",
        "textColor": "",
        "fontScale": 1.0,
        "spacing": 16,
    },
}

# No pre-configured "models". The user picks the background and widgets.
SOURCES = {"theme", "video"}
PASSWORD_STYLES = {
    "outline", "filled", "underline", "minimal", "pill", "glass",
    "windows", "win10", "win7", "win98",
    "macos", "gnome", "kde", "cinnamon", "unity", "xfce", "deepin",
}
USER_LAYOUTS = {
    "above", "card", "compact",
    "windows", "win10", "win7", "win98",
    "macos", "gnome", "kde", "cinnamon", "unity", "xfce", "deepin",
}
USER_AVATAR_SHAPES = {"circle", "rounded", "square"}
USER_NAME_MODES = {"auto", "username", "custom"}
VIDEO_KINDS = {"intro", "loop", "file"}
ANIMATIONS = {"glint", "none"}
WIDGET_TYPES = {
    "clock", "date", "weather", "cpu", "memory", "disk", "battery",
    "currency", "notifications", "uptime", "ip", "hostname", "load",
    "diskFree", "memoryUsed", "network",
}
ZONES = {
    "top-left", "top-center", "top-right", "left", "right",
    "bottom-left", "bottom-center", "bottom-right", "belly",
}
STYLES = {"text", "card", "gauge", "pie", "bar", "bars", "sparkline"}
WIDGET_FORMATS_BY_TYPE = {
    "clock": {"24h", "24h-sec", "12h", "12h-sec", "12h-compact"},
    "date": {"short", "medium", "full", "day-month", "numeric", "numeric-short", "iso", "weekday"},
    "weather": {"full", "compact", "temp", "place-temp"},
    "cpu": {"label", "percent", "decimal", "cores"},
    "memory": {"label", "percent", "used-percent", "full"},
    "memoryUsed": {"ratio", "used", "free", "full"},
    "disk": {"label", "percent", "used-free"},
    "diskFree": {"label", "compact", "full"},
    "battery": {"label", "percent", "status"},
    "currency": {"full", "pair", "value", "inverse"},
    "notifications": {"full", "short", "count", "hide-zero"},
    "uptime": {"short", "compact", "detailed"},
    "ip": {"full", "label", "masked"},
    "hostname": {"short", "upper", "user-host"},
    "load": {"1m", "value", "1m-5m-15m", "percent"},
    "network": {"both", "compact", "down", "up", "total"},
}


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
    # In-place write (like omarchy-weather-location): the shell's FileView
    # follows this file and hot reloads the lock on every change.
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8") as handle:
        json.dump(data, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
        handle.flush()


def as_bool(value):
    if isinstance(value, bool):
        return value
    raise ValueError("expected a boolean")


def as_int(value, low=0, high=86400):
    if isinstance(value, bool) or not isinstance(value, int):
        raise ValueError("expected an integer")
    if value < low or value > high:
        raise ValueError(f"expected an integer between {low} and {high}")
    return value


def as_float(value, low=0.0, high=1.0):
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise ValueError("expected a number")
    number = float(value)
    if number < low or number > high:
        raise ValueError(f"expected a number between {low} and {high}")
    return round(number, 3)


def as_enum(value, allowed):
    if not isinstance(value, str) or value not in allowed:
        raise ValueError("unsupported value")
    return value


def as_code(value):
    if not isinstance(value, str) or not (2 <= len(value) <= 8) or not value.isalnum():
        raise ValueError("expected a 2-8 character currency or crypto ticker")
    return value.upper()


def as_path(value):
    if not isinstance(value, str) or len(value) > 512:
        raise ValueError("expected a path")
    if value and not value.startswith("/"):
        raise ValueError("use an absolute path")
    # A path can never span lines; a stray newline means a malformed value
    # (e.g. a pasted list) that would otherwise poison the lock background.
    if any(c in value for c in ("\n", "\r", "\0")):
        raise ValueError("path must not contain newlines")
    return value


def as_color(value):
    if not isinstance(value, str) or not value.startswith("#"):
        raise ValueError("expected a #RRGGBB color")
    digits = value[1:]
    if len(digits) not in (3, 6, 8) or any(c not in "0123456789abcdefABCDEF" for c in digits):
        raise ValueError("expected a #RRGGBB color")
    return value


def as_color_or_empty(value):
    # "" = follow the theme; otherwise a #RGB/#RRGGBB/#AARRGGBB color.
    if value == "":
        return ""
    return as_color(value)


def as_widgets(value):
    # None removes the override, so the default widgets take over again.
    if value is None:
        return None
    if not isinstance(value, list) or len(value) > 32:
        raise ValueError("expected a list of at most 32 widgets")

    result = []
    seen = set()
    for item in value:
        if not isinstance(item, dict):
            raise ValueError("each widget must be an object")
        widget_type = as_enum(item.get("type"), WIDGET_TYPES)

        widget_id = item.get("id", widget_type)
        if not isinstance(widget_id, str) or not WIDGET_ID_RE.match(widget_id):
            raise ValueError("invalid widget id")
        if widget_id in seen:
            raise ValueError(f"duplicate widget id: {widget_id}")
        seen.add(widget_id)

        entry = {
            "id": widget_id,
            "type": widget_type,
            "zone": as_enum(item.get("zone", "bottom-center"), ZONES),
            "style": as_enum(item.get("style", "text"), STYLES),
            "order": as_int(item.get("order", 0), 0, 99),
            "enabled": as_bool(item.get("enabled", True)),
        }
        if "size" in item:
            if not isinstance(item["size"], str) or len(item["size"]) > 16:
                raise ValueError("invalid widget size")
            entry["size"] = item["size"]
        if "color" in item:
            color = as_color_or_empty(item["color"])
            if color:
                entry["color"] = color
        if "fontPx" in item:
            entry["fontPx"] = as_int(item["fontPx"], 1, 500)
        if "fontWeight" in item and item["fontWeight"]:
            entry["fontWeight"] = as_enum(item["fontWeight"], FONT_WEIGHTS)
        if "format" in item and item["format"]:
            allowed_formats = WIDGET_FORMATS_BY_TYPE.get(widget_type, set())
            entry["format"] = as_enum(item["format"], allowed_formats)
        if "label" in item and item["label"] is not None:
            label = as_plain_label(item["label"], 32)
            if label:
                entry["label"] = label
        if "city" in item and item["city"] is not None:
            if not isinstance(item["city"], str) or len(item["city"]) > 64:
                raise ValueError("invalid widget city")
            if any(c in item["city"] for c in ("\n", "\r", "\0", "`", "$", ";", "&", "|", "<", ">", "?", "#", "/", "\\")):
                raise ValueError("invalid characters in widget city")
            city = item["city"].strip()
            if city:
                entry["city"] = city
        if "from" in item and item["from"]:
            entry["from"] = as_code(item["from"])
        if "to" in item and item["to"]:
            entry["to"] = as_code(item["to"])
        if "tzOffset" in item and item["tzOffset"] is not None and item["tzOffset"] != "":
            try:
                offset = float(item["tzOffset"])
            except (TypeError, ValueError):
                raise ValueError("invalid timezone offset")
            if not (-12.0 <= offset <= 14.0):
                raise ValueError("timezone offset out of range")
            entry["tzOffset"] = round(offset * 4) / 4
        result.append(entry)
    return result


VALIDATORS = {
    "enabled": as_bool,
    "fontFamily": lambda v: as_font_family(v),
    "background.source": lambda v: as_enum(v, SOURCES),
    "background.theme": lambda v: as_slug_or_empty(v),
    "background.videoKind": lambda v: as_enum(v, VIDEO_KINDS),
    "background.videoIndex": lambda v: as_int(v, 0, 99),
    "background.videoPath": as_path,
    "background.imagePath": as_path,
    "background.blur": lambda v: as_float(v),
    "background.dim": lambda v: as_float(v),
    "background.scrim": as_bool,
    "background.animation": lambda v: as_enum(v, ANIMATIONS),
    # Password input box.
    "password.style": lambda v: as_enum(v, PASSWORD_STYLES),
    "password.width": lambda v: as_int(v, 200, 1200),
    "password.height": lambda v: as_int(v, 32, 200),
    "password.radius": lambda v: as_int(v, -1, 200),
    "password.borderWidth": lambda v: as_int(v, -1, 12),
    "password.padding": lambda v: as_int(v, 0, 60),
    "password.background": as_color_or_empty,
    "password.borderColor": as_color_or_empty,
    "password.textColor": as_color_or_empty,
    "password.placeholderColor": as_color_or_empty,
    "password.fontScale": lambda v: as_float(v, 0.5, 2.0),
    "animations.enabled": as_bool,
    "animations.glint": as_bool,
    "animations.fade": lambda v: as_int(v, 0, 2000),
    "clock.seconds": as_bool,
    "display.blankAfterSeconds": lambda v: as_int(v, 0, 86400),
    "display.blankCustom": as_bool,
    "currency.from": as_code,
    "currency.to": as_code,
    "vendor.enabled": as_bool,
    "vendor.id": lambda v: as_slug_or_empty(v),
    "vendor.style": lambda v: as_slug_or_empty(v),
    "vendor.hourMode": lambda v: as_enum(v, {"auto", "manual", "loop"}),
    "vendor.manualHour": lambda v: as_int(v, 0, 23),
    "vendor.loopInterval": lambda v: as_float(v, 0.1, 60.0),
    "user.enabled": as_bool,
    "user.showAvatar": as_bool,
    "user.showName": as_bool,
    "user.nameMode": lambda v: as_enum(v, USER_NAME_MODES),
    "user.customName": lambda v: as_plain_label(v),
    "user.avatarPath": as_path,
    "user.layout": lambda v: as_enum(v, USER_LAYOUTS),
    "user.avatarShape": lambda v: as_enum(v, USER_AVATAR_SHAPES),
    "user.avatarSize": lambda v: as_int(v, 24, 180),
    "user.borderWidth": lambda v: as_int(v, 0, 8),
    "user.borderColor": as_color_or_empty,
    "user.background": as_color_or_empty,
    "user.textColor": as_color_or_empty,
    "user.fontScale": lambda v: as_float(v, 0.6, 2.0),
    "user.spacing": lambda v: as_int(v, 4, 64),
    "widgets": as_widgets,
}


SLUG_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$")
FONT_WEIGHTS = {"light", "normal", "medium", "semibold", "bold"}
FONT_FAMILY_RE = re.compile(r"^[A-Za-z0-9 ._+-]{0,64}$")
WIDGET_ID_RE = re.compile(r"^[A-Za-z0-9._:-]{1,64}$")


def as_font_family(value):
    if not isinstance(value, str):
        raise ValueError("expected a font family string")
    cleaned = value.strip()
    if cleaned and not FONT_FAMILY_RE.match(cleaned):
        raise ValueError("invalid font family")
    return cleaned


def as_plain_label(value, max_len=64):
    if not isinstance(value, str) or len(value) > max_len:
        raise ValueError(f"expected a label of at most {max_len} characters")
    if any(c in value for c in ("\n", "\r", "\0")):
        raise ValueError("label must not contain newlines")
    return value.strip()


def as_slug_or_empty(value):
    if not isinstance(value, str):
        raise ValueError("expected a string identifier")
    if value == "":
        return ""
    if ".." in value or not SLUG_RE.match(value):
        raise ValueError("invalid identifier")
    return value


def merge(base: dict, override: dict) -> dict:
    result = dict(base)
    for key, value in override.items():
        if isinstance(value, dict) and isinstance(result.get(key), dict):
            result[key] = merge(result[key], value)
        else:
            result[key] = value
    return result


def effective_config(data: dict, saved: dict) -> dict:
    """The config as the lock sees it."""
    return merge(DEFAULTS, data)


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
        pw_group = dict(data.get("password") or {})
        for field, raw_val in customizations["password"].items():
            validator = VALIDATORS.get(f"password.{field}")
            if validator is not None:
                pw_group[field] = validator(raw_val)
        data["password"] = pw_group
    if isinstance(customizations.get("user"), dict):
        user_group = dict(data.get("user") or {})
        for field, raw_val in customizations["user"].items():
            validator = VALIDATORS.get(f"user.{field}")
            if validator is not None:
                user_group[field] = validator(raw_val)
        data["user"] = user_group
    if isinstance(customizations.get("appearance"), dict):
        app = customizations["appearance"]
        bg_group = dict(data.get("background") or {})
        anim_group = dict(data.get("animations") or {})
        for field in ("blur", "dim", "scrim", "animation"):
            if field in app:
                validator = VALIDATORS.get(f"background.{field}")
                if validator is not None:
                    bg_group[field] = validator(app[field])
        for field in ("enabled", "glint", "fade"):
            if field in app:
                validator = VALIDATORS.get(f"animations.{field}")
                if validator is not None:
                    anim_group[field] = validator(app[field])
        if "fontFamily" in app:
            data["fontFamily"] = as_font_family(app["fontFamily"])
        else:
            data["fontFamily"] = ""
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

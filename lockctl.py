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

DEFAULTS = {
    "model": "minimal",
    "background": {
        "source": "theme",
        "videoKind": "intro",
        "videoIndex": 0,
        "videoPath": "",
        "imagePath": "",
        "blur": 0,
        "dim": 0.35,
        "scrim": True,
        "animation": "glint",
        "qylockArt": False,
    },
    "animations": {"enabled": True, "glint": True, "fade": 220},
    "clock": {"seconds": False},
    "display": {"blankAfterSeconds": 180, "blankCustom": False},
    "currency": {"from": "USD", "to": "BRL"},
}

MODELS = {
    "minimal",
    "classic",
    "dashboard",
    "cinema",
    "status",
    "qy-material-you",
    "qy-girl-pillow",
    "qy-women-umbrella",
    "qy-man-bicycle",
    "qy-field",
    "qy-nothing",
    "qy-nier-automata",
    "qy-windows7",
}
SOURCES = {"theme", "video"}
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
STYLES = {"text", "card", "gauge", "pie", "bar", "sparkline"}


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
    if not isinstance(value, str) or len(value) != 3 or not value.isalpha():
        raise ValueError("expected a 3-letter currency code")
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


def as_widgets(value):
    # None removes the override, so the active model's preset takes over again.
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
        if widget_type in seen:
            raise ValueError(f"duplicate widget: {widget_type}")
        seen.add(widget_type)

        widget_id = item.get("id", widget_type)
        if not isinstance(widget_id, str) or not widget_id or len(widget_id) > 64:
            raise ValueError("invalid widget id")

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
            entry["color"] = as_color(item["color"])
        if "fontPx" in item:
            entry["fontPx"] = as_int(item["fontPx"], 1, 500)
        result.append(entry)
    return result


VALIDATORS = {
    "model": lambda v: as_enum(v, MODELS),
    "background.source": lambda v: as_enum(v, SOURCES),
    "background.videoKind": lambda v: as_enum(v, VIDEO_KINDS),
    "background.videoIndex": lambda v: as_int(v, 0, 99),
    "background.videoPath": as_path,
    "background.imagePath": as_path,
    "background.blur": lambda v: as_float(v),
    "background.dim": lambda v: as_float(v),
    "background.scrim": as_bool,
    "background.animation": lambda v: as_enum(v, ANIMATIONS),
    "background.qylockArt": as_bool,
    "animations.enabled": as_bool,
    "animations.glint": as_bool,
    "animations.fade": lambda v: as_int(v, 0, 2000),
    "clock.seconds": as_bool,
    "display.blankAfterSeconds": lambda v: as_int(v, 0, 86400),
    "display.blankCustom": as_bool,
    "currency.from": as_code,
    "currency.to": as_code,
    "widgets": as_widgets,
}


def merge(base: dict, override: dict) -> dict:
    result = dict(base)
    for key, value in override.items():
        if isinstance(value, dict) and isinstance(result.get(key), dict):
            result[key] = merge(result[key], value)
        else:
            result[key] = value
    return result


def is_qylock_model(model) -> bool:
    return isinstance(model, str) and model.startswith("qy-")


def effective_config(data: dict, saved: dict) -> dict:
    """The config as the lock sees it, including the qylock artwork default."""
    result = merge(DEFAULTS, data)
    saved_background = saved.get("background") if isinstance(saved, dict) else None
    explicitly_set = isinstance(saved_background, dict) and "qylockArt" in saved_background
    if is_qylock_model(result.get("model")) and not explicitly_set:
        background = dict(result.get("background") or {})
        background["qylockArt"] = True
        result["background"] = background
    return result


def main(argv) -> int:
    path = config_path()
    if len(argv) == 1 and argv[0] == "get":
        saved = read_config(path)
        print(json.dumps(effective_config(saved, saved), ensure_ascii=False))
        return 0

    if len(argv) != 3 or argv[0] != "set":
        print("usage: lockctl.py get | set <dotted.key> <json-value>", file=sys.stderr)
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
    data = merge(DEFAULTS, saved)
    section, _, field = key.partition(".")
    if value is None:
        # Only the widgets override uses None, to hand control back to the
        # active model's preset.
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

    # Picking a qylock model turns its artwork on; leaving for a normal model
    # turns it off. An explicit background.qylockArt write still wins.
    if key == "model":
        background = dict(data.get("background") or {})
        background["qylockArt"] = is_qylock_model(value)
        data["background"] = background

    try:
        write_config(path, data)
    except OSError as error:
        print(f"could not write config: {error}", file=sys.stderr)
        return 1

    print("ok")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

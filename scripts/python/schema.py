"""Shared configuration defaults and validators for Veil lock.json and vendor manifests."""

import re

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
        "loopTransition": "fade",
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
USER_IDENTITY_FIELDS = ("showAvatar", "showName", "nameMode", "customName", "avatarPath")
APPEARANCE_BG_FIELDS = ("blur", "dim", "scrim", "animation")
APPEARANCE_ANIM_FIELDS = ("enabled", "glint", "fade")
VIDEO_KINDS = {"intro", "loop", "file"}
ANIMATIONS = {"glint", "none"}
LOOP_TRANSITIONS = {"fade", "zoom", "slide-left", "slide-up", "none"}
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

SLUG_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$")
FONT_WEIGHTS = {"light", "normal", "medium", "semibold", "bold"}
FONT_FAMILY_RE = re.compile(r"^[A-Za-z0-9 ._+-]{0,64}$")
WIDGET_ID_RE = re.compile(r"^[A-Za-z0-9._:-]{1,64}$")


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
    if value == "":
        return ""
    return as_color(value)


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


def as_widgets(value):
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
    "fontFamily": as_font_family,
    "background.source": lambda v: as_enum(v, SOURCES),
    "background.theme": as_slug_or_empty,
    "background.videoKind": lambda v: as_enum(v, VIDEO_KINDS),
    "background.videoIndex": lambda v: as_int(v, 0, 99),
    "background.videoPath": as_path,
    "background.imagePath": as_path,
    "background.blur": lambda v: as_float(v),
    "background.dim": lambda v: as_float(v),
    "background.scrim": as_bool,
    "background.animation": lambda v: as_enum(v, ANIMATIONS),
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
    "vendor.id": as_slug_or_empty,
    "vendor.style": as_slug_or_empty,
    "vendor.hourMode": lambda v: as_enum(v, {"auto", "manual", "loop"}),
    "vendor.manualHour": lambda v: as_int(v, 0, 23),
    "vendor.loopInterval": lambda v: as_float(v, 0.1, 60.0),
    "vendor.loopTransition": lambda v: as_enum(v, LOOP_TRANSITIONS),
    "user.enabled": as_bool,
    "user.showAvatar": as_bool,
    "user.showName": as_bool,
    "user.nameMode": lambda v: as_enum(v, USER_NAME_MODES),
    "user.customName": as_plain_label,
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


def sanitize_group(raw: dict, prefix: str) -> dict:
    out = {}
    for field, raw_val in raw.items():
        validator = VALIDATORS.get(f"{prefix}.{field}")
        if validator is None:
            continue
        try:
            out[field] = validator(raw_val)
        except (ValueError, TypeError):
            continue
    return out


def sanitize_vendor_customizations(item: dict) -> dict:
    """Validate and normalize vendor style customizations during discovery."""
    customizations = {}
    if isinstance(item.get("widgets"), list):
        try:
            validated_widgets = as_widgets(item["widgets"])
            if validated_widgets is not None:
                customizations["widgets"] = validated_widgets
        except (ValueError, TypeError):
            pass

    if isinstance(item.get("password"), dict):
        pw = sanitize_group(item["password"], "password")
        if pw:
            customizations["password"] = pw

    if isinstance(item.get("user"), dict):
        usr = sanitize_group(item["user"], "user")
        if usr:
            customizations["user"] = usr

    if isinstance(item.get("appearance"), dict):
        app_raw = item["appearance"]
        app = {}
        for field in APPEARANCE_BG_FIELDS:
            if field in app_raw:
                try:
                    app[field] = VALIDATORS[f"background.{field}"](app_raw[field])
                except (ValueError, TypeError):
                    pass
        for field in APPEARANCE_ANIM_FIELDS:
            if field in app_raw:
                try:
                    app[field] = VALIDATORS[f"animations.{field}"](app_raw[field])
                except (ValueError, TypeError):
                    pass
        if "fontFamily" in app_raw:
            try:
                app["fontFamily"] = as_font_family(app_raw["fontFamily"])
            except (ValueError, TypeError):
                pass
        if app:
            customizations["appearance"] = app

    return customizations

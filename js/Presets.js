// Deep-merge helpers and the default widget set for the user's lock screen.
// Kept as a plain JS file so QML can read it without a build step.
//
// There are no pre-configured "models". The user chooses the theme background
// (image or intro/loop/file video) and defines exactly which widgets appear.

function isObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value)
}

function clone(value) {
  if (Array.isArray(value)) return value.slice()
  if (isObject(value)) return merge({}, value)
  return value
}

function merge(base, override) {
  var result = {}
  var key

  for (key in base) {
    if (base.hasOwnProperty(key)) result[key] = clone(base[key])
  }
  for (key in override) {
    if (!override.hasOwnProperty(key)) continue
    if (isObject(result[key]) && isObject(override[key])) result[key] = merge(result[key], override[key])
    else result[key] = clone(override[key])
  }
  return result
}

function widget(id, type, zone, style, order, extra) {
  var item = { id: id, type: type, zone: zone, style: style || "text", order: order || 0, enabled: true }
  if (extra) {
    for (var key in extra) {
      if (extra.hasOwnProperty(key)) item[key] = extra[key]
    }
  }
  return item
}

// Default starting set. An explicit `widgets` array in lock.json always wins;
// this is only the fallback when no `widgets` are configured.
function defaultWidgets() {
  return [
    widget("clock", "clock", "bottom-center", "text", 0, { size: "hero" }),
    widget("date", "date", "bottom-center", "text", 1),
    widget("weather", "weather", "bottom-center", "text", 2)
  ]
}

function defaultConfig() {
  return {
    enabled: true,
    fontFamily: "",
    background: {
      // "theme" = still image (optionally `imagePath`); "video" = intro/loop/file.
      source: "theme",
      // Installed theme folder slug ("" = active system theme).
      theme: "",
      // `imagePath` customizes which theme image is used on the lock screen;
      // "" uses the active theme's current background.
      imagePath: "",
      // Video background.
      videoKind: "intro",        // intro | loop | file
      videoIndex: 0,
      videoPath: "",
      // Visual treatment.
      blur: 0,
      dim: 0.35,
      scrim: true,
      animation: "glint"         // glint | none
    },
    // Password input box. `style` selects a variant; the rest customizes it.
    password: {
      style: "outline",          // outline | filled | underline | minimal | pill | glass
      width: 381,
      height: 67,
      radius: -1,                // -1 = follow theme (Style.cornerRadius)
      borderWidth: 3,            // -1 = style default
      padding: 18,
      background: "",            // "" = theme; otherwise #RGB/#RRGGBB/#AARRGGBB
      borderColor: "",           // "" = theme; otherwise color
      textColor: "",             // "" = theme
      placeholderColor: "",      // "" = theme
      fontScale: 1.0
    },
    animations: {
      enabled: true,
      glint: true,
      fade: 220
    },
    clock: {
      seconds: false
    },
    display: {
      // Seconds of idle on the lock before display/keyboard backlight off.
      // 0 keeps the display lit indefinitely.
      blankAfterSeconds: 180,
      blankCustom: false
    },
    currency: {
      from: "USD",
      to: "BRL"
    },
    vendor: {
      enabled: false,
      id: "dynamic-wallpaper",
      style: "firewatch",
      hourMode: "auto",
      manualHour: 12,
      loopInterval: 0.5,
      loopTransition: "fade"
    },
    user: {
      enabled: false,
      showAvatar: true,
      showName: true,
      nameMode: "auto",          // auto | username | custom
      customName: "",
      avatarPath: "",            // "" = ~/.face / AccountsService / monogram
      layout: "above",           // above | card | compact
      avatarShape: "circle",     // circle | rounded | square
      avatarSize: 88,
      borderWidth: 2,
      borderColor: "",           // "" = theme
      background: "",            // "" = theme
      textColor: "",             // "" = theme
      fontScale: 1.0,
      spacing: 16
    },
    widgets: defaultWidgets()
  }
}

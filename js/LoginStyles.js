// Shared password-box style tokens and OS-inspired login presets used by
// both LockView.qml and LoginTab.qml so previews match the lock screen.

function passwordStyles() {
  return ["outline", "filled", "underline", "minimal", "pill", "glass"]
}

function userLayouts() {
  return ["above", "card", "compact"]
}

function clampNum(val, fallback, lo, hi) {
  var n = Number(val)
  if (!isFinite(n)) return fallback
  return Math.max(lo, Math.min(hi, n))
}

function clampInt(val, fallback, lo, hi) {
  return Math.round(clampNum(val, fallback, lo, hi))
}

function defaultBorderWidth(style) {
  switch (style) {
    case "minimal": return 0
    case "underline": return 2
    case "filled": return 0
    case "glass": return 1
    case "windows": return 2
    case "win10": return 2
    case "win7": return 1
    case "win98": return 2
    case "macos": return 1
    case "gnome": return 2
    case "kde": return 1
    case "cinnamon": return 2
    case "unity": return 2
    case "xfce": return 1
    case "deepin": return 1
    default: return 3
  }
}

function resolvePasswordSpec(pwCfg, themeColors, themeCornerRadius, errorState, forceMaxHeight) {
  var cfg = pwCfg || {}
  var style = String(cfg.style || "outline")
  var width = clampInt(cfg.width, 381, 200, 1200)
  var height = clampInt(cfg.height, 67, 32, 200)
  if (forceMaxHeight && forceMaxHeight > 0) height = Math.min(height, forceMaxHeight)

  var rawBorderW = cfg.borderWidth
  var borderWidth = (rawBorderW !== undefined && rawBorderW !== null && isFinite(Number(rawBorderW)) && Number(rawBorderW) >= 0)
    ? Math.max(0, Math.min(12, Math.round(Number(rawBorderW))))
    : defaultBorderWidth(style)

  var rawRadius = cfg.radius
  var radius = themeCornerRadius
  if (rawRadius !== undefined && rawRadius !== null && isFinite(Number(rawRadius)) && Number(rawRadius) >= 0) {
    radius = Number(rawRadius)
  } else {
    switch (style) {
      case "pill":
      case "macos":
      case "deepin":
        radius = Math.round(height / 2)
        break
      case "windows":
      case "unity":
      case "xfce":
        radius = 6
        break
      case "win10":
        radius = 2
        break
      case "win7":
      case "kde":
        radius = 4
        break
      case "win98":
        radius = 0
        break
      case "cinnamon":
        radius = 8
        break
      case "gnome":
        radius = 12
        break
      default:
        radius = themeCornerRadius
    }
  }

  var padding = clampInt(cfg.padding, 18, 0, 60)
  var fontScale = clampNum(cfg.fontScale, 1.0, 0.5, 2.0)

  var bgCustom = String(cfg.background || "")
  var borderCustom = String(cfg.borderColor || "")
  var textCustom = String(cfg.textColor || "")
  var placeholderCustom = String(cfg.placeholderColor || "")

  var bg = themeColors.background
  if (bgCustom.length > 0) {
    bg = bgCustom
  } else {
    switch (style) {
      case "glass":
        bg = Qt.rgba(themeColors.background.r, themeColors.background.g, themeColors.background.b, Math.max(0.0, themeColors.background.a * 0.6))
        break
      case "minimal":
      case "underline":
        bg = "transparent"
        break
      case "windows":
        bg = "#cc1f242d"
        break
      case "win10":
        bg = "#991a1a1a"
        break
      case "win7":
        bg = "#f2ffffff"
        break
      case "win98":
        bg = "#ffffff"
        break
      case "macos":
        bg = "#59ffffff"
        break
      case "gnome":
        bg = "#d93d3f44"
        break
      case "kde":
        bg = "#f7ffffff"
        break
      case "cinnamon":
        bg = "#44000000"
        break
      case "unity":
        bg = "#55180010"
        break
      case "xfce":
        bg = "#ffffff"
        break
      case "deepin":
        bg = "#889197"
        break
      default:
        bg = themeColors.background
    }
  }

  var borderColor = themeColors.borderActive
  if (errorState) {
    borderColor = borderCustom.length > 0 ? borderCustom : themeColors.borderError
  } else if (borderCustom.length > 0) {
    borderColor = borderCustom
  } else {
    switch (style) {
      case "windows":
        borderColor = "#60cdff"
        break
      case "win10":
        borderColor = "#99ffffff"
        break
      case "win7":
        borderColor = "#7eb4ea"
        break
      case "win98":
        borderColor = "#808080"
        break
      case "macos":
        borderColor = "#59ffffff"
        break
      case "gnome":
        borderColor = "#3584e4"
        break
      case "kde":
        borderColor = "#3daee9"
        break
      case "cinnamon":
        borderColor = "#87cf3e"
        break
      case "unity":
        borderColor = "#e95420"
        break
      case "xfce":
        borderColor = "#4a90d9"
        break
      case "deepin":
        borderColor = "#66ffffff"
        break
      default:
        borderColor = themeColors.borderActive
    }
  }

  var textColor = textCustom.length > 0
    ? textCustom
    : (errorState
      ? themeColors.textError
      : ((style === "win7" || style === "win98" || style === "kde" || style === "xfce")
        ? "#1e2226"
        : ((style === "macos" || style === "deepin") ? "#ffffff" : themeColors.text)))

  var placeholderColor = placeholderCustom.length > 0
    ? placeholderCustom
    : ((style === "win7" || style === "win98" || style === "kde" || style === "xfce")
      ? "#7a828a"
      : ((style === "macos" || style === "deepin")
        ? "#d9ffffff"
        : ((style === "windows" || style === "win10" || style === "gnome" || style === "cinnamon" || style === "unity")
          ? "#b8c0cc"
          : themeColors.placeholder)))

  var borderEdges = [borderWidth, borderWidth, borderWidth, borderWidth]
  if (style === "minimal") borderEdges = [0, 0, 0, 0]
  else if (style === "underline") borderEdges = [0, 0, borderWidth > 0 ? borderWidth : 2, 0]
  else if (style === "windows") borderEdges = [1, 1, Math.max(2, borderWidth), 1]
  else if (style === "deepin" && borderWidth <= 0) borderEdges = [0, 0, 0, 0]
  else if (style === "filled" && borderWidth <= 0) borderEdges = [0, 0, 0, 0]

  var showArrow = style === "windows" || style === "win10" || style === "win7" || style === "kde" || style === "macos" || style === "deepin"
  var inputAlign = (
    style === "windows" || style === "win10" || style === "win7" || style === "win98" ||
    style === "gnome" || style === "kde" || style === "cinnamon" || style === "unity" || style === "xfce"
  ) ? "left" : "center"
  var verticalBias = style === "macos" ? 0.25 : 0.0

  return {
    style: style,
    width: width,
    height: height,
    radius: radius,
    borderWidth: borderWidth,
    borderEdges: borderEdges,
    padding: padding,
    fontScale: fontScale,
    background: bg,
    borderColor: borderColor,
    textColor: textColor,
    placeholderColor: placeholderColor,
    showArrow: showArrow,
    inputAlign: inputAlign,
    verticalBias: verticalBias
  }
}

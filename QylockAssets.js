// Original qylock backgrounds bundled with veil. Used only when
// background.qylockArt is enabled; otherwise the active Omarchy theme wins.

function fileFor(model) {
  switch (String(model || "")) {
  case "qy-girl-pillow": return "girl-pillow.png"
  case "qy-women-umbrella": return "women-umbrella.png"
  case "qy-man-bicycle": return "man-bicycle.png"
  case "qy-field": return "field.png"
  case "qy-nothing": return "nothing.gif"
  case "qy-material-you": return "material-you.png"
  case "qy-nier-automata": return "nier-automata.png"
  case "qy-windows7": return "windows7.png"
  default: return ""
  }
}

// Original qylock anchor points, expressed in the upstream 768p coordinate
// space. LockView multiplies every value by screenHeight / 768, so the layout
// keeps the same proportions as the source themes on any display.
//
// ax/ay are anchor modes: left|center|right|percent and top|center|bottom|percent.
// For `percent`, x/y are fractions of the screen (0..1). For the other modes
// x/y are offsets from that edge, in 768p pixels.

function zoneFor(model, zone) {
  switch (String(model || "")) {
  case "qy-material-you":
    switch (zone) {
    case "top-center": return { ax: "center", x: -270, ay: "center", y: -100, w: 360 }
    case "top-right": return { ax: "right", x: 70, ay: "center", y: -130, w: 260 }
    case "bottom-center": return { ax: "center", x: 0, ay: "bottom", y: 60, w: 320 }
    }
    return null
  case "qy-girl-pillow":
    switch (zone) {
    case "top-center": return { ax: "center", x: 0, ay: "top", y: 60, w: 340 }
    case "bottom-center": return { ax: "center", x: 0, ay: "bottom", y: 80, w: 340 }
    }
    return null
  case "qy-women-umbrella":
    switch (zone) {
    case "top-left": return { ax: "left", x: 60, ay: "top", y: 60, w: 300 }
    case "belly": return { ax: "percent", x: 0.7, ay: "percent", y: 0.7, w: 250 }
    case "bottom-right": return { ax: "right", x: 60, ay: "bottom", y: 60, w: 240 }
    }
    return null
  case "qy-man-bicycle":
    switch (zone) {
    case "top-left": return { ax: "left", x: 64, ay: "top", y: 64, w: 320 }
    case "top-right": return { ax: "right", x: 64, ay: "top", y: 64, w: 230 }
    case "bottom-left": return { ax: "left", x: 64, ay: "bottom", y: 64, w: 260 }
    }
    return null
  case "qy-field":
    switch (zone) {
    case "top-left": return { ax: "left", x: 70, ay: "top", y: 60, w: 300 }
    case "top-right": return { ax: "right", x: 70, ay: "top", y: 60, w: 220 }
    case "bottom-right": return { ax: "right", x: 70, ay: "bottom", y: 190, w: 220 }
    }
    return null
  case "qy-nothing":
    switch (zone) {
    case "top-right": return { ax: "center", x: 0, ay: "center", y: -80, w: 320 }
    case "bottom-left": return { ax: "left", x: 70, ay: "bottom", y: 70, w: 280 }
    case "bottom-center": return { ax: "center", x: 0, ay: "bottom", y: 70, w: 280 }
    }
    return null
  case "qy-nier-automata":
    switch (zone) {
    case "top-center": return { ax: "center", x: 0, ay: "center", y: -30, w: 320 }
    case "bottom-left": return { ax: "left", x: 70, ay: "bottom", y: 60, w: 280 }
    case "bottom-right": return { ax: "right", x: 70, ay: "bottom", y: 60, w: 300 }
    }
    return null
  case "qy-windows7":
    switch (zone) {
    case "bottom-center": return { ax: "center", x: 0, ay: "bottom", y: 10, w: 300 }
    case "bottom-left": return { ax: "left", x: 20, ay: "bottom", y: 8, w: 220 }
    case "bottom-right": return { ax: "right", x: 20, ay: "bottom", y: 8, w: 220 }
    }
    return null
  }
  return null
}

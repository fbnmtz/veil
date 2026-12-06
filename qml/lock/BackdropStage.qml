import QtQuick
import qs.Commons
import qs.Ui

// Double-buffered still image stage with optional transition effects when
// cycling frames (such as Dynamic Wallpaper Loop mode).
Item {
  id: root

  property string path: ""
  property int version: 0
  property size decodeSize: Qt.size(0, 0)
  property bool constrainDecode: true
  property bool transitionEnabled: false
  property string transitionType: "fade"
  property int transitionDurationMs: 260

  clip: true

  readonly property size effectiveDecodeSize: root.decodeSize.width > 0 && root.decodeSize.height > 0
    ? root.decodeSize
    : Qt.size(Math.max(1, width), Math.max(1, height))

  property int frontSlot: 0
  property int enteringSlot: -1
  property int exitingSlot: -1
  property string pendingSlot: ""
  property string slot0Path: ""
  property int slot0Version: 0
  property string slot1Path: ""
  property int slot1Version: 0

  function slotItem(idx) {
    return idx === 0 ? slot0 : slot1;
  }

  function resetSlotGeometry(item) {
    if (!item)
      return;
    item.opacity = 1.0;
    item.scale = 1.0;
    item.x = 0;
    item.y = 0;
  }

  function stopAnimations() {
    fadeAnim.stop();
    zoomAnim.stop();
    slideLeftAnim.stop();
    slideUpAnim.stop();
  }

  function finalizeTransition() {
    root.stopAnimations();
    if (root.enteringSlot >= 0)
      root.frontSlot = root.enteringSlot;
    root.enteringSlot = -1;
    root.exitingSlot = -1;
    root.resetSlotGeometry(slot0);
    root.resetSlotGeometry(slot1);
  }

  function promoteSlot(nextIdx) {
    root.pendingSlot = "";
    if (nextIdx === root.frontSlot) {
      root.finalizeTransition();
      return;
    }

    var mode = String(root.transitionType || "fade");
    var dur = Math.max(80, Math.min(800, Math.round(Number(root.transitionDurationMs) || 260)));
    var animate = root.transitionEnabled && mode !== "none" && !Style.reduceMotion && root.width > 0 && root.height > 0;
    if (!animate) {
      root.stopAnimations();
      root.enteringSlot = -1;
      root.exitingSlot = -1;
      root.frontSlot = nextIdx;
      root.resetSlotGeometry(slot0);
      root.resetSlotGeometry(slot1);
      return;
    }

    root.finalizeTransition();
    var oldIdx = 1 - nextIdx;
    var inItem = root.slotItem(nextIdx);
    var outItem = root.slotItem(oldIdx);
    root.resetSlotGeometry(inItem);
    root.resetSlotGeometry(outItem);
    root.enteringSlot = nextIdx;
    root.exitingSlot = oldIdx;

    if (mode === "zoom") {
      zoomOpacityAnim.target = outItem;
      zoomOpacityAnim.duration = dur;
      zoomScaleAnim.target = outItem;
      zoomScaleAnim.duration = dur;
      zoomAnim.start();
    } else if (mode === "slide-left") {
      inItem.x = root.width;
      slideLeftOutAnim.target = outItem;
      slideLeftOutAnim.to = -root.width;
      slideLeftOutAnim.duration = dur;
      slideLeftInAnim.target = inItem;
      slideLeftInAnim.from = root.width;
      slideLeftInAnim.duration = dur;
      slideLeftAnim.start();
    } else if (mode === "slide-up") {
      inItem.y = root.height;
      slideUpOutAnim.target = outItem;
      slideUpOutAnim.to = -root.height;
      slideUpOutAnim.duration = dur;
      slideUpInAnim.target = inItem;
      slideUpInAnim.from = root.height;
      slideUpInAnim.duration = dur;
      slideUpAnim.start();
    } else {
      fadeOpacityAnim.target = outItem;
      fadeOpacityAnim.duration = dur;
      fadeAnim.start();
    }
  }

  function syncTarget() {
    var nextPath = String(root.path || "");
    var ver = Number(root.version || 0);
    if (nextPath.length === 0) {
      root.stopAnimations();
      root.slot0Path = "";
      root.slot0Version = 0;
      root.slot1Path = "";
      root.slot1Version = 0;
      root.frontSlot = 0;
      root.enteringSlot = -1;
      root.exitingSlot = -1;
      root.pendingSlot = "";
      root.resetSlotGeometry(slot0);
      root.resetSlotGeometry(slot1);
      return;
    }

    if (root.enteringSlot >= 0)
      root.finalizeTransition();

    var frontPath = root.frontSlot === 0 ? root.slot0Path : root.slot1Path;
    var frontVer = root.frontSlot === 0 ? root.slot0Version : root.slot1Version;
    if (frontPath.length === 0) {
      root.slot0Path = nextPath;
      root.slot0Version = ver;
      root.frontSlot = 0;
      root.pendingSlot = "";
      root.resetSlotGeometry(slot0);
      return;
    }
    if (frontPath === nextPath && frontVer === ver) {
      root.pendingSlot = "";
      return;
    }

    var back = root.frontSlot === 0 ? 1 : 0;
    if (back === 0) {
      root.pendingSlot = "0";
      root.slot0Path = nextPath;
      root.slot0Version = ver;
      if (slot0.ready)
        root.promoteSlot(0);
    } else {
      root.pendingSlot = "1";
      root.slot1Path = nextPath;
      root.slot1Version = ver;
      if (slot1.ready)
        root.promoteSlot(1);
    }
  }

  onPathChanged: syncTarget()
  onVersionChanged: syncTarget()
  Component.onCompleted: syncTarget()

  BackgroundMedia {
    id: slot0
    width: root.width
    height: root.height
    transformOrigin: Item.Center
    z: {
      if (root.exitingSlot === 0 && (root.transitionType === "fade" || root.transitionType === "zoom"))
        return 2;
      if (root.enteringSlot === 0 && (root.transitionType === "slide-left" || root.transitionType === "slide-up"))
        return 2;
      return (root.frontSlot === 0 || root.enteringSlot === 0 || root.exitingSlot === 0) ? 1 : 0;
    }
    path: root.slot0Path
    version: root.slot0Version
    cached: true
    constrainDecode: root.constrainDecode
    decodeSize: root.effectiveDecodeSize
    onReadyChanged: {
      if (ready && root.pendingSlot === "0")
        root.promoteSlot(0);
    }
  }

  BackgroundMedia {
    id: slot1
    width: root.width
    height: root.height
    transformOrigin: Item.Center
    z: {
      if (root.exitingSlot === 1 && (root.transitionType === "fade" || root.transitionType === "zoom"))
        return 2;
      if (root.enteringSlot === 1 && (root.transitionType === "slide-left" || root.transitionType === "slide-up"))
        return 2;
      return (root.frontSlot === 1 || root.enteringSlot === 1 || root.exitingSlot === 1) ? 1 : 0;
    }
    path: root.slot1Path
    version: root.slot1Version
    cached: true
    constrainDecode: root.constrainDecode
    decodeSize: root.effectiveDecodeSize
    onReadyChanged: {
      if (ready && root.pendingSlot === "1")
        root.promoteSlot(1);
    }
  }

  ParallelAnimation {
    id: fadeAnim
    onFinished: root.finalizeTransition()

    NumberAnimation {
      id: fadeOpacityAnim
      target: slot0
      property: "opacity"
      from: 1.0
      to: 0.0
      easing.type: Easing.InOutQuad
    }
  }

  ParallelAnimation {
    id: zoomAnim
    onFinished: root.finalizeTransition()

    NumberAnimation {
      id: zoomOpacityAnim
      target: slot0
      property: "opacity"
      from: 1.0
      to: 0.0
      easing.type: Easing.InOutQuad
    }

    NumberAnimation {
      id: zoomScaleAnim
      target: slot0
      property: "scale"
      from: 1.0
      to: 1.08
      easing.type: Easing.OutCubic
    }
  }

  ParallelAnimation {
    id: slideLeftAnim
    onFinished: root.finalizeTransition()

    NumberAnimation {
      id: slideLeftOutAnim
      target: slot0
      property: "x"
      from: 0
      to: -root.width
      easing.type: Easing.InOutCubic
    }

    NumberAnimation {
      id: slideLeftInAnim
      target: slot1
      property: "x"
      from: root.width
      to: 0
      easing.type: Easing.InOutCubic
    }
  }

  ParallelAnimation {
    id: slideUpAnim
    onFinished: root.finalizeTransition()

    NumberAnimation {
      id: slideUpOutAnim
      target: slot0
      property: "y"
      from: 0
      to: -root.height
      easing.type: Easing.InOutCubic
    }

    NumberAnimation {
      id: slideUpInAnim
      target: slot1
      property: "y"
      from: root.height
      to: 0
      easing.type: Easing.InOutCubic
    }
  }
}

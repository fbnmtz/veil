import QtQuick
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

// Still wallpaper by default. When the user picks `source: "video"`, a muted,
// looping video plays inside the lock surface itself — the desktop underneath
// is hidden by the session lock, so nothing below can be used as a backdrop.
Item {
  id: root

  property bool active: false
  property var config: null
  property string imagePath: ""
  property string posterPath: ""
  property int imageVersion: 0
  property size decodeSize: Qt.size(0, 0)

  property string videoPath: ""
  readonly property string videoScript: Qt.resolvedUrl("../../scripts/bash/video-path.sh").toString().replace(/^file:\/\//, "")
  readonly property bool veilEnabled: !root.config || root.config.enabled !== false
  readonly property bool vendorActive: root.veilEnabled && !!(root.config && root.config.vendor && root.config.vendor.enabled === true)
  readonly property bool wantsVideo: root.veilEnabled && !root.vendorActive && root.config && root.config.background.source === "video" && !Style.reduceMotion

  readonly property real blurAmount: {
    var value = root.config ? Number(root.config.background.blur || 0) : 0;
    return isFinite(value) ? Math.max(0, Math.min(1, value)) : 0;
  }

  onActiveChanged: {
    if (root.active) {
      root.videoPath = "";
      if (root.wantsVideo)
        videoProc.running = true;
    } else {
      player.stop();
    }
  }

  onWantsVideoChanged: {
    if (!root.active)
      return;
    if (root.wantsVideo) {
      if (!videoProc.running)
        videoProc.running = true;
    } else {
      player.stop();
      root.videoPath = "";
    }
  }

  function playIfReady() {
    if (!root.active || !root.wantsVideo || root.videoPath.length === 0)
      return;
    player.source = Util.fileUrl(root.videoPath);
    player.play();
  }

  Item {
    id: poster
    objectName: "lockWallpaper"
    anchors.fill: parent
    visible: !player.visible

    readonly property string targetPath: root.active ? (Util.isVideoPath(root.imagePath) ? root.posterPath : root.imagePath) : ""
    readonly property int targetVersion: root.imageVersion
    readonly property size effectiveDecodeSize: root.decodeSize.width > 0 && root.decodeSize.height > 0 ? root.decodeSize : Qt.size(width, height)

    property int frontSlot: 0
    property string pendingSlot: ""
    property string slot0Path: ""
    property int slot0Version: 0
    property string slot1Path: ""
    property int slot1Version: 0

    function syncTarget() {
      var path = poster.targetPath;
      var ver = poster.targetVersion;
      if (path.length === 0) {
        poster.slot0Path = "";
        poster.slot0Version = 0;
        poster.slot1Path = "";
        poster.slot1Version = 0;
        poster.frontSlot = 0;
        poster.pendingSlot = "";
        return;
      }

      var frontPath = poster.frontSlot === 0 ? poster.slot0Path : poster.slot1Path;
      var frontVer = poster.frontSlot === 0 ? poster.slot0Version : poster.slot1Version;
      if (frontPath.length === 0) {
        poster.slot0Path = path;
        poster.slot0Version = ver;
        poster.frontSlot = 0;
        poster.pendingSlot = "";
        return;
      }
      if (frontPath === path && frontVer === ver) {
        poster.pendingSlot = "";
        return;
      }

      var back = poster.frontSlot === 0 ? 1 : 0;
      if (back === 0) {
        poster.pendingSlot = "0";
        poster.slot0Path = path;
        poster.slot0Version = ver;
        if (slot0.ready) {
          poster.frontSlot = 0;
          poster.pendingSlot = "";
        }
      } else {
        poster.pendingSlot = "1";
        poster.slot1Path = path;
        poster.slot1Version = ver;
        if (slot1.ready) {
          poster.frontSlot = 1;
          poster.pendingSlot = "";
        }
      }
    }

    onTargetPathChanged: syncTarget()
    onTargetVersionChanged: syncTarget()
    Component.onCompleted: syncTarget()

    BackgroundMedia {
      id: slot0
      anchors.fill: parent
      z: poster.frontSlot === 0 ? 1 : 0
      path: poster.slot0Path
      version: poster.slot0Version
      cached: true
      constrainDecode: true
      decodeSize: poster.effectiveDecodeSize
      onReadyChanged: {
        if (ready && poster.pendingSlot === "0") {
          poster.frontSlot = 0;
          poster.pendingSlot = "";
        }
      }
    }

    BackgroundMedia {
      id: slot1
      anchors.fill: parent
      z: poster.frontSlot === 1 ? 1 : 0
      path: poster.slot1Path
      version: poster.slot1Version
      cached: true
      constrainDecode: true
      decodeSize: poster.effectiveDecodeSize
      onReadyChanged: {
        if (ready && poster.pendingSlot === "1") {
          poster.frontSlot = 1;
          poster.pendingSlot = "";
        }
      }
    }
  }

  MultiEffect {
    anchors.fill: poster
    source: poster
    visible: poster.visible && (!root.veilEnabled || root.blurAmount > 0)
    autoPaddingEnabled: false
    blurEnabled: true
    blur: root.veilEnabled ? root.blurAmount : 1.0
    blurMax: root.veilEnabled ? 64 : 128
    blurMultiplier: root.veilEnabled ? 1.2 : 1.25
    contrast: root.veilEnabled ? 0.0 : -0.08
  }

  Video {
    id: player
    anchors.fill: parent
    fillMode: VideoOutput.PreserveAspectCrop
    autoPlay: false
    loops: MediaPlayer.Infinite
    muted: true
    visible: root.active && root.wantsVideo && root.videoPath.length > 0 && error === MediaPlayer.NoError
    onErrorChanged: {
      if (error !== MediaPlayer.NoError) {
        console.warn("veil: could not play lock video", String(source), error, String(errorString));
        stop();
      }
    }
  }

  Process {
    id: videoProc
    property string kind: root.config ? String(root.config.background.videoKind || "intro") : "intro"
    property string index: root.config ? String(root.config.background.videoIndex || 0) : "0"
    property string explicitPath: root.config ? String(root.config.background.videoPath || "") : ""
    property string themeFolder: root.config ? String(root.config.background.theme || "") : ""
    command: [root.videoScript, kind, index, explicitPath, themeFolder]

    onKindChanged: if (root.active && root.wantsVideo && !running) running = true
    onIndexChanged: if (root.active && root.wantsVideo && !running) running = true
    onExplicitPathChanged: if (root.active && root.wantsVideo && !running) running = true
    onThemeFolderChanged: if (root.active && root.wantsVideo && !running) running = true

    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var line = String(text || "").trim();
        if (line.length === 0)
          return;
        root.videoPath = line;
        playIfReady();
      }
    }
  }
}

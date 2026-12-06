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
  readonly property bool vendorLoopActive: root.vendorActive && !!(root.config && root.config.vendor && String(root.config.vendor.hourMode || "auto") === "loop")
  readonly property string vendorLoopTransition: (root.config && root.config.vendor && root.config.vendor.loopTransition) ? String(root.config.vendor.loopTransition) : "fade"
  readonly property int vendorLoopTransitionMs: {
    var sec = (root.config && root.config.vendor && root.config.vendor.loopInterval !== undefined)
      ? Number(root.config.vendor.loopInterval) : 0.5;
    if (!isFinite(sec))
      sec = 0.5;
    return Math.max(90, Math.min(480, Math.round(sec * 650)));
  }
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

  BackdropStage {
    id: poster
    objectName: "lockWallpaper"
    anchors.fill: parent
    visible: !player.visible
    path: root.active ? (Util.isVideoPath(root.imagePath) ? root.posterPath : root.imagePath) : ""
    version: root.imageVersion
    decodeSize: root.decodeSize
    constrainDecode: true
    transitionEnabled: root.veilEnabled && root.vendorLoopActive && (!root.config || root.config.animations.enabled !== false)
    transitionType: root.vendorLoopTransition
    transitionDurationMs: root.vendorLoopTransitionMs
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

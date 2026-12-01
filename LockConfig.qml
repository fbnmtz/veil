import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "Presets.js" as Presets

// User-editable lock screen configuration. The file is watched, so changes
// show up on the next preview/lock without restarting the shell.
QtObject {
  id: root

  property string path: Quickshell.env("HOME") + "/.config/omarchy/lock.json"
  property var data: Presets.defaultConfig()

  readonly property string model: String(root.data.model || "minimal")
  readonly property var widgets: root.data.widgets || []
  readonly property var background: root.data.background || {}
  readonly property var animations: root.data.animations || {}
  readonly property var clock: root.data.clock || {}
  readonly property var display: root.data.display || {}
  readonly property var currency: root.data.currency || {}

  // 0 means "never blank"; negative or malformed values fall back to 180 s.
  readonly property int blankAfterSeconds: {
    var value = Number(root.display.blankAfterSeconds);
    if (!isFinite(value) || value < 0)
      return 180;
    return Math.floor(value);
  }
  readonly property int blankAfterMs: root.blankAfterSeconds * 1000
  readonly property bool blankEnabled: root.blankAfterSeconds > 0

  readonly property FileView configFile: FileView {
    id: configFileWatcher
    path: root.path
    watchChanges: true
    printErrors: false
    onLoaded: root.reload()
    onFileChanged: configFileWatcher.reload()
  }

  function reload() {
    var parsed = {};
    var text = String(configFile.text() || "");

    if (text.trim().length > 0) {
      try {
        parsed = JSON.parse(text);
      } catch (error) {
        console.warn("veil: invalid JSON in " + root.path + ", using defaults:", error);
        parsed = {};
      }
    }

    var merged = Presets.merge(Presets.defaultConfig(), parsed);
    // Changing only `model` should pick that model's widgets; an explicit
    // `widgets` array always wins.
    if (!parsed.hasOwnProperty("widgets"))
      merged.widgets = Presets.preset(merged.model);
    // qy-* models ship with their own artwork, so the background switch is
    // on unless the config explicitly opts out with qylockArt: false.
    if (String(merged.model || "").indexOf("qy-") === 0) {
      var savedBackground = parsed.background;
      if (!savedBackground || !savedBackground.hasOwnProperty("qylockArt"))
        merged.background.qylockArt = true;
    }
    root.data = merged;
  }

  function widgetsFor(zone) {
    var result = [];
    var list = root.widgets;

    for (var i = 0; i < list.length; i++) {
      var item = list[i];
      if (item.enabled === false)
        continue;
      if (String(item.zone || "bottom-center") !== zone)
        continue;
      result.push(item);
    }

    result.sort(function (a, b) {
      return Number(a.order || 0) - Number(b.order || 0);
    });
    return result;
  }

  function option(section, key, fallback) {
    var group = root.data[section];
    if (!group || !group.hasOwnProperty(key))
      return fallback;
    return group[key];
  }

  Component.onCompleted: root.reload()
}

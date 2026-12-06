import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "../../js/Presets.js" as Presets

// User-editable lock screen configuration. The file is watched, so changes
// show up on the next preview/lock without restarting the shell.
// There are no pre-configured "models"; the user picks the background and the
// widgets, and customizes the password input box.
QtObject {
  id: root

  property string path: Quickshell.env("HOME") + "/.config/omarchy/lock.json"
  property var data: Presets.defaultConfig()

  readonly property bool enabled: root.data.enabled !== false
  readonly property string fontFamily: root.data.fontFamily ? String(root.data.fontFamily) : ""
  readonly property var widgets: root.data.widgets || []
  readonly property var background: root.data.background || {}
  readonly property var password: root.data.password || {}
  readonly property var animations: root.data.animations || {}
  readonly property var clock: root.data.clock || {}
  readonly property var display: root.data.display || {}
  readonly property var currency: root.data.currency || {}
  readonly property var vendor: root.data.vendor || {}
  readonly property var user: root.data.user || {}

  // 0 means "never blank"; negative or malformed values fall back to 180 s.
  // When Veil customizations are toggled off, restore stock omarchy.lock's 5 s blank timer.
  readonly property int blankAfterSeconds: {
    if (!root.enabled)
      return 5;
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
    // An explicit `widgets` array always wins; otherwise the default set.
    if (!parsed.hasOwnProperty("widgets"))
      merged.widgets = Presets.defaultWidgets();
    root.data = merged;
  }

  function widgetsFor(zone) {
    if (!root.enabled)
      return [];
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

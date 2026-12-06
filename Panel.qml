import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "js/Config.js" as Config
import "js/Presets.js" as Presets
import "js/Widgets.js" as Widgets
import "qml/panel"

// Bar widget for ~/.config/omarchy/lock.json. The button is always available
// (or tucked into the tray drawer, if the user moves it there); the panel is a
// keyboard-driven card in the same style as Omarchy's network panel.
Panel {
  id: root
  moduleName: "veil"
  ipcTarget: "veil"
  manageIpc: false

  // The bar injects this only when the widget declares the property (the
  // built-in panels extend BarWidget; a Panel root has to opt in itself).
  property bool inTraySection: false

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }
  readonly property alias translations: strings

  readonly property string configPath: {
    var base = Quickshell.env("XDG_CONFIG_HOME");
    if (!base || base.length === 0)
      base = Quickshell.env("HOME") + "/.config";
    return base + "/omarchy/lock.json";
  }
  readonly property string lockctlPath: Qt.resolvedUrl("scripts/python/lockctl.py").toString().replace(/^file:\/\//, "")
  readonly property string vendorsScript: Qt.resolvedUrl("scripts/python/vendors.py").toString().replace(/^file:\/\//, "")
  readonly property string userInfoScript: Qt.resolvedUrl("scripts/bash/user-info.sh").toString().replace(/^file:\/\//, "")

  property var cfg: Config.defaults()
  property string statusText: ""
  property string lastKey: ""
  property bool writing: false
  property var pendingWrites: []

  // One source of truth: edits from this panel, from the lock plugin and from
  // a hand-edited JSON all land on the same watched file.
  readonly property FileView configFile: FileView {
    id: configFileWatcher
    path: root.configPath
    watchChanges: true
    printErrors: false
    onLoaded: root.reload()
    onFileChanged: configFileWatcher.reload()
  }

  readonly property string backgroundSource: String(root.setting("background", "source", "theme"))
  readonly property string videoKind: String(root.setting("background", "videoKind", "intro"))
  readonly property int videoIndex: Number(root.setting("background", "videoIndex", 0))
  readonly property string videoPath: String(root.setting("background", "videoPath", ""))
  readonly property string videoScript: Qt.resolvedUrl("scripts/bash/video-path.sh").toString().replace(/^file:\/\//, "")
  property string selectedVideoName: ""

  Process {
    id: selectedVideoProc
    command: [root.videoScript, root.videoKind, String(root.videoIndex), root.videoPath]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var path = String(text || "").trim();
        var parts = path.split("/");
        root.selectedVideoName = parts.length > 0 ? parts[parts.length - 1] : "";
      }
    }
  }
  readonly property string backgroundImagePath: {
    var raw = String(root.setting("background", "imagePath", "") || "");
    // A malformed (e.g. multi-line) value must not poison the dropdown/preview;
    // recover a single absolute path, matching lockctl.py's `as_path`.
    var first = raw.split(/\r\n|\r|\n/)[0].trim();
    return first.length > 0 && first.charAt(0) === "/" ? first : "";
  }
  readonly property real blur: Number(root.setting("background", "blur", 0))

  readonly property string themeBackgroundsDir: root.stateHome + "/omarchy/current/theme/backgrounds"
  readonly property string themeImagesScript: Qt.resolvedUrl("scripts/bash/theme-images.sh").toString().replace(/^file:\/\//, "")
  readonly property string introVideosScript: Qt.resolvedUrl("scripts/bash/intro-videos.sh").toString().replace(/^file:\/\//, "")
  property var themeImageOptions: []
  property var introVideoOptions: []

  Process {
    id: themeImagesProc
    command: [root.themeImagesScript, root.themeBackgroundsDir]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text || "").split("\n");
        var opts = [{ value: "", label: strings.t("background.currentImage") }];
        for (var i = 0; i < lines.length; i++) {
          var name = lines[i].trim();
          if (name.length === 0)
            continue;
          opts.push({ value: root.themeBackgroundsDir + "/" + name, label: name });
        }
        root.themeImageOptions = opts;
      }
    }
  }

  Process {
    id: introVideosProc
    // Keep this file set in sync with video-path.sh so `value` (index) matches
    // the Nth file `video-path.sh` would pick.
    command: [root.introVideosScript, root.themeBackgroundsDir]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text || "").split("\n");
        var opts = [];
        for (var i = 0; i < lines.length; i++) {
          var name = lines[i].trim();
          if (name.length === 0)
            continue;
          opts.push({ value: String(opts.length), label: name });
        }
        root.introVideoOptions = opts;
      }
    }
  }

  readonly property string stateHome: Quickshell.env("HOME") + "/.local/state"
  readonly property string themeNamePath: root.stateHome + "/omarchy/current/theme.name"
  readonly property string backgroundLinkPath: root.stateHome + "/omarchy/current/background"

  property string themeName: ""
  property string selectedImageName: ""

  readonly property FileView themeNameFile: FileView {
    id: themeNameFile
    path: root.themeNamePath
    watchChanges: true
    printErrors: false
    onLoaded: root.themeName = String(text()).trim()
    onFileChanged: themeNameFile.reload()
  }

  Process {
    id: backgroundLinkProc
    command: ["readlink", "-f", root.backgroundLinkPath]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var path = String(text || "").trim();
        var parts = path.split("/");
        root.selectedImageName = parts.length > 0 ? parts[parts.length - 1] : "";
      }
    }
  }
  readonly property bool animationsEnabled: root.setting("animations", "enabled", true) === true
  readonly property bool glintEnabled: root.setting("animations", "glint", true) === true
  readonly property bool scrimEnabled: root.setting("background", "scrim", true) === true
  // Password input box styling.
  readonly property string passwordStyle: String(root.setting("password", "style", "outline"))
  readonly property int passwordWidth: Number(root.setting("password", "width", 381))
  readonly property int passwordHeight: Number(root.setting("password", "height", 67))
  readonly property int passwordRadius: Number(root.setting("password", "radius", -1))
  readonly property int passwordBorderWidth: Number(root.setting("password", "borderWidth", 3))
  readonly property int passwordPadding: Number(root.setting("password", "padding", 18))
  readonly property string passwordBackgroundColor: String(root.setting("password", "background", ""))
  readonly property string passwordBorderColorValue: String(root.setting("password", "borderColor", ""))
  readonly property string passwordTextColorValue: String(root.setting("password", "textColor", ""))
  readonly property string passwordPlaceholderColorValue: String(root.setting("password", "placeholderColor", ""))
  readonly property real passwordFontScale: Number(root.setting("password", "fontScale", 1))
  readonly property var passwordStyleOptions: [
    { value: "outline", label: strings.t("password.style.outline") },
    { value: "filled", label: strings.t("password.style.filled") },
    { value: "underline", label: strings.t("password.style.underline") },
    { value: "minimal", label: strings.t("password.style.minimal") },
    { value: "pill", label: strings.t("password.style.pill") },
    { value: "glass", label: strings.t("password.style.glass") }
  ]
  readonly property bool secondsEnabled: root.setting("clock", "seconds", false) === true
  readonly property real dim: Number(root.setting("background", "dim", 0.35))
  readonly property int fade: Number(root.setting("animations", "fade", 220))
  readonly property int blankSeconds: Number(root.setting("display", "blankAfterSeconds", 180))
  readonly property bool blankCustom: root.setting("display", "blankCustom", [30, 60, 180, 300].indexOf(root.blankSeconds) < 0) === true
  readonly property bool vendorEnabled: root.setting("vendor", "enabled", false) === true
  readonly property string vendorId: String(root.setting("vendor", "id", "dynamic-wallpaper"))
  readonly property string vendorStyle: String(root.setting("vendor", "style", "firewatch"))
  readonly property string vendorHourMode: String(root.setting("vendor", "hourMode", "auto"))
  readonly property int vendorManualHour: Number(root.setting("vendor", "manualHour", 12))
  property var vendorCatalog: []
  property int vendorCurrentHour: new Date().getHours()
  property string vendorPreviewImagePath: ""
  property int vendorPreviewHour: 12
  property string vendorPreviewFileName: ""
  property bool vendorPreviewQueued: false
  // User badge settings & detected profile info.
  readonly property bool userEnabled: root.setting("user", "enabled", false) === true
  readonly property bool userShowAvatar: root.setting("user", "showAvatar", true) === true
  readonly property bool userShowName: root.setting("user", "showName", true) === true
  readonly property string userNameMode: String(root.setting("user", "nameMode", "auto"))
  readonly property string userCustomName: String(root.setting("user", "customName", ""))
  readonly property string userAvatarPath: String(root.setting("user", "avatarPath", ""))
  readonly property string userLayout: String(root.setting("user", "layout", "above"))
  readonly property string userAvatarShape: String(root.setting("user", "avatarShape", "circle"))
  readonly property int userAvatarSize: Number(root.setting("user", "avatarSize", 88))
  readonly property int userBorderWidth: Number(root.setting("user", "borderWidth", 2))
  readonly property string userBorderColor: String(root.setting("user", "borderColor", ""))
  readonly property string userBackgroundColor: String(root.setting("user", "background", ""))
  readonly property string userTextColor: String(root.setting("user", "textColor", ""))
  readonly property real userFontScale: Number(root.setting("user", "fontScale", 1.0))
  readonly property int userSpacing: Number(root.setting("user", "spacing", 16))
  property string detectedUsername: Quickshell.env("USER") || Quickshell.env("LOGNAME") || ""
  property string detectedFullName: ""
  property string detectedAvatarPath: ""
  readonly property var widgetTypes: Widgets.types()
  readonly property var zoneOptions: [
    {
      value: "top-left",
      label: "↖ " + strings.t("zone.topLeft")
    },
    {
      value: "top-center",
      label: "↑ " + strings.t("zone.topCenter")
    },
    {
      value: "top-right",
      label: "↗ " + strings.t("zone.topRight")
    },
    {
      value: "left",
      label: "← " + strings.t("zone.left")
    },
    {
      value: "right",
      label: "→ " + strings.t("zone.right")
    },
    {
      value: "bottom-left",
      label: "↙ " + strings.t("zone.bottomLeft")
    },
    {
      value: "bottom-center",
      label: "↓ " + strings.t("zone.bottomCenter")
    },
    {
      value: "bottom-right",
      label: "↘ " + strings.t("zone.bottomRight")
    },
    {
      value: "belly",
      label: "◎ " + strings.t("zone.belly")
    }
  ]
  readonly property var colorOptions: [
    {
      value: "",
      label: strings.t("widget.colorAuto")
    },
    {
      value: "#ffffff",
      label: strings.t("widget.colorWhite")
    },
    {
      value: "#0f3c2c",
      label: strings.t("widget.colorMint")
    },
    {
      value: "#4a4e69",
      label: strings.t("widget.colorLavender")
    },
    {
      value: "#e9a820",
      label: strings.t("widget.colorGold")
    },
    {
      value: "#ea1821",
      label: strings.t("widget.colorRed")
    },
    {
      value: "#e0f0ff",
      label: strings.t("widget.colorIce")
    },
    {
      value: "#2a2820",
      label: strings.t("widget.colorGraphite")
    }
  ]

  function setting(section, key, fallback) {
    var group = root.cfg[section];
    if (!group || !group.hasOwnProperty(key))
      return fallback;
    return group[key];
  }

  function reload() {
    var parsed = {};
    var text = String(configFile.text() || "");

    if (text.trim().length > 0) {
      try {
        parsed = JSON.parse(text);
      } catch (error) {
        console.warn("veil: invalid JSON in " + root.configPath + ":", error);
        parsed = {};
      }
    }

    root.cfg = Config.merge(Config.defaults(), parsed);
  }


  function effectiveWidgets() {
    return Widgets.effective(root.cfg, Presets.defaultWidgets);
  }

  function saveWidgets(list) {
    root.setValue("widgets", list);
  }

  function resetWidgets() {
    root.setValue("widgets", null);
  }

  function activeVendorObj() {
    if (!root.vendorCatalog || root.vendorCatalog.length === 0)
      return null;
    for (var i = 0; i < root.vendorCatalog.length; i++) {
      if (root.vendorCatalog[i].id === root.vendorId)
        return root.vendorCatalog[i];
    }
    return root.vendorCatalog[0];
  }

  function activeVendorStyleObj() {
    var vendor = root.activeVendorObj();
    if (!vendor || !vendor.styles || vendor.styles.length === 0)
      return null;
    for (var i = 0; i < vendor.styles.length; i++) {
      if (vendor.styles[i].id === root.vendorStyle)
        return vendor.styles[i];
    }
    return vendor.styles[0];
  }

  function vendorDropdownOptions() {
    var opts = [];
    for (var i = 0; i < root.vendorCatalog.length; i++) {
      var v = root.vendorCatalog[i];
      opts.push({ value: String(v.id), label: String(v.name || v.id) });
    }
    return opts;
  }

  function vendorStyleDropdownOptions() {
    var vendor = root.activeVendorObj();
    if (!vendor || !vendor.styles)
      return [];
    var opts = [];
    for (var i = 0; i < vendor.styles.length; i++) {
      var s = vendor.styles[i];
      opts.push({ value: String(s.id), label: String(s.label || s.id) });
    }
    return opts;
  }

  function refreshVendors() {
    if (!vendorListProc.running)
      vendorListProc.running = true;
  }

  function refreshVendorPreview() {
    if (!root.vendorId || root.vendorId.length === 0)
      return;
    if (vendorPreviewProc.running) {
      root.vendorPreviewQueued = true;
      return;
    }
    root.vendorPreviewQueued = false;
    vendorPreviewProc.command = [
      "python3",
      root.vendorsScript,
      "resolve",
      root.vendorId,
      root.vendorStyle,
      root.vendorHourMode,
      String(root.vendorManualHour)
    ];
    vendorPreviewProc.running = true;
  }

  function applyVendorCustomizations(vendorId, styleId) {
    root.pendingWrites.push({
      action: "apply-vendor",
      key: "vendor",
      vendorId: String(vendorId || ""),
      styleId: String(styleId || "")
    });
    root.flushWrites();
  }

  // lockctl.py validates every dotted key, so no UI state can write an
  // unexpected value into the lock config. Writes are queued because Process
  // cannot be restarted while it is still running.
  function setValue(key, value) {
    root.pendingWrites.push({
      action: "set",
      key: key,
      value: value
    });
    root.flushWrites();
  }

  function flushWrites() {
    if (root.writing || root.pendingWrites.length === 0)
      return;
    var next = root.pendingWrites.shift();
    root.lastKey = next.key;
    root.writing = true;
    if (next.action === "apply-vendor")
      setProc.command = ["python3", root.lockctlPath, "apply-vendor", next.vendorId, next.styleId];
    else
      setProc.command = ["python3", root.lockctlPath, "set", next.key, JSON.stringify(next.value)];
    setProc.running = true;
  }

  function runAction(args, message) {
    root.statusText = message;
    actionProc.command = args;
    actionProc.running = true;
  }

  function preview() {
    root.runAction(["omarchy", "shell", "lock", "preview"], strings.t("status.preview"));
  }

  function hidePreview() {
    root.runAction(["omarchy", "shell", "lock", "hidePreview"], strings.t("status.hidden"));
  }

  function toggleLocation() {
    var toTray = !root.inTraySection;
    root.runAction(["omarchy", "bar", "move", "veil", toTray ? "tray" : "right"], strings.t(toTray ? "status.movedTray" : "status.movedBar"));
  }

  Process {
    id: setProc
    stdout: StdioCollector {
      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var message = String(text || "").trim();
        if (message.length > 0)
          root.statusText = message;
      }
    }
    onExited: function (code) {
      root.writing = false;
      root.flushWrites();
    }
  }

  Process {
    id: actionProc
    stdout: StdioCollector {
      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var message = String(text || "").trim();
        if (message.length > 0)
          root.statusText = message;
      }
    }
  }

  onThemeNameChanged: {
    if (!backgroundLinkProc.running)
      backgroundLinkProc.running = true;
    if (!themeImagesProc.running)
      themeImagesProc.running = true;
    if (!introVideosProc.running)
      introVideosProc.running = true;
  }

  onVideoKindChanged: {
    if (!selectedVideoProc.running)
      selectedVideoProc.running = true;
  }
  onVideoIndexChanged: {
    if (!selectedVideoProc.running)
      selectedVideoProc.running = true;
  }
  onVideoPathChanged: {
    if (!selectedVideoProc.running)
      selectedVideoProc.running = true;
  }

  Process {
    id: vendorListProc
    command: ["python3", root.vendorsScript, "list"]
    stdout: StdioCollector {
      id: vendorListStdout
      waitForEnd: true
    }
    onExited: function (exitCode) {
      if (exitCode !== 0)
        return;
      try {
        var parsed = JSON.parse(String(vendorListStdout.text || ""));
        if (parsed && Array.isArray(parsed.vendors)) {
          root.vendorCatalog = parsed.vendors;
          if (parsed.hour !== undefined)
            root.vendorCurrentHour = Number(parsed.hour);
        }
      } catch (error) {
        console.warn("veil: failed to parse vendor list:", error);
      }
      root.refreshVendorPreview();
    }
  }

  Process {
    id: vendorPreviewProc
    stdout: StdioCollector {
      id: vendorPreviewStdout
      waitForEnd: true
    }
    onExited: function (exitCode) {
      if (exitCode === 0) {
        try {
          var parsed = JSON.parse(String(vendorPreviewStdout.text || ""));
          if (parsed && parsed.ok) {
            var path = String(parsed.imagePath || "");
            var parts = path.split("/");
            root.vendorPreviewImagePath = path;
            root.vendorPreviewHour = Number(parsed.hour !== undefined ? parsed.hour : 12);
            root.vendorPreviewFileName = parts.length > 0 ? parts[parts.length - 1] : "";
          }
        } catch (error) {
          console.warn("veil: failed to parse vendor preview:", error);
        }
      }
      if (root.vendorPreviewQueued) {
        root.vendorPreviewQueued = false;
        root.refreshVendorPreview();
      }
    }
  }

  Process {
    id: userInfoProc
    command: [root.userInfoScript]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text || "").split("\n");
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i];
          var eq = line.indexOf("=");
          if (eq <= 0)
            continue;
          var key = line.slice(0, eq);
          var val = line.slice(eq + 1).trim();
          if (key === "username" && val.length > 0)
            root.detectedUsername = val;
          else if (key === "fullName")
            root.detectedFullName = val;
          else if (key === "avatarPath")
            root.detectedAvatarPath = val;
        }
      }
    }
  }

  onVendorIdChanged: root.refreshVendorPreview()
  onVendorStyleChanged: root.refreshVendorPreview()
  onVendorHourModeChanged: root.refreshVendorPreview()
  onVendorManualHourChanged: root.refreshVendorPreview()
  onOpenedChanged: {
    if (root.opened) {
      root.refreshVendorPreview();
      if (!userInfoProc.running)
        userInfoProc.running = true;
    }
  }

  Component.onCompleted: {
    root.reload();
    if (!backgroundLinkProc.running)
      backgroundLinkProc.running = true;
    if (!themeImagesProc.running)
      themeImagesProc.running = true;
    if (!introVideosProc.running)
      introVideosProc.running = true;
    if (!selectedVideoProc.running)
      selectedVideoProc.running = true;
    if (!userInfoProc.running)
      userInfoProc.running = true;
    root.refreshVendors();
  }

  // Panel.qml's own IPC helper is disabled above so this one can expose the
  // settings actions too, the way the built-in panels do.
  Commons.ShellIpc {
    target: root.ipcTarget

    function open(): void {
      root.open();
    }
    function close(): void {
      root.close();
    }
    function show(): void {
      root.open();
    }
    function hide(): void {
      root.close();
    }
    function toggle(): void {
      root.toggle();
    }

    function setValue(key: string, valueJson: string): void {
      var value;
      try {
        value = JSON.parse(valueJson);
      } catch (error) {
        value = valueJson;
      }
      root.setValue(key, value);
    }
    function setString(key: string, text: string): void {
      root.setValue(key, String(text));
    }
    function setBool(key: string, text: string): void {
      root.setValue(key, String(text).toLowerCase() === "true");
    }
    function setInt(key: string, text: string): void {
      root.setValue(key, Number(text));
    }
    function preview(): string {
      root.preview();
      return "ok";
    }
    function hidePreview(): string {
      root.hidePreview();
      return "ok";
    }
    function toggleLocation(): string {
      root.toggleLocation();
      return "ok";
    }
    function status(): string {
      return root.statusText;
    }
    function location(): string {
      return root.inTraySection ? "tray" : "bar";
    }
    function tab(): string {
      return panel.loadedContent ? panel.loadedContent.activeTab : "";
    }
    function setTab(name: string): string {
      var content = panel.loadedContent;
      if (!content)
        return "closed";
      if (["type", "widgets", "appearance", "display", "password", "user", "vendors"].indexOf(name) < 0)
        return "unknown";
      content.activeTab = name;
      if (content.panelFlick)
        content.panelFlick.contentY = 0;
      return "ok";
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰌾"
    tooltipText: strings.t("tooltip.bar")
    active: root.opened
    onPressed: function (buttonCode) {
      if (buttonCode === Qt.RightButton)
        root.preview();
      else
        root.toggle();
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(610))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(700))

    content: PanelKeyCatcher {
      id: keyCatcher
      property alias panelFlick: flick
      // Every settings group is a tab now, including background.
      property string activeTab: "type"
      implicitHeight: column.implicitHeight
      anchors.fill: parent
      blocked: typeTab.inputFocused || displayTab.inputFocused || passwordTab.inputFocused || userTab.inputFocused
      onCloseRequested: root.close()
      onTabRequested: function (direction) {
        root.switchPanel(direction);
      }

      Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height
        ScrollBar.vertical: ScrollBar {
          policy: ScrollBar.AsNeeded
        }

        Column {
          id: column
          width: flick.width
          spacing: Style.space(10)

          PanelHero {
            id: hero
            width: parent.width
            title: strings.t("hero.title")
            meta: strings.t("hero.meta")
            detail: ""
            iconComponent: Component {
              Item {
                width: Style.space(44)
                height: width

                Rectangle {
                  anchors.fill: parent
                  radius: Style.cornerRadius
                  color: Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
                  border.width: Math.max(1, Style.space(1))
                  border.color: Style.selectedBorderFor(Commons.Color.accent, Commons.Color.accent)

                  Text {
                    anchors.centerIn: parent
                    textFormat: Text.PlainText
                    text: "󰌾"
                    color: Commons.Color.accent
                    font.family: Style.font.family
                    font.pixelSize: Style.font.title
                  }
                }
              }
            }
            trailingControl: Component {
              Row {
                spacing: Style.space(2)

                PanelActionButton {
                  iconText: "󰈈"
                  tooltipText: strings.t("action.preview")
                  fontFamily: Style.font.family
                  foreground: Commons.Color.popups.text
                  onClicked: root.preview()
                }

                PanelActionButton {
                  iconText: "󰑐"
                  tooltipText: strings.t("action.reload")
                  fontFamily: Style.font.family
                  foreground: Commons.Color.popups.text
                  onClicked: root.reload()
                }

                PanelActionButton {
                  iconText: root.inTraySection ? "󱊔" : "󰌾"
                  tooltipText: root.inTraySection ? strings.t("action.barHint") : strings.t("action.trayHint")
                  fontFamily: Style.font.family
                  foreground: Commons.Color.popups.text
                  onClicked: root.toggleLocation()
                }
              }
            }
          }

          Text {
            width: parent.width
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            text: strings.t("hero.currentTheme") + ": " + (root.themeName.length > 0 ? root.themeName : "?") + "  ·  " + (root.selectedImageName.length > 0 ? root.selectedImageName : "?")
            color: Qt.darker(Commons.Color.popups.text, 1.35)
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
          }

          PanelSeparator {
            width: column.width
          }

          Flow {
            id: tabButtons
            width: column.width
            spacing: Style.spacing.sm

            Repeater {
              model: [
                { value: "type", label: strings.t("tab.type"), icon: "󰨇" },
                { value: "widgets", label: strings.t("tab.widgets"), icon: "󰓚" },
                { value: "appearance", label: strings.t("tab.appearance"), icon: "󰏘" },
                { value: "display", label: strings.t("tab.display"), icon: "󰍹" },
                { value: "password", label: strings.t("tab.password"), icon: "󰌾" },
                { value: "user", label: strings.t("tab.user"), icon: "󰀄" },
                { value: "vendors", label: strings.t("tab.vendors"), icon: "󰏖" }
              ]

              delegate: Button {
                required property var modelData
                text: modelData.label
                iconText: modelData.icon
                selected: keyCatcher.activeTab === modelData.value
                bordered: true
                foreground: Commons.Color.foreground
                background: Commons.Color.background
                accent: Commons.Color.accent
                fontFamily: Style.font.family
                fontSize: Style.font.bodySmall
                onClicked: {
                  keyCatcher.activeTab = modelData.value;
                  flick.contentY = 0;
                }
              }
            }
          }

          PanelSeparator {
            width: column.width
          }

          TypeTab {
            id: typeTab
            width: column.width
            visible: keyCatcher.activeTab === "type"
            panelRoot: root
            strings: root.translations
          }

          WidgetsTab {
            width: column.width
            visible: keyCatcher.activeTab === "widgets"
            panelRoot: root
            strings: root.translations
          }

          AppearanceTab {
            width: column.width
            visible: keyCatcher.activeTab === "appearance"
            panelRoot: root
            strings: root.translations
          }

          DisplayTab {
            id: displayTab
            width: column.width
            visible: keyCatcher.activeTab === "display"
            panelRoot: root
            strings: root.translations
          }

          PasswordTab {
            id: passwordTab
            width: column.width
            visible: keyCatcher.activeTab === "password"
            panelRoot: root
            strings: root.translations
          }

          UserTab {
            id: userTab
            width: column.width
            visible: keyCatcher.activeTab === "user"
            panelRoot: root
            strings: root.translations
          }

          VendorsTab {
            width: column.width
            visible: keyCatcher.activeTab === "vendors"
            panelRoot: root
            strings: root.translations
          }

          PanelSeparator {
            width: column.width
          }

          Text {
            textFormat: Text.PlainText
            width: column.width
            wrapMode: Text.WordWrap
            text: root.statusText !== "" ? root.statusText : strings.t("footer.hint")
            color: root.statusText !== "" ? Commons.Color.accent : Qt.darker(Commons.Color.popups.text, 1.35)
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
          }
        }
      }
    }
  }
}

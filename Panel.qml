import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Config.js" as Config
import "Presets.js" as Presets
import "Widgets.js" as Widgets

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

  readonly property string configPath: {
    var base = Quickshell.env("XDG_CONFIG_HOME");
    if (!base || base.length === 0)
      base = Quickshell.env("HOME") + "/.config";
    return base + "/omarchy/lock.json";
  }
  readonly property string lockctlPath: Qt.resolvedUrl("scripts/python/lockctl.py").toString().replace(/^file:\/\//, "")
  readonly property string vendorsScript: Qt.resolvedUrl("scripts/python/vendors.py").toString().replace(/^file:\/\//, "")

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
  property var themeImageOptions: []
  property var introVideoOptions: []

  Process {
    id: themeImagesProc
    command: ["bash", "-c", "find \"$1\" -maxdepth 1 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) -printf '%f\\n' 2>/dev/null | sort", "bash", root.themeBackgroundsDir]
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
    command: ["bash", "-c", "find \"$1/intros\" -maxdepth 1 -type f \\( -iname '*.mp4' -o -iname '*.m4v' -o -iname '*.mov' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.avi' \\) -printf '%f\\n' 2>/dev/null | sort", "bash", root.themeBackgroundsDir]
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

  onVendorIdChanged: root.refreshVendorPreview()
  onVendorStyleChanged: root.refreshVendorPreview()
  onVendorHourModeChanged: root.refreshVendorPreview()
  onVendorManualHourChanged: root.refreshVendorPreview()
  onOpenedChanged: {
    if (root.opened)
      root.refreshVendorPreview();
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
      if (["type", "widgets", "appearance", "display", "password", "vendors"].indexOf(name) < 0)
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
      property alias pathField: pathField
      property alias blankField: blankField
      property alias panelFlick: flick
      // Every settings group is a tab now, including background.
      property string activeTab: "type"
      implicitHeight: column.implicitHeight
      anchors.fill: parent
      blocked: keyCatcher.pathField.activeFocus || keyCatcher.blankField.activeFocus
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

          ButtonGroup {
            id: tabButtons
            width: column.width
            spacing: Style.spacing.sm
            fontSize: Style.font.bodySmall
            options: [
              {
                value: "type",
                label: strings.t("tab.type"),
                icon: "󰨇"
              },
              {
                value: "widgets",
                label: strings.t("tab.widgets"),
                icon: "󰓚"
              },
              {
                value: "appearance",
                label: strings.t("tab.appearance"),
                icon: "󰏘"
              },
              {
                value: "display",
                label: strings.t("tab.display"),
                icon: "󰍹"
              },
              {
                value: "password",
                label: strings.t("tab.password"),
                icon: "󰌾"
              },
              {
                value: "vendors",
                label: strings.t("tab.vendors"),
                icon: "󰏖"
              }
            ]
            value: keyCatcher.activeTab
            onChanged: function (next) {
              keyCatcher.activeTab = next;
              flick.contentY = 0;
            }
          }

          PanelSeparator {
            width: column.width
          }

          Column {
            width: column.width
            visible: keyCatcher.activeTab === "type"
            spacing: Style.space(6)

            Rectangle {
              width: parent.width
              visible: root.vendorEnabled
              radius: Style.cornerRadius
              color: Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
              border.width: Math.max(1, Style.space(1))
              border.color: Style.selectedBorderFor(Commons.Color.accent, Commons.Color.accent)
              implicitHeight: vendorBannerCol.implicitHeight + Style.space(12)

              Column {
                id: vendorBannerCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Style.space(8)
                spacing: Style.space(6)

                Text {
                  width: parent.width
                  wrapMode: Text.WordWrap
                  textFormat: Text.PlainText
                  text: strings.t("vendors.activeBanner").arg((root.activeVendorObj() ? root.activeVendorObj().name : root.vendorId) + " · " + (root.activeVendorStyleObj() ? root.activeVendorStyleObj().label : root.vendorStyle))
                  color: Commons.Color.popups.text
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }

                Button {
                  text: strings.t("vendors.disableOverride")
                  fontFamily: Style.font.family
                  fontSize: Style.font.bodySmall
                  foreground: Commons.Color.popups.text
                  bordered: true
                  onClicked: root.setValue("vendor.enabled", false)
                }
              }
            }

            Column {
              width: column.width
              spacing: Style.space(8)

              PanelSectionHeader {
                width: parent.width
                text: strings.t("section.background")
              }

              Column {
                width: parent.width
                spacing: Style.space(8)

                ButtonGroup {
                  width: parent.width
                  options: [
                    {
                      value: "theme",
                      label: strings.t("background.theme"),
                      icon: "󰋩"
                    },
                    {
                      value: "video",
                      label: strings.t("background.video"),
                      icon: "󰎁"
                    }
                  ]
                  value: root.backgroundSource
                  onChanged: function (next) {
                    root.setValue("background.source", next);
                  }
                }

                Column {
                  width: parent.width
                  visible: root.backgroundSource === "theme"
                  spacing: Style.space(8)

                  PanelSectionHeader {
                    width: parent.width
                    text: strings.t("background.image")
                  }

                  Dropdown {
                    width: parent.width
                    showLabel: false
                    label: strings.t("background.image")
                    value: root.backgroundImagePath
                    options: root.themeImageOptions
                    fontFamily: Style.font.family
                    onChanged: function (next) {
                      root.setValue("background.imagePath", next);
                    }
                  }

                  Image {
                    width: parent.width
                    height: Style.space(120)
                    fillMode: Image.PreserveAspectCrop
                    source: root.backgroundImagePath.length > 0 ? Commons.Util.fileUrl(root.backgroundImagePath) : Commons.Util.fileUrl(root.stateHome + "/omarchy/current/background")
                    visible: source !== ""
                  }

                  Column {
                    width: parent.width
                    spacing: Style.spacing.xs

                    Text {
                      textFormat: Text.PlainText
                      width: parent.width
                      text: strings.t("motion.blur") + " · " + Commons.I18n.formatNumber(Math.round(blurSlider.liveValue * 100)) + "%"
                      color: Qt.darker(Commons.Color.popups.text, 1.35)
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                    }

                    PanelSlider {
                      id: blurSlider
                      width: parent.width
                      bar: root.bar
                      value: root.blur
                      minimum: 0
                      maximum: 1
                      step: 0.05
                      onReleased: function (next) {
                        root.setValue("background.blur", Math.round(next * 100) / 100);
                      }
                    }
                  }
                }

                Column {
                  width: parent.width
                  visible: root.backgroundSource === "video"
                  spacing: Style.space(8)

                  PanelSectionHeader {
                    width: parent.width
                    text: strings.t("video.kind")
                  }

                  ButtonGroup {
                    width: parent.width
                    options: [
                      {
                        value: "intro",
                        label: strings.t("video.intro"),
                        icon: "󰐊"
                      },
                      {
                        value: "loop",
                        label: strings.t("video.loop"),
                        icon: "󰑖"
                      },
                      {
                        value: "file",
                        label: strings.t("video.file"),
                        icon: "󰈔"
                      }
                    ]
                    value: root.videoKind
                    onChanged: function (next) {
                      root.setValue("background.videoKind", next);
                    }
                  }

                  Dropdown {
                    width: parent.width
                    visible: root.videoKind === "intro" && root.introVideoOptions.length > 0
                    showLabel: false
                    label: strings.t("video.file")
                    value: String(root.videoIndex)
                    options: root.introVideoOptions
                    fontFamily: Style.font.family
                    onChanged: function (next) {
                      root.setValue("background.videoIndex", Number(next));
                    }
                  }

                  Text {
                    textFormat: Text.PlainText
                    width: parent.width
                    visible: root.backgroundSource === "video" && root.selectedVideoName.length > 0
                    text: strings.t("video.selected") + ": " + root.selectedVideoName
                    color: Qt.darker(Commons.Color.popups.text, 1.35)
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                    elide: Text.ElideMiddle
                  }

                  NumberField {
                    id: indexField
                    visible: root.videoKind !== "file"
                    width: parent.width
                    fieldWidth: parent.width
                    label: strings.t("video.index")
                    value: root.videoIndex
                    from: 0
                    to: 99
                    stepSize: 1
                    onModified: function (next) {
                      if (next !== root.videoIndex)
                        root.setValue("background.videoIndex", next);
                    }
                  }

                  Text {
                    visible: root.videoKind !== "file"
                    textFormat: Text.PlainText
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: strings.t("video.indexHint")
                    color: Qt.darker(Commons.Color.popups.text, 1.35)
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                  }

                  Column {
                    width: parent.width
                    visible: root.videoKind === "file"
                    spacing: Style.space(4)

                    Text {
                      textFormat: Text.PlainText
                      width: parent.width
                      text: strings.t("video.path")
                      color: Qt.darker(Commons.Color.popups.text, 1.35)
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                    }

                    TextField {
                      id: pathField
                      width: parent.width
                      text: root.videoPath
                      placeholderText: strings.t("video.pathPlaceholder")
                      onEditingFinished: {
                        if (text !== root.videoPath)
                          root.setValue("background.videoPath", text);
                      }
                    }

                    Text {
                      textFormat: Text.PlainText
                      width: parent.width
                      wrapMode: Text.WordWrap
                      text: strings.t("video.pathHint")
                      color: Qt.darker(Commons.Color.popups.text, 1.35)
                      font.family: Style.font.family
                      font.pixelSize: Style.font.bodySmall
                    }
                  }
                }
              }
            }
          }

          Column {
            width: column.width
            visible: keyCatcher.activeTab === "widgets"
            spacing: Style.space(8)

            PanelSectionHeader {
              width: parent.width
              text: strings.t("section.widgets")
            }

            Text {
              textFormat: Text.PlainText
              width: parent.width
              wrapMode: Text.WordWrap
              text: strings.t("widgets.hint")
              color: Qt.darker(Commons.Color.popups.text, 1.35)
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }

            Button {
              width: parent.width
              text: strings.t("widgets.reset")
              fontFamily: Style.font.family
              foreground: Commons.Color.popups.text
              bordered: true
              focusable: true
              onClicked: root.resetWidgets()
            }

            Repeater {
              model: root.widgetTypes
              delegate: Row {
                id: widgetRow
                width: parent.width
                spacing: Style.space(2)

                property string widgetType: modelData
                property var entry: Widgets.find(root.effectiveWidgets(), widgetType)
                property bool enabled: Widgets.isEnabled(entry)
                property string zone: entry ? String(entry.zone || "bottom-center") : Widgets.defaultZone(widgetType)
                property int fontPx: entry && entry.fontPx ? Number(entry.fontPx) : 0
                property string color: entry && entry.color ? String(entry.color) : ""

                ToggleSwitch {
                  anchors.verticalCenter: parent.verticalCenter
                  checked: widgetRow.enabled
                  interactive: true
                  trackHeight: 18
                  foreground: Commons.Color.popups.text
                  accent: Commons.Color.accent
                  onToggled: root.saveWidgets(Widgets.setEnabled(root.effectiveWidgets(), widgetRow.widgetType, !widgetRow.enabled, Presets.defaultWidgets))
                }

                Text {
                  anchors.verticalCenter: parent.verticalCenter
                  width: 96
                  textFormat: Text.PlainText
                  elide: Text.ElideRight
                  text: strings.t("widget." + widgetRow.widgetType)
                  color: widgetRow.enabled ? Commons.Color.popups.text : Qt.darker(Commons.Color.popups.text, 1.8)
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }

                Dropdown {
                  width: 122
                  showLabel: false
                  label: strings.t("widget.zone")
                  value: widgetRow.zone
                  options: root.zoneOptions
                  fontFamily: Style.font.family
                  onChanged: function (next) {
                    root.saveWidgets(Widgets.setZone(root.effectiveWidgets(), widgetRow.widgetType, next, Presets.defaultWidgets));
                  }
                }

                NumberField {
                  width: 66
                  fieldWidth: 66
                  label: ""
                  value: widgetRow.fontPx
                  from: 0
                  to: 300
                  stepSize: 2
                  foreground: Commons.Color.popups.text
                  accent: Commons.Color.accent
                  onModified: function (next) {
                    root.saveWidgets(Widgets.setFontPx(root.effectiveWidgets(), widgetRow.widgetType, next, Presets.defaultWidgets));
                  }
                }

                Dropdown {
                  width: 112
                  showLabel: false
                  label: strings.t("widget.color")
                  value: widgetRow.color
                  options: root.colorOptions
                  fontFamily: Style.font.family
                  onChanged: function (next) {
                    root.saveWidgets(Widgets.setColor(root.effectiveWidgets(), widgetRow.widgetType, next, Presets.defaultWidgets));
                  }
                }
              }
            }
          }

          Column {
            width: column.width
            visible: keyCatcher.activeTab === "appearance"
            spacing: Style.space(8)

            PanelSectionHeader {
              width: parent.width
              text: strings.t("section.motion")
            }

            Toggle {
              width: parent.width
              label: strings.t("motion.animations")
              description: strings.t("motion.animationsHint")
              checked: root.animationsEnabled
              foreground: Commons.Color.popups.text
              accent: Commons.Color.accent
              onClicked: root.setValue("animations.enabled", !root.animationsEnabled)
            }

            Toggle {
              width: parent.width
              label: strings.t("motion.glint")
              description: strings.t("motion.glintHint")
              checked: root.glintEnabled
              foreground: Commons.Color.popups.text
              accent: Commons.Color.accent
              onClicked: root.setValue("animations.glint", !root.glintEnabled)
            }

            Toggle {
              width: parent.width
              label: strings.t("motion.scrim")
              description: strings.t("motion.scrimHint")
              checked: root.scrimEnabled
              foreground: Commons.Color.popups.text
              accent: Commons.Color.accent
              onClicked: root.setValue("background.scrim", !root.scrimEnabled)
            }

            Toggle {
              width: parent.width
              label: strings.t("clock.seconds")
              checked: root.secondsEnabled
              foreground: Commons.Color.popups.text
              accent: Commons.Color.accent
              onClicked: root.setValue("clock.seconds", !root.secondsEnabled)
            }

            Column {
              width: parent.width
              spacing: Style.spacing.xs

              Text {
                textFormat: Text.PlainText
                width: parent.width
                text: strings.t("motion.fade") + " · " + Commons.I18n.formatNumber(Math.round(fadeSlider.liveValue))
                color: Qt.darker(Commons.Color.popups.text, 1.35)
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
              }

              PanelSlider {
                id: fadeSlider
                width: parent.width
                bar: root.bar
                value: root.fade
                minimum: 0
                maximum: 2000
                step: 20
                integer: true
                onReleased: function (next) {
                  root.setValue("animations.fade", Math.round(next));
                }
              }
            }

            Column {
              width: parent.width
              spacing: Style.spacing.xs

              Text {
                textFormat: Text.PlainText
                width: parent.width
                text: strings.t("motion.dim") + " · " + Commons.I18n.formatNumber(Math.round(dimSlider.liveValue * 100)) + "%"
                color: Qt.darker(Commons.Color.popups.text, 1.35)
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
              }

              PanelSlider {
                id: dimSlider
                width: parent.width
                bar: root.bar
                value: root.dim
                minimum: 0
                maximum: 1
                step: 0.05
                onReleased: function (next) {
                  root.setValue("background.dim", Math.round(next * 100) / 100);
                }
              }
            }
          }

          Column {
            width: column.width
            visible: keyCatcher.activeTab === "display"
            spacing: Style.space(4)

            PanelSectionHeader {
              width: parent.width
              text: strings.t("section.display")
            }

            ButtonGroup {
              width: parent.width
              options: [
                {
                  value: "30",
                  label: strings.t("display.blank30s"),
                  icon: "󰼯"
                },
                {
                  value: "60",
                  label: strings.t("display.blank1m"),
                  icon: "󰼮"
                },
                {
                  value: "180",
                  label: strings.t("display.blank3m"),
                  icon: "󰼭"
                },
                {
                  value: "300",
                  label: strings.t("display.blank5m"),
                  icon: "󰼬"
                }
              ]
              value: root.blankCustom ? "" : String(root.blankSeconds)
              onChanged: function (next) {
                root.setValue("display.blankCustom", false);
                root.setValue("display.blankAfterSeconds", Number(next));
              }
            }

            Toggle {
              width: parent.width
              label: strings.t("display.blankCustom")
              description: strings.t("display.blankCustomHint")
              checked: root.blankCustom
              foreground: Commons.Color.popups.text
              accent: Commons.Color.accent
              onClicked: root.setValue("display.blankCustom", !root.blankCustom)
            }

            NumberField {
              id: blankField
              width: parent.width
              fieldWidth: parent.width
              visible: root.blankCustom
              label: strings.t("display.blank")
              value: root.blankSeconds
              from: 0
              to: 86400
              stepSize: 30
              onModified: function (next) {
                if (next !== root.blankSeconds)
                  root.setValue("display.blankAfterSeconds", next);
              }
            }

            Text {
              textFormat: Text.PlainText
              width: parent.width
              wrapMode: Text.WordWrap
              text: strings.t("display.blankHint")
              color: Qt.darker(Commons.Color.popups.text, 1.35)
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }
          }

          Column {
            width: column.width
            visible: keyCatcher.activeTab === "password"
            spacing: Style.space(8)

            PanelSectionHeader {
              width: parent.width
              text: strings.t("section.password")
            }

            Text {
              textFormat: Text.PlainText
              width: parent.width
              wrapMode: Text.WordWrap
              text: strings.t("password.hint")
              color: Qt.darker(Commons.Color.popups.text, 1.35)
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }

            Dropdown {
              width: parent.width
              showLabel: false
              label: strings.t("password.style")
              value: root.passwordStyle
              options: root.passwordStyleOptions
              fontFamily: Style.font.family
              onChanged: function (next) { root.setValue("password.style", next); }
            }

            Row {
              width: parent.width
              spacing: Style.space(8)
              NumberField {
                width: parent.width / 2 - Style.space(4)
                fieldWidth: parent.width / 2 - Style.space(4)
                label: strings.t("password.width")
                value: root.passwordWidth
                from: 200
                to: 1200
                stepSize: 10
                onModified: function (next) { if (next !== root.passwordWidth) root.setValue("password.width", next); }
              }
              NumberField {
                width: parent.width / 2 - Style.space(4)
                fieldWidth: parent.width / 2 - Style.space(4)
                label: strings.t("password.height")
                value: root.passwordHeight
                from: 32
                to: 200
                stepSize: 4
                onModified: function (next) { if (next !== root.passwordHeight) root.setValue("password.height", next); }
              }
            }

            Row {
              width: parent.width
              spacing: Style.space(8)
              NumberField {
                width: parent.width / 2 - Style.space(4)
                fieldWidth: parent.width / 2 - Style.space(4)
                label: strings.t("password.radius")
                value: root.passwordRadius
                from: -1
                to: 200
                stepSize: 1
                onModified: function (next) { if (next !== root.passwordRadius) root.setValue("password.radius", next); }
              }
              NumberField {
                width: parent.width / 2 - Style.space(4)
                fieldWidth: parent.width / 2 - Style.space(4)
                label: strings.t("password.borderWidth")
                value: root.passwordBorderWidth
                from: -1
                to: 12
                stepSize: 1
                onModified: function (next) { if (next !== root.passwordBorderWidth) root.setValue("password.borderWidth", next); }
              }
            }

            Row {
              width: parent.width
              spacing: Style.space(8)
              NumberField {
                width: parent.width / 2 - Style.space(4)
                fieldWidth: parent.width / 2 - Style.space(4)
                label: strings.t("password.padding")
                value: root.passwordPadding
                from: 0
                to: 60
                stepSize: 1
                onModified: function (next) { if (next !== root.passwordPadding) root.setValue("password.padding", next); }
              }
              Column {
                width: parent.width / 2 - Style.space(4)
                spacing: Style.space(2)
                Text { text: strings.t("password.fontScale"); color: Qt.darker(Commons.Color.popups.text,1.35); font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
                PanelSlider {
                  width: parent.width
                  bar: root.bar
                  value: root.passwordFontScale
                  minimum: 0.5
                  maximum: 2
                  step: 0.05
                  onReleased: function (next) { root.setValue("password.fontScale", Math.round(next * 100) / 100); }
                }
              }
            }

            Column {
              width: parent.width
              spacing: Style.space(6)
              PanelSectionHeader { width: parent.width; text: strings.t("password.colors") }

              Row {
                width: parent.width
                spacing: Style.space(8)
                Column {
                  width: parent.width / 2 - Style.space(4); spacing: Style.space(2)
                  Text { text: strings.t("password.background"); color: Qt.darker(Commons.Color.popups.text,1.35); font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
                  TextField { width: parent.width; text: root.passwordBackgroundColor; placeholderText: strings.t("password.themeColor"); onEditingFinished: { if (text !== root.passwordBackgroundColor) root.setValue("password.background", text); } }
                }
                Column {
                  width: parent.width / 2 - Style.space(4); spacing: Style.space(2)
                  Text { text: strings.t("password.borderColor"); color: Qt.darker(Commons.Color.popups.text,1.35); font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
                  TextField { width: parent.width; text: root.passwordBorderColorValue; placeholderText: strings.t("password.themeColor"); onEditingFinished: { if (text !== root.passwordBorderColorValue) root.setValue("password.borderColor", text); } }
                }
              }

              Row {
                width: parent.width
                spacing: Style.space(8)
                Column {
                  width: parent.width / 2 - Style.space(4); spacing: Style.space(2)
                  Text { text: strings.t("password.textColor"); color: Qt.darker(Commons.Color.popups.text,1.35); font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
                  TextField { width: parent.width; text: root.passwordTextColorValue; placeholderText: strings.t("password.themeColor"); onEditingFinished: { if (text !== root.passwordTextColorValue) root.setValue("password.textColor", text); } }
                }
                Column {
                  width: parent.width / 2 - Style.space(4); spacing: Style.space(2)
                  Text { text: strings.t("password.placeholderColor"); color: Qt.darker(Commons.Color.popups.text,1.35); font.family: Style.font.family; font.pixelSize: Style.font.bodySmall }
                  TextField { width: parent.width; text: root.passwordPlaceholderColorValue; placeholderText: strings.t("password.themeColor"); onEditingFinished: { if (text !== root.passwordPlaceholderColorValue) root.setValue("password.placeholderColor", text); } }
                }
              }
            }
          }

          Column {
            id: vendorsTab
            width: column.width
            visible: keyCatcher.activeTab === "vendors"
            spacing: Style.space(8)

            readonly property var currentVendor: root.activeVendorObj()
            readonly property var currentStyle: root.activeVendorStyleObj()
            readonly property bool supportsHour: !!(currentStyle ? currentStyle.supportsHour : (currentVendor && currentVendor.supportsHour))
            readonly property bool hasCustomizations: !!(currentStyle && currentStyle.hasCustomizations)

            PanelSectionHeader {
              width: parent.width
              text: strings.t("section.vendors")
            }

            Text {
              textFormat: Text.PlainText
              width: parent.width
              wrapMode: Text.WordWrap
              text: strings.t("vendors.hint")
              color: Qt.darker(Commons.Color.popups.text, 1.35)
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }

            Toggle {
              width: parent.width
              label: strings.t("vendors.enable")
              description: strings.t("vendors.enableHint")
              checked: root.vendorEnabled
              foreground: Commons.Color.popups.text
              accent: Commons.Color.accent
              onClicked: root.setValue("vendor.enabled", !root.vendorEnabled)
            }

            Text {
              textFormat: Text.PlainText
              width: parent.width
              wrapMode: Text.WordWrap
              visible: root.vendorCatalog.length === 0
              text: strings.t("vendors.noVendors")
              color: Qt.darker(Commons.Color.popups.text, 1.35)
              font.family: Style.font.family
              font.pixelSize: Style.font.bodySmall
            }

            Column {
              width: parent.width
              visible: root.vendorCatalog.length > 0
              spacing: Style.space(8)

              Text {
                textFormat: Text.PlainText
                width: parent.width
                text: strings.t("vendors.vendor")
                color: Qt.darker(Commons.Color.popups.text, 1.35)
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
              }

              Dropdown {
                width: parent.width
                showLabel: false
                label: strings.t("vendors.vendor")
                value: vendorsTab.currentVendor ? String(vendorsTab.currentVendor.id) : root.vendorId
                options: root.vendorDropdownOptions()
                fontFamily: Style.font.family
                onChanged: function (next) {
                  root.setValue("vendor.id", next);
                  for (var i = 0; i < root.vendorCatalog.length; i++) {
                    if (root.vendorCatalog[i].id === next && root.vendorCatalog[i].styles && root.vendorCatalog[i].styles.length > 0) {
                      root.setValue("vendor.style", String(root.vendorCatalog[i].styles[0].id));
                      break;
                    }
                  }
                }
              }

              Rectangle {
                width: parent.width
                visible: !!vendorsTab.currentVendor
                radius: Style.cornerRadius
                color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.05)
                border.width: Math.max(1, Style.space(1))
                border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.14)
                implicitHeight: vendorMetaCol.implicitHeight + Style.space(12)

                Column {
                  id: vendorMetaCol
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  anchors.margins: Style.space(8)
                  spacing: Style.space(3)

                  Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    text: vendorsTab.currentVendor ? String(vendorsTab.currentVendor.description || "") : ""
                    visible: text.length > 0
                    color: Commons.Color.popups.text
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                  }

                  Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    text: {
                      if (!vendorsTab.currentVendor)
                        return "";
                      var parts = [];
                      if (vendorsTab.currentVendor.author)
                        parts.push(strings.t("vendors.author") + ": " + String(vendorsTab.currentVendor.author));
                      if (vendorsTab.currentVendor.license)
                        parts.push(strings.t("vendors.license") + ": " + String(vendorsTab.currentVendor.license));
                      if (vendorsTab.currentVendor.capabilities && vendorsTab.currentVendor.capabilities.length > 0)
                        parts.push(strings.t("vendors.capabilities") + ": " + vendorsTab.currentVendor.capabilities.join(", "));
                      return parts.join("  ·  ");
                    }
                    color: Qt.darker(Commons.Color.popups.text, 1.35)
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                  }
                }
              }

              Text {
                textFormat: Text.PlainText
                width: parent.width
                text: strings.t("vendors.style")
                color: Qt.darker(Commons.Color.popups.text, 1.35)
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
              }

              Dropdown {
                width: parent.width
                showLabel: false
                label: strings.t("vendors.style")
                value: vendorsTab.currentStyle ? String(vendorsTab.currentStyle.id) : root.vendorStyle
                options: root.vendorStyleDropdownOptions()
                fontFamily: Style.font.family
                onChanged: function (next) {
                  root.setValue("vendor.style", next);
                }
              }

              Column {
                width: parent.width
                visible: vendorsTab.supportsHour
                spacing: Style.space(6)

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  text: strings.t("vendors.hourMode")
                  color: Qt.darker(Commons.Color.popups.text, 1.35)
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }

                ButtonGroup {
                  width: parent.width
                  options: [
                    {
                      value: "auto",
                      label: strings.t("vendors.hourAuto"),
                      icon: "󰔚"
                    },
                    {
                      value: "manual",
                      label: strings.t("vendors.hourManual"),
                      icon: "󰧓"
                    }
                  ]
                  value: root.vendorHourMode
                  onChanged: function (next) {
                    root.setValue("vendor.hourMode", next);
                  }
                }

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  visible: root.vendorHourMode === "auto"
                  text: strings.t("vendors.hourCurrent").arg(Commons.I18n.formatNumber(root.vendorPreviewHour))
                  color: Qt.darker(Commons.Color.popups.text, 1.35)
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }

                Column {
                  width: parent.width
                  visible: root.vendorHourMode === "manual"
                  spacing: Style.spacing.xs

                  Text {
                    textFormat: Text.PlainText
                    width: parent.width
                    text: strings.t("vendors.hourValue").arg(Commons.I18n.formatNumber(Math.round(vendorHourSlider.liveValue)))
                    color: Qt.darker(Commons.Color.popups.text, 1.35)
                    font.family: Style.font.family
                    font.pixelSize: Style.font.bodySmall
                  }

                  PanelSlider {
                    id: vendorHourSlider
                    width: parent.width
                    bar: root.bar
                    value: root.vendorManualHour
                    minimum: 0
                    maximum: 23
                    step: 1
                    integer: true
                    onReleased: function (next) {
                      root.setValue("vendor.manualHour", Math.round(next));
                    }
                  }
                }
              }

              PanelSectionHeader {
                width: parent.width
                text: strings.t("vendors.preview")
                visible: root.vendorPreviewImagePath.length > 0
              }

              Image {
                width: parent.width
                height: Style.space(130)
                fillMode: Image.PreserveAspectCrop
                visible: root.vendorPreviewImagePath.length > 0
                source: root.vendorPreviewImagePath.length > 0 ? Commons.Util.fileUrl(root.vendorPreviewImagePath) : ""
              }

              Text {
                textFormat: Text.PlainText
                width: parent.width
                visible: root.vendorPreviewFileName.length > 0
                elide: Text.ElideMiddle
                text: (vendorsTab.currentVendor ? String(vendorsTab.currentVendor.name) : "") + " · " + (vendorsTab.currentStyle ? String(vendorsTab.currentStyle.label) : "") + " · " + root.vendorPreviewFileName
                color: Qt.darker(Commons.Color.popups.text, 1.35)
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
              }

              Column {
                width: parent.width
                visible: vendorsTab.hasCustomizations
                spacing: Style.space(6)

                Text {
                  textFormat: Text.PlainText
                  width: parent.width
                  wrapMode: Text.WordWrap
                  text: strings.t("vendors.applyHint")
                  color: Qt.darker(Commons.Color.popups.text, 1.35)
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                }

                Button {
                  width: parent.width
                  text: strings.t("vendors.applyCustomizations")
                  fontFamily: Style.font.family
                  foreground: Commons.Color.popups.text
                  bordered: true
                  focusable: true
                  onClicked: {
                    if (vendorsTab.currentVendor && vendorsTab.currentStyle)
                      root.applyVendorCustomizations(vendorsTab.currentVendor.id, vendorsTab.currentStyle.id);
                  }
                }
              }

              Text {
                textFormat: Text.PlainText
                width: parent.width
                wrapMode: Text.WordWrap
                visible: !vendorsTab.hasCustomizations
                text: strings.t("vendors.backgroundOnlyHint")
                color: Qt.darker(Commons.Color.popups.text, 1.35)
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
              }
            }

            Button {
              width: parent.width
              text: strings.t("vendors.refresh")
              fontFamily: Style.font.family
              foreground: Commons.Color.popups.text
              bordered: true
              focusable: true
              onClicked: root.refreshVendors()
            }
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

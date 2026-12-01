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
  readonly property string lockctlPath: Qt.resolvedUrl("lockctl.py").toString().replace(/^file:\/\//, "")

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

  readonly property string model: String(root.cfg.model || "minimal")
  readonly property string backgroundSource: String(root.setting("background", "source", "theme"))
  readonly property bool qylockModel: root.model.indexOf("qy-") === 0
  // A qy-* model defaults to its own artwork; an explicit false still wins.
  readonly property bool qylockArt: root.setting("background", "qylockArt", root.qylockModel) === true
  readonly property string videoKind: String(root.setting("background", "videoKind", "intro"))
  readonly property int videoIndex: Number(root.setting("background", "videoIndex", 0))
  readonly property string videoPath: String(root.setting("background", "videoPath", ""))
  readonly property bool animationsEnabled: root.setting("animations", "enabled", true) === true
  readonly property bool glintEnabled: root.setting("animations", "glint", true) === true
  readonly property bool scrimEnabled: root.setting("background", "scrim", true) === true
  readonly property bool secondsEnabled: root.setting("clock", "seconds", false) === true
  readonly property real dim: Number(root.setting("background", "dim", 0.35))
  readonly property int fade: Number(root.setting("animations", "fade", 220))
  readonly property int blankSeconds: Number(root.setting("display", "blankAfterSeconds", 180))
  readonly property bool blankCustom: root.setting("display", "blankCustom", [30, 60, 180, 300].indexOf(root.blankSeconds) < 0) === true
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

  function modelDescription(key) {
    switch (key) {
    case "classic":
      return strings.t("model.classic.desc");
    case "dashboard":
      return strings.t("model.dashboard.desc");
    case "cinema":
      return strings.t("model.cinema.desc");
    case "status":
      return strings.t("model.status.desc");
    case "qy-material-you":
      return strings.t("model.qy-material-you.desc");
    case "qy-girl-pillow":
      return strings.t("model.qy-girl-pillow.desc");
    case "qy-women-umbrella":
      return strings.t("model.qy-women-umbrella.desc");
    case "qy-man-bicycle":
      return strings.t("model.qy-man-bicycle.desc");
    case "qy-field":
      return strings.t("model.qy-field.desc");
    case "qy-nothing":
      return strings.t("model.qy-nothing.desc");
    case "qy-nier-automata":
      return strings.t("model.qy-nier-automata.desc");
    case "qy-windows7":
      return strings.t("model.qy-windows7.desc");
    default:
      return strings.t("model.minimal.desc");
    }
  }

  function modelCredit(key) {
    return String(key).indexOf("qy-") === 0 ? strings.t("credit.qylock") : "";
  }

  function effectiveWidgets() {
    return Widgets.effective(root.cfg, root.model, Presets.preset);
  }

  function saveWidgets(list) {
    root.setValue("widgets", list);
  }

  function resetWidgets() {
    root.setValue("widgets", null);
  }

  // lockctl.py validates every dotted key, so no UI state can write an
  // unexpected value into the lock config. Writes are queued because Process
  // cannot be restarted while it is still running.
  function setValue(key, value) {
    // Picking a qylock theme turns on its original artwork by default;
    // leaving for a normal model turns it back off. The user can still
    // override the toggle afterwards.
    if (key === "model") {
      root.pendingWrites.push({
        key: "background.qylockArt",
        value: String(value).indexOf("qy-") === 0
      });
    }
    root.pendingWrites.push({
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

  Component.onCompleted: root.reload()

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
      if (["type", "model", "widgets", "qylock", "appearance", "display"].indexOf(name) < 0)
        return "unknown";
      content.activeTab = name === "model" ? "type" : name;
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
    contentWidth: panel.fittedContentWidth(Style.space(560))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(700))

    content: PanelKeyCatcher {
      id: keyCatcher
      property alias pathField: pathField
      property alias blankField: blankField
      property alias panelFlick: flick
      // Every settings group is a tab now, including model and background.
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
            detail: strings.t("hero.currentTheme") + " · " + root.model.toUpperCase()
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
                  iconText: "󰈉"
                  tooltipText: strings.t("action.hidePreview")
                  fontFamily: Style.font.family
                  foreground: Commons.Color.popups.text
                  onClicked: root.hidePreview()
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
                value: "qylock",
                label: strings.t("tab.qylock"),
                icon: "󰨇"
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

            PanelSectionHeader {
              width: parent.width
              text: strings.t("section.model")
            }

            Column {
              width: parent.width
              spacing: Style.space(6)

              ButtonGroup {
                width: parent.width
                options: [
                  {
                    value: "minimal",
                    label: strings.t("model.minimal"),
                    icon: "󰌾"
                  },
                  {
                    value: "classic",
                    label: strings.t("model.classic"),
                    icon: "󰍹"
                  },
                  {
                    value: "dashboard",
                    label: strings.t("model.dashboard"),
                    icon: "󰨇"
                  }
                ]
                value: root.model
                onChanged: function (next) {
                  root.setValue("model", next);
                }
              }

              ButtonGroup {
                width: parent.width
                options: [
                  {
                    value: "cinema",
                    label: strings.t("model.cinema"),
                    icon: "󰎁"
                  },
                  {
                    value: "status",
                    label: strings.t("model.status"),
                    icon: "󰄨"
                  }
                ]
                value: root.model
                onChanged: function (next) {
                  root.setValue("model", next);
                }
              }

              Text {
                textFormat: Text.PlainText
                width: parent.width
                wrapMode: Text.WordWrap
                text: root.modelDescription(root.model)
                color: Qt.darker(Commons.Color.popups.text, 1.35)
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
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
                  onToggled: root.saveWidgets(Widgets.setEnabled(root.effectiveWidgets(), widgetRow.widgetType, !widgetRow.enabled, Presets.preset(root.model)))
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
                    root.saveWidgets(Widgets.setZone(root.effectiveWidgets(), widgetRow.widgetType, next, Presets.preset(root.model)));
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
                    root.saveWidgets(Widgets.setFontPx(root.effectiveWidgets(), widgetRow.widgetType, next, Presets.preset(root.model)));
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
                    root.saveWidgets(Widgets.setColor(root.effectiveWidgets(), widgetRow.widgetType, next, Presets.preset(root.model)));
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
            visible: keyCatcher.activeTab === "qylock"
            spacing: Style.space(8)

            PanelSectionHeader {
              width: parent.width
              text: strings.t("section.qylock")
            }

            Column {
              width: parent.width
              spacing: Style.space(6)

              ButtonGroup {
                width: parent.width
                options: [
                  {
                    value: "qy-material-you",
                    label: strings.t("model.qy-material-you"),
                    icon: "󰏘"
                  },
                  {
                    value: "qy-girl-pillow",
                    label: strings.t("model.qy-girl-pillow"),
                    icon: "󰌾"
                  },
                  {
                    value: "qy-women-umbrella",
                    label: strings.t("model.qy-women-umbrella"),
                    icon: "󰨇"
                  }
                ]
                value: root.model
                onChanged: function (next) {
                  root.setValue("model", next);
                }
              }

              ButtonGroup {
                width: parent.width
                options: [
                  {
                    value: "qy-man-bicycle",
                    label: strings.t("model.qy-man-bicycle"),
                    icon: "󰍹"
                  },
                  {
                    value: "qy-field",
                    label: strings.t("model.qy-field"),
                    icon: "󰎁"
                  },
                  {
                    value: "qy-nothing",
                    label: strings.t("model.qy-nothing"),
                    icon: "󰒓"
                  }
                ]
                value: root.model
                onChanged: function (next) {
                  root.setValue("model", next);
                }
              }

              ButtonGroup {
                width: parent.width
                options: [
                  {
                    value: "qy-nier-automata",
                    label: strings.t("model.qy-nier-automata"),
                    icon: "󰄨"
                  },
                  {
                    value: "qy-windows7",
                    label: strings.t("model.qy-windows7"),
                    icon: "󰋩"
                  }
                ]
                value: root.model
                onChanged: function (next) {
                  root.setValue("model", next);
                }
              }

              Toggle {
                width: parent.width
                label: strings.t("background.qylockArt")
                description: strings.t("background.qylockArtHint")
                checked: root.qylockArt
                foreground: Commons.Color.popups.text
                accent: Commons.Color.accent
                onClicked: root.setValue("background.qylockArt", !root.qylockArt)
              }

              Text {
                textFormat: Text.PlainText
                width: parent.width
                wrapMode: Text.WordWrap
                text: root.modelDescription(root.model)
                color: Qt.darker(Commons.Color.popups.text, 1.35)
                font.family: Style.font.family
                font.pixelSize: Style.font.bodySmall
              }

              Text {
                textFormat: Text.PlainText
                width: parent.width
                wrapMode: Text.WordWrap
                text: strings.t("credit.qylock")
                color: Commons.Color.accent
                font.family: Style.font.family
                font.pixelSize: Style.font.caption
              }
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

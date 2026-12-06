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
  // Omarchy 4.6 injects it; 4.5 does not, so `inTray` also derives it from
  // bar.layoutConfig instead of trusting `inTraySection` alone.
  property bool inTraySection: false
  readonly property bool inTray: root.inTraySection || root.detectTraySection()

  function detectTraySection() {
    if (!root.bar || !root.bar.layoutConfig)
      return false;
    var layout = root.bar.layoutConfig;
    var id = String(root.moduleName || "");
    if (id.length === 0)
      return false;
    var tray = Array.isArray(layout.tray) ? layout.tray : [];
    for (var i = 0; i < tray.length; i++) {
      var entry = tray[i];
      var entryId = typeof entry === "string" ? entry : (entry && entry.id);
      if (String(entryId) === id)
        return true;
    }
    return false;
  }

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
  property string lastAction: ""
  property string lastStatusArg: ""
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

  readonly property bool veilEnabled: root.cfg.enabled !== false
  readonly property string backgroundSource: String(root.setting("background", "source", "theme"))
  readonly property string backgroundTheme: String(root.setting("background", "theme", ""))
  readonly property string videoKind: String(root.setting("background", "videoKind", "intro"))
  readonly property int videoIndex: Number(root.setting("background", "videoIndex", 0))
  readonly property string videoPath: String(root.setting("background", "videoPath", ""))
  readonly property string videoScript: Qt.resolvedUrl("scripts/bash/video-path.sh").toString().replace(/^file:\/\//, "")
  property string selectedVideoName: ""
  property bool selectedVideoQueued: false

  Process {
    id: selectedVideoProc
    stdout: StdioCollector {
      id: selectedVideoStdout
      waitForEnd: true
    }
    onExited: function (exitCode) {
      if (exitCode === 0) {
        var path = String(selectedVideoStdout.text || "").trim();
        var parts = path.split("/");
        root.selectedVideoName = parts.length > 0 ? parts[parts.length - 1] : "";
      }
      if (root.selectedVideoQueued) {
        root.selectedVideoQueued = false;
        root.refreshSelectedVideo();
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
  readonly property string themesScript: Qt.resolvedUrl("scripts/bash/themes.sh").toString().replace(/^file:\/\//, "")
  readonly property string themeManageScript: Qt.resolvedUrl("scripts/bash/theme-manage.sh").toString().replace(/^file:\/\//, "")
  readonly property string themesCatalogScript: Qt.resolvedUrl("scripts/python/themes_catalog.py").toString().replace(/^file:\/\//, "")
  property var installedThemes: []
  property var allInstalledThemes: []
  property var themeCatalog: []
  property bool themeCatalogLoading: false
  property string themeCatalogError: ""
  property bool themeActionBusy: false
  property string themeActionStatus: ""
  readonly property var installedThemeOptions: {
    var opts = [{ value: "", label: strings.t("backdrop.activeTheme"), description: root.themeName.length > 0 ? root.themeName : "" }];
    for (var i = 0; i < root.installedThemes.length; i++)
      opts.push(root.installedThemes[i]);
    return opts;
  }
  readonly property string effectiveThemeFolder: root.backgroundTheme.length > 0 ? root.backgroundTheme : root.inferThemeFolderFromPath(root.backgroundImagePath)
  property bool themeImagesQueued: false
  property bool themeVideosQueued: false
  property bool autoPickFirstThemeImage: false
  property var themeImageOptions: []
  property var themeVideoOptions: []

  Process {
    id: themesListProc
    command: [root.themesScript, "list"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text || "").split("\n");
        var list = [];
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i].trim();
          if (line.length === 0)
            continue;
          var parts = line.split("\t");
          if (parts.length >= 2)
            list.push({ value: parts[0], label: parts[1], description: parts.length >= 3 ? parts[2] : "", origin: parts.length >= 4 ? parts[3] : "system" });
        }
        root.installedThemes = list;
      }
    }
  }

  Process {
    id: allThemesListProc
    command: [root.themesScript, "list-all"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text || "").split("\n");
        var list = [];
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i].trim();
          if (line.length === 0)
            continue;
          var parts = line.split("\t");
          if (parts.length >= 2)
            list.push({ value: parts[0], label: parts[1], description: parts.length >= 3 ? parts[2] : "", origin: parts.length >= 4 ? parts[3] : "system" });
        }
        root.allInstalledThemes = list;
      }
    }
  }

  Process {
    id: themeCatalogProc
    command: ["python3", root.themesCatalogScript]
    stdout: StdioCollector {
      id: themeCatalogStdout
      waitForEnd: true
    }
    onExited: function (exitCode) {
      root.themeCatalogLoading = false;
      try {
        var parsed = JSON.parse(String(themeCatalogStdout.text || "{}"));
        if (parsed && parsed.ok && Array.isArray(parsed.themes)) {
          root.themeCatalog = parsed.themes;
          root.themeCatalogError = "";
          return;
        }
        root.themeCatalogError = parsed && parsed.error ? String(parsed.error) : strings.t("themeManager.catalogError");
      } catch (error) {
        root.themeCatalogError = strings.t("themeManager.catalogError");
      }
    }
  }

  Process {
    id: themeManageProc
    property string actionKind: ""
    property string targetName: ""
    stderr: StdioCollector {
      id: themeManageStderr
      waitForEnd: true
    }
    stdout: StdioCollector {
      id: themeManageStdout
      waitForEnd: true
    }
    onExited: function (exitCode) {
      root.themeActionBusy = false;
      if (exitCode === 0) {
        if (actionKind === "set")
          root.themeActionStatus = strings.t("themeManager.statusApplied").arg(targetName);
        else if (actionKind === "install")
          root.themeActionStatus = strings.t("themeManager.statusInstalled").arg(targetName);
        else if (actionKind === "remove")
          root.themeActionStatus = strings.t("themeManager.statusRemoved").arg(targetName);
        root.statusText = root.themeActionStatus;
        if (actionKind === "remove" && root.backgroundTheme === targetName)
          root.setValue("background.theme", "");
        root.refreshAllThemes();
        root.refreshThemeImages();
        root.refreshThemeVideos();
        root.refreshSelectedVideo();
        if (!backgroundLinkProc.running)
          backgroundLinkProc.running = true;
      } else {
        var err = String(themeManageStderr.text || themeManageStdout.text || "").trim();
        root.themeActionStatus = err.length > 0 ? err.split("\n")[0] : strings.t("themeManager.actionFailed");
        root.statusText = root.themeActionStatus;
      }
    }
  }

  Process {
    id: themeImagesProc
    stdout: StdioCollector {
      id: themeImagesStdout
      waitForEnd: true
    }
    onExited: function (exitCode) {
      if (exitCode === 0) {
        var lines = String(themeImagesStdout.text || "").split("\n");
        var opts = [];
        if (root.effectiveThemeFolder === "" || themeImagesProc.command[2] === "")
          opts.push({ value: "", label: strings.t("background.currentImage") });
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i].trim();
          if (line.length === 0)
            continue;
          var parts = line.split("\t");
          if (parts.length >= 2)
            opts.push({ value: parts[0], label: parts[1] });
        }
        root.themeImageOptions = opts;
        if (root.autoPickFirstThemeImage) {
          root.autoPickFirstThemeImage = false;
          if (opts.length > 0 && opts[0].value !== root.backgroundImagePath)
            root.setValue("background.imagePath", opts[0].value);
        }
      }
      if (root.themeImagesQueued) {
        root.themeImagesQueued = false;
        root.refreshThemeImages();
      }
    }
  }

  Process {
    id: themeVideosProc
    stdout: StdioCollector {
      id: themeVideosStdout
      waitForEnd: true
    }
    onExited: function (exitCode) {
      if (exitCode === 0) {
        var lines = String(themeVideosStdout.text || "").split("\n");
        var opts = [];
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i].trim();
          if (line.length === 0)
            continue;
          var parts = line.split("\t");
          if (parts.length >= 2)
            opts.push({ value: parts[0], label: parts[1] });
        }
        root.themeVideoOptions = opts;
        if (root.videoKind !== "file" && opts.length > 0 && root.videoIndex >= opts.length)
          root.setValue("background.videoIndex", 0);
      }
      if (root.themeVideosQueued) {
        root.themeVideosQueued = false;
        root.refreshThemeVideos();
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
  readonly property real vendorLoopInterval: Number(root.setting("vendor", "loopInterval", 0.5))
  readonly property string vendorLoopTransition: String(root.setting("vendor", "loopTransition", "fade"))
  readonly property var loopTransitionOptions: [
    { value: "fade", label: strings.t("vendors.transition.fade") },
    { value: "zoom", label: strings.t("vendors.transition.zoom") },
    { value: "slide-left", label: strings.t("vendors.transition.slideLeft") },
    { value: "slide-up", label: strings.t("vendors.transition.slideUp") },
    { value: "none", label: strings.t("vendors.transition.none") }
  ]
  property var vendorCatalog: []
  property int vendorCurrentHour: new Date().getHours()
  property string vendorPreviewImagePath: ""
  property int vendorPreviewHour: 12
  property string vendorPreviewFileName: ""
  property bool vendorPreviewQueued: false
  property var vendorPreviewFrames: []
  property int vendorPreviewLoopIndex: 0
  property string vendorPreviewLoopKey: ""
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
      opts.push({ value: String(s.id), label: String(s.label || s.id), description: String(s.description || "") });
    }
    return opts;
  }

  function inferThemeFolderFromPath(path) {
    var m = String(path || "").match(/\/themes\/([^\/]+)\/backgrounds\//);
    return m ? m[1] : "";
  }

  function refreshThemeImages(folder) {
    if (themeImagesProc.running) {
      root.themeImagesQueued = true;
      return;
    }
    root.themeImagesQueued = false;
    var target = folder !== undefined ? String(folder) : root.effectiveThemeFolder;
    themeImagesProc.command = [root.themesScript, "images", target];
    themeImagesProc.running = true;
  }

  function refreshThemeVideos(folder) {
    if (themeVideosProc.running) {
      root.themeVideosQueued = true;
      return;
    }
    root.themeVideosQueued = false;
    var target = folder !== undefined ? String(folder) : root.effectiveThemeFolder;
    var kind = root.videoKind === "loop" ? "loop" : "intro";
    themeVideosProc.command = [root.themesScript, "videos", kind, target];
    themeVideosProc.running = true;
  }

  function refreshSelectedVideo(folder) {
    if (selectedVideoProc.running) {
      root.selectedVideoQueued = true;
      return;
    }
    root.selectedVideoQueued = false;
    var target = folder !== undefined ? String(folder) : root.effectiveThemeFolder;
    selectedVideoProc.command = [root.videoScript, root.videoKind, String(root.videoIndex), root.videoPath, target];
    selectedVideoProc.running = true;
  }

  function selectThemeFolder(folder) {
    var next = String(folder || "");
    if (next === root.backgroundTheme && next === root.effectiveThemeFolder)
      return;
    root.setValue("background.theme", next);
    root.autoPickFirstThemeImage = true;
    root.refreshThemeImages(next);
    root.refreshThemeVideos(next);
    root.refreshSelectedVideo(next);
  }

  function openFileChooser(mode, title, currentPath, onPicked) {
    var content = panel.loadedContent;
    if (content && content.fileChooser)
      content.fileChooser.openFor(mode, title, currentPath, onPicked);
  }

  function openThemeManager() {
    var content = panel.loadedContent;
    if (content && content.themeManager)
      content.themeManager.openDialog();
  }

  function refreshAllThemes() {
    if (!themesListProc.running)
      themesListProc.running = true;
    if (!allThemesListProc.running)
      allThemesListProc.running = true;
  }

  function isThemeInstalled(slug) {
    var s = String(slug || "").toLowerCase();
    for (var i = 0; i < root.allInstalledThemes.length; i++) {
      if (String(root.allInstalledThemes[i].value).toLowerCase() === s)
        return true;
    }
    return false;
  }

  function fetchThemeCatalog() {
    if (themeCatalogProc.running)
      return;
    root.themeCatalogLoading = true;
    root.themeCatalogError = "";
    themeCatalogProc.running = true;
  }

  function applySystemTheme(folder) {
    if (root.themeActionBusy)
      return;
    var target = String(folder || "");
    if (target.length === 0)
      return;
    root.themeActionBusy = true;
    root.themeActionStatus = strings.t("themeManager.statusApplying").arg(target);
    themeManageProc.actionKind = "set";
    themeManageProc.targetName = target;
    themeManageProc.command = [root.themeManageScript, "set", target];
    themeManageProc.running = true;
  }

  function deriveThemeSlug(url) {
    var clean = String(url || "").trim().split(/[?#]/)[0].replace(/\/+$/, "");
    var slash = clean.lastIndexOf("/");
    var base = slash >= 0 ? clean.slice(slash + 1) : clean;
    if (base.toLowerCase().endsWith(".git"))
      base = base.slice(0, -4);
    return base.replace(/^omarchy-/i, "").replace(/-theme$/i, "").toLowerCase();
  }

  function installSystemTheme(url, label) {
    if (root.themeActionBusy)
      return false;
    var repoUrl = String(url || "").trim();
    if (repoUrl.length === 0)
      return false;
    var slug = root.deriveThemeSlug(repoUrl);
    if (slug.length === 0) {
      root.themeActionStatus = strings.t("themeManager.actionFailed");
      root.statusText = root.themeActionStatus;
      return false;
    }
    if (root.isThemeInstalled(slug)) {
      root.themeActionStatus = strings.t("themeManager.statusAlreadyInstalled").arg(slug);
      root.statusText = root.themeActionStatus;
      return false;
    }
    root.themeActionBusy = true;
    root.themeActionStatus = strings.t("themeManager.statusInstalling").arg(String(label || repoUrl));
    themeManageProc.actionKind = "install";
    themeManageProc.targetName = String(label || repoUrl);
    themeManageProc.command = [root.themeManageScript, "install", repoUrl];
    themeManageProc.running = true;
    return true;
  }

  function removeSystemTheme(folder) {
    if (root.themeActionBusy)
      return;
    var target = String(folder || "");
    if (target.length === 0)
      return;
    root.themeActionBusy = true;
    root.themeActionStatus = strings.t("themeManager.statusRemoving").arg(target);
    themeManageProc.actionKind = "remove";
    themeManageProc.targetName = target;
    themeManageProc.command = [root.themeManageScript, "remove", target];
    themeManageProc.running = true;
  }

  function refreshVendors() {
    if (!vendorListProc.running)
      vendorListProc.running = true;
  }

  function refreshVendorPreview() {
    if (!root.vendorId || root.vendorId.length === 0)
      return;
    var loopKey = root.vendorId + ":" + root.vendorStyle + ":" + root.vendorHourMode;
    if (root.vendorHourMode === "loop" && loopKey === root.vendorPreviewLoopKey && root.vendorPreviewFrames.length > 0)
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
    var styleObj = root.activeVendorStyleObj();
    var styleLabel = styleObj ? String(styleObj.label || styleId || "") : String(styleId || "");
    root.pendingWrites.push({
      action: "apply-vendor",
      key: "vendor",
      vendorId: String(vendorId || ""),
      styleId: String(styleId || ""),
      statusArg: styleLabel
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
    root.lastAction = next.action;
    root.lastStatusArg = String(next.statusArg || "");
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
    var toTray = !root.inTray;
    root.runAction(["omarchy", "bar", "move", String(root.moduleName || "veil"), toTray ? "tray" : "right"], strings.t(toTray ? "status.movedTray" : "status.movedBar"));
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
      if (code === 0 && root.lastAction === "apply-vendor" && root.lastStatusArg.length > 0)
        root.statusText = strings.t("vendors.applied").arg(root.lastStatusArg);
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
    root.refreshThemeImages();
    root.refreshThemeVideos();
    root.refreshSelectedVideo();
    if (!themesListProc.running)
      themesListProc.running = true;
  }

  onBackgroundThemeChanged: {
    root.refreshThemeImages();
    root.refreshThemeVideos();
    root.refreshSelectedVideo();
  }
  onVideoKindChanged: {
    root.refreshThemeVideos();
    root.refreshSelectedVideo();
  }
  onVideoIndexChanged: root.refreshSelectedVideo()
  onVideoPathChanged: root.refreshSelectedVideo()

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
            var mode = String(parsed.hourMode || "auto");
            var key = String(parsed.vendorId || "") + ":" + String(parsed.styleId || "") + ":" + mode;
            if (mode === "loop" && Array.isArray(parsed.frames) && parsed.frames.length > 0) {
              root.vendorPreviewFrames = parsed.frames;
              root.vendorPreviewLoopIndex = 0;
              root.vendorPreviewLoopKey = key;
            } else {
              root.vendorPreviewFrames = [];
              root.vendorPreviewLoopIndex = 0;
              root.vendorPreviewLoopKey = "";
            }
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

  Timer {
    id: vendorPreviewLoopTimer
    interval: {
      var sec = Number(root.vendorLoopInterval);
      if (!isFinite(sec))
        sec = 0.5;
      return Math.max(100, Math.min(60000, Math.round(sec * 1000)));
    }
    repeat: true
    running: root.opened && root.vendorEnabled && root.vendorHourMode === "loop" && root.vendorPreviewFrames.length > 1
    onTriggered: {
      if (!root.vendorPreviewFrames || root.vendorPreviewFrames.length < 2)
        return;
      root.vendorPreviewLoopIndex = (root.vendorPreviewLoopIndex + 1) % root.vendorPreviewFrames.length;
      var frame = root.vendorPreviewFrames[root.vendorPreviewLoopIndex];
      if (!frame || !frame.path)
        return;
      var path = String(frame.path);
      var parts = path.split("/");
      root.vendorPreviewImagePath = path;
      root.vendorPreviewHour = Number(frame.hour !== undefined ? frame.hour : 0);
      root.vendorPreviewFileName = parts.length > 0 ? parts[parts.length - 1] : "";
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
    root.refreshAllThemes();
    root.refreshThemeImages();
    root.refreshThemeVideos();
    root.refreshSelectedVideo();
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
      return root.inTray ? "tray" : "bar";
    }
    function tab(): string {
      return panel.loadedContent ? panel.loadedContent.activeTab : "";
    }
    function setTab(name: string): string {
      var content = panel.loadedContent;
      if (!content)
        return "closed";
      var mapped = name;
      if (name === "type" || name === "vendors")
        mapped = "backdrop";
      else if (name === "password" || name === "user") {
        mapped = "login";
        if (content.loginTabRef)
          content.loginTabRef.subTab = name;
      } else if (name === "appearance" || name === "display")
        mapped = "behavior";
      if (["backdrop", "login", "widgets", "behavior"].indexOf(mapped) < 0)
        return "unknown";
      content.activeTab = mapped;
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
    useActiveColor: false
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
    contentWidth: panel.fittedContentWidth(Style.space(640))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(720))

    content: PanelKeyCatcher {
      id: keyCatcher
      property alias panelFlick: flick
      property alias loginTabRef: loginTab
      property alias fileChooser: fileChooserDialog
      property alias themeManager: themeManagerDialog
      property string activeTab: "backdrop"
      implicitHeight: column.implicitHeight
      anchors.fill: parent
      blocked: fileChooserDialog.opened || themeManagerDialog.opened || backdropTab.inputFocused || loginTab.inputFocused || widgetsTab.inputFocused || behaviorTab.inputFocused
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
            detail: root.themeName.length > 0 ? root.themeName : ""
            iconOpacity: root.veilEnabled ? 1.0 : 0.45
            meta: {
              if (!root.veilEnabled)
                return strings.t("veil.defaultActiveMeta");
              if (root.vendorEnabled) {
                var styleObj = root.activeVendorStyleObj();
                return strings.t("tab.vendors") + " · " + (styleObj ? styleObj.label : root.vendorStyle);
              }
              if (root.backgroundSource === "video")
                return strings.t("background.video") + (root.selectedVideoName.length > 0 ? " · " + root.selectedVideoName : "");
              return strings.t("background.theme") + (root.selectedImageName.length > 0 ? " · " + root.selectedImageName : "");
            }
            iconComponent: Component {
              Text {
                textFormat: Text.PlainText
                text: "󰌾"
                color: Commons.Color.popups.text
                font.family: Style.font.family
                font.pixelSize: Style.font.display
              }
            }
            trailingControl: Component {
              Row {
                spacing: Style.space(8)

                PanelActionButton {
                  anchors.verticalCenter: parent.verticalCenter
                  iconText: "󰈈"
                  tooltipText: strings.t("action.preview")
                  fontFamily: Style.font.family
                  fontSize: Style.font.subtitle * 1.5
                  foreground: Commons.Color.popups.text
                  onClicked: root.preview()
                }

                PanelActionButton {
                  anchors.verticalCenter: parent.verticalCenter
                  iconText: "󰑐"
                  tooltipText: strings.t("action.reload")
                  fontFamily: Style.font.family
                  fontSize: Style.font.subtitle * 1.5
                  foreground: Commons.Color.popups.text
                  onClicked: root.reload()
                }

                PanelActionButton {
                  anchors.verticalCenter: parent.verticalCenter
                  iconText: root.inTray ? "󱊔" : "󰌾"
                  tooltipText: root.inTray ? strings.t("action.barHint") : strings.t("action.trayHint")
                  fontFamily: Style.font.family
                  fontSize: Style.font.subtitle * 1.5
                  foreground: Commons.Color.popups.text
                  onClicked: root.toggleLocation()
                }

                ToggleSwitch {
                  id: veilEnableSwitch
                  anchors.verticalCenter: parent.verticalCenter
                  checked: root.veilEnabled
                  interactive: true
                  foreground: Commons.Color.popups.text
                  accent: Commons.Color.accent
                  onToggled: root.setValue("enabled", !root.veilEnabled)

                  PanelToolTip {
                    visible: veilEnableSwitch.containsMouse
                    text: root.veilEnabled ? strings.t("veil.enabledTooltip") : strings.t("veil.disabledTooltip")
                  }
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
              { value: "backdrop", label: strings.t("tab.backdrop"), icon: "󰨇" },
              { value: "login", label: strings.t("tab.login"), icon: "󰌾" },
              { value: "widgets", label: strings.t("tab.widgets"), icon: "󰓚" },
              { value: "behavior", label: strings.t("tab.behavior"), icon: "󰍹" }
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

          BackdropTab {
            id: backdropTab
            width: column.width
            visible: keyCatcher.activeTab === "backdrop"
            opacity: root.veilEnabled ? 1.0 : 0.58
            panelRoot: root
            strings: root.translations
          }

          LoginTab {
            id: loginTab
            width: column.width
            visible: keyCatcher.activeTab === "login"
            opacity: root.veilEnabled ? 1.0 : 0.58
            panelRoot: root
            strings: root.translations
          }

          WidgetsTab {
            id: widgetsTab
            width: column.width
            visible: keyCatcher.activeTab === "widgets"
            opacity: root.veilEnabled ? 1.0 : 0.58
            panelRoot: root
            strings: root.translations
          }

          BehaviorTab {
            id: behaviorTab
            width: column.width
            visible: keyCatcher.activeTab === "behavior"
            opacity: root.veilEnabled ? 1.0 : 0.58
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

      FileChooserDialog {
        id: fileChooserDialog
        strings: root.translations
      }

      ThemeManagerDialog {
        id: themeManagerDialog
        panelRoot: root
        strings: root.translations
      }
    }
  }
}

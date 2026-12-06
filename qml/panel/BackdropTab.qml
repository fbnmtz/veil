import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
  id: root

  property var panelRoot: null
  property var strings: null
  readonly property bool inputFocused: themePicker.popupOpen || themeImagePicker.popupOpen || vendorStyleDropdown.popupOpen

  readonly property string activeMode: {
    if (!root.panelRoot)
      return "theme";
    return root.panelRoot.vendorEnabled ? "vendor" : "theme";
  }

  readonly property bool isVideoMedia: root.panelRoot ? (!root.panelRoot.vendorEnabled && root.panelRoot.backgroundSource === "video") : false
  readonly property var currentVendor: root.panelRoot ? root.panelRoot.activeVendorObj() : null
  readonly property var currentStyle: root.panelRoot ? root.panelRoot.activeVendorStyleObj() : null
  readonly property bool supportsHour: !!(currentStyle ? currentStyle.supportsHour : (currentVendor && currentVendor.supportsHour))
  readonly property bool hasCustomizations: !!(currentStyle && currentStyle.hasCustomizations)
  property string pendingStyleId: ""
  readonly property string activeStyleId: root.pendingStyleId.length > 0
    ? root.pendingStyleId
    : (root.currentStyle ? String(root.currentStyle.id) : (root.panelRoot ? root.panelRoot.vendorStyle : ""))

  Connections {
    target: root.panelRoot
    function onVendorStyleChanged() {
      if (root.panelRoot && root.panelRoot.vendorStyle === root.pendingStyleId)
        root.pendingStyleId = "";
    }
    function onVendorIdChanged() {
      root.pendingStyleId = "";
    }
  }

  function stepVendorStyle(delta) {
    if (!root.panelRoot)
      return;
    var options = root.panelRoot.vendorStyleDropdownOptions();
    if (!options || options.length < 2)
      return;
    var currentId = root.activeStyleId;
    var idx = -1;
    for (var i = 0; i < options.length; i++) {
      if (String(options[i].value) === currentId) {
        idx = i;
        break;
      }
    }
    if (idx < 0)
      idx = 0;
    var nextIdx = (idx + delta + options.length) % options.length;
    var nextId = String(options[nextIdx].value);
    root.pendingStyleId = nextId;
    root.panelRoot.setValue("vendor.style", nextId);
  }

  spacing: Style.space(8)

  // Top-level backdrop source: Theme (with Image or Video sub-item) | Vendor
  ButtonGroup {
    width: parent.width
    options: [
      { value: "theme", label: root.strings ? root.strings.t("background.theme") : "", icon: "󰋩" },
      { value: "vendor", label: root.strings ? root.strings.t("tab.vendors") : "", icon: "󰏖" }
    ]
    value: root.activeMode
    onChanged: function (next) {
      if (!root.panelRoot)
        return;
      root.panelRoot.setValue("vendor.enabled", next === "vendor");
    }
  }

  SectionCard {
    width: parent.width

    Row {
      width: parent.width
      spacing: Style.space(10)

      Column {
        id: previewCol
        width: Math.round((parent.width - Style.space(10)) * 0.44)
        spacing: Style.space(4)

        Rectangle {
          id: previewFrame
          width: parent.width
          height: Style.space(156)
          radius: Style.cornerRadius
          clip: true
          color: Commons.Color.lock.background
          border.width: Math.max(1, Style.space(1))
          border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.14)

          readonly property string targetSource: {
            if (!root.panelRoot)
              return "";
            if (root.activeMode === "vendor" && root.panelRoot.vendorPreviewImagePath.length > 0)
              return Commons.Util.fileUrl(root.panelRoot.vendorPreviewImagePath);
            if (root.panelRoot.backgroundImagePath.length > 0)
              return Commons.Util.fileUrl(root.panelRoot.backgroundImagePath);
            return Commons.Util.fileUrl(root.panelRoot.stateHome + "/omarchy/current/background");
          }
          property int frontSlot: 0
          property string pendingSlot: ""
          property string slot0Source: ""
          property string slot1Source: ""

          function syncPreviewTarget() {
            var next = previewFrame.targetSource;
            if (next.length === 0) {
              previewFrame.slot0Source = "";
              previewFrame.slot1Source = "";
              previewFrame.frontSlot = 0;
              previewFrame.pendingSlot = "";
              return;
            }
            var frontSrc = previewFrame.frontSlot === 0 ? previewFrame.slot0Source : previewFrame.slot1Source;
            if (frontSrc.length === 0) {
              previewFrame.slot0Source = next;
              previewFrame.frontSlot = 0;
              previewFrame.pendingSlot = "";
              return;
            }
            if (frontSrc === next) {
              previewFrame.pendingSlot = "";
              return;
            }
            var back = previewFrame.frontSlot === 0 ? 1 : 0;
            if (back === 0) {
              previewFrame.pendingSlot = "0";
              previewFrame.slot0Source = next;
              if (previewImg0.status === Image.Ready) {
                previewFrame.frontSlot = 0;
                previewFrame.pendingSlot = "";
              }
            } else {
              previewFrame.pendingSlot = "1";
              previewFrame.slot1Source = next;
              if (previewImg1.status === Image.Ready) {
                previewFrame.frontSlot = 1;
                previewFrame.pendingSlot = "";
              }
            }
          }

          onTargetSourceChanged: syncPreviewTarget()
          Component.onCompleted: syncPreviewTarget()

          Image {
            id: previewImg0
            anchors.fill: parent
            z: previewFrame.frontSlot === 0 ? 1 : 0
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize.width: previewFrame.width > 0 ? Math.min(1024, Math.round(previewFrame.width * 2)) : 512
            sourceSize.height: previewFrame.height > 0 ? Math.min(1024, Math.round(previewFrame.height * 2)) : 320
            source: previewFrame.slot0Source
            onStatusChanged: {
              if (status === Image.Ready && previewFrame.pendingSlot === "0") {
                previewFrame.frontSlot = 0;
                previewFrame.pendingSlot = "";
              }
            }
          }

          Image {
            id: previewImg1
            anchors.fill: parent
            z: previewFrame.frontSlot === 1 ? 1 : 0
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize.width: previewFrame.width > 0 ? Math.min(1024, Math.round(previewFrame.width * 2)) : 512
            sourceSize.height: previewFrame.height > 0 ? Math.min(1024, Math.round(previewFrame.height * 2)) : 320
            source: previewFrame.slot1Source
            onStatusChanged: {
              if (status === Image.Ready && previewFrame.pendingSlot === "1") {
                previewFrame.frontSlot = 1;
                previewFrame.pendingSlot = "";
              }
            }
          }

          Rectangle {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: Style.space(6)
            visible: root.isVideoMedia
            radius: Style.cornerRadius
            color: Qt.rgba(0, 0, 0, 0.72)
            implicitWidth: videoBadgeText.implicitWidth + Style.space(10)
            implicitHeight: videoBadgeText.implicitHeight + Style.space(6)

            PlainText {
              id: videoBadgeText
              anchors.centerIn: parent
              color: "#ffffff"
              text: "󰎁 " + (root.panelRoot ? root.panelRoot.videoKind.toUpperCase() : "VIDEO")
            }
          }
        }

        PlainText {
          width: parent.width
          elide: Text.ElideMiddle
          text: {
            if (!root.panelRoot || !root.strings)
              return "";
            if (root.activeMode === "vendor") {
              var s = root.currentStyle ? String(root.currentStyle.label) : root.panelRoot.vendorStyle;
              var suffix = root.supportsHour ? (" · " + Commons.I18n.formatNumber(root.panelRoot.vendorPreviewHour) + ":00") : "";
              return s + suffix;
            }
            if (root.isVideoMedia)
              return root.panelRoot.selectedVideoName.length > 0 ? root.panelRoot.selectedVideoName : root.strings.t("backdrop.noVideoInTheme");
            return root.panelRoot.selectedImageName.length > 0 ? root.panelRoot.selectedImageName : root.strings.t("background.currentImage");
          }
        }
      }

      Column {
        width: parent.width - previewCol.width - Style.space(10)
        spacing: Style.space(6)

        // Theme mode: Theme selector + Image / Video sub-switcher
        Column {
          width: parent.width
          visible: root.activeMode === "theme"
          spacing: Style.space(6)

          Row {
            width: parent.width
            spacing: Style.space(4)

            SearchableSelect {
              id: themePicker
              anchors.verticalCenter: parent.verticalCenter
              width: Math.max(0, parent.width - (applyThemeBtn.visible ? applyThemeBtn.width + Style.space(4) : 0) - manageThemesBtn.width - Style.space(4))
              showLabel: false
              label: root.strings ? root.strings.t("backdrop.themePicker") : ""
              value: root.panelRoot ? root.panelRoot.effectiveThemeFolder : ""
              options: root.panelRoot ? root.panelRoot.installedThemeOptions : []
              fontFamily: Style.font.family
              onChanged: function (next) {
                if (root.panelRoot)
                  root.panelRoot.selectThemeFolder(next);
              }
            }

            PanelActionButton {
              id: applyThemeBtn
              anchors.verticalCenter: parent.verticalCenter
              visible: root.panelRoot ? (root.panelRoot.effectiveThemeFolder.length > 0 && root.panelRoot.effectiveThemeFolder !== root.panelRoot.themeName) : false
              enabled: !(root.panelRoot && root.panelRoot.themeActionBusy)
              iconText: "󰸌"
              tooltipText: root.strings ? root.strings.t("themeManager.applySelected") : "Apply as system theme"
              fontFamily: Style.font.family
              foreground: Commons.Color.accent
              onClicked: if (root.panelRoot) root.panelRoot.applySystemTheme(root.panelRoot.effectiveThemeFolder)
            }

            PanelActionButton {
              id: manageThemesBtn
              anchors.verticalCenter: parent.verticalCenter
              iconText: "󰏓"
              tooltipText: root.strings ? root.strings.t("themeManager.openManager") : "Manage themes"
              fontFamily: Style.font.family
              foreground: Commons.Color.popups.text
              onClicked: if (root.panelRoot) root.panelRoot.openThemeManager()
            }
          }

          ButtonGroup {
            width: parent.width
            options: [
              { value: "theme", label: root.strings ? root.strings.t("backdrop.mediaImage") : "", icon: "󰋩" },
              { value: "video", label: root.strings ? root.strings.t("backdrop.mediaVideo") : "", icon: "󰎁" }
            ]
            value: root.isVideoMedia ? "video" : "theme"
            onChanged: function (next) {
              if (root.panelRoot)
                root.panelRoot.setValue("background.source", next);
            }
          }

          // Theme -> Image
          Column {
            width: parent.width
            visible: !root.isVideoMedia
            spacing: Style.space(6)

            SearchableSelect {
              id: themeImagePicker
              width: parent.width
              showLabel: false
              label: root.strings ? root.strings.t("background.image") : ""
              value: root.panelRoot ? root.panelRoot.backgroundImagePath : ""
              options: root.panelRoot ? root.panelRoot.themeImageOptions : []
              fontFamily: Style.font.family
              onChanged: function (next) {
                if (root.panelRoot)
                  root.panelRoot.setValue("background.imagePath", next);
              }
            }

            FilePickerRow {
              width: parent.width
              value: root.panelRoot ? root.panelRoot.backgroundImagePath : ""
              placeholderText: root.strings ? root.strings.t("fileChooser.customImagePlaceholder") : ""
              browseText: root.strings ? root.strings.t("fileChooser.browse") : ""
              clearTooltip: root.strings ? root.strings.t("fileChooser.clear") : ""
              onBrowseRequested: {
                if (root.panelRoot && root.strings) {
                  root.panelRoot.openFileChooser("image", root.strings.t("fileChooser.pickImage"), root.panelRoot.backgroundImagePath, function (picked) {
                    root.panelRoot.setValue("background.imagePath", picked);
                  });
                }
              }
              onClearRequested: {
                if (root.panelRoot)
                  root.panelRoot.setValue("background.imagePath", "");
              }
            }
          }

          // Theme -> Video (intro / loop from selected theme, or custom file)
          Column {
            width: parent.width
            visible: root.isVideoMedia
            spacing: Style.space(6)

            ButtonGroup {
              width: parent.width
              options: [
                { value: "intro", label: root.strings ? root.strings.t("video.intro") : "", icon: "󰐊" },
                { value: "loop", label: root.strings ? root.strings.t("video.loop") : "", icon: "󰑖" },
                { value: "file", label: root.strings ? root.strings.t("video.file") : "", icon: "󰈔" }
              ]
              value: root.panelRoot ? root.panelRoot.videoKind : "intro"
              onChanged: function (next) {
                if (root.panelRoot)
                  root.panelRoot.setValue("background.videoKind", next);
              }
            }

            DropdownSelect {
              width: parent.width
              visible: root.panelRoot ? (root.panelRoot.videoKind !== "file" && root.panelRoot.themeVideoOptions.length > 0) : false
              showLabel: false
              label: root.strings ? root.strings.t("video.file") : ""
              value: root.panelRoot ? String(root.panelRoot.videoIndex) : "0"
              options: root.panelRoot ? root.panelRoot.themeVideoOptions : []
              fontFamily: Style.font.family
              onChanged: function (next) {
                if (root.panelRoot)
                  root.panelRoot.setValue("background.videoIndex", Number(next));
              }
            }

            PlainText {
              width: parent.width
              wrapMode: Text.WordWrap
              visible: root.panelRoot ? (root.panelRoot.videoKind !== "file" && root.panelRoot.themeVideoOptions.length === 0) : false
              text: root.strings ? root.strings.t("backdrop.noVideoInTheme") : ""
            }

            FilePickerRow {
              visible: root.panelRoot ? root.panelRoot.videoKind === "file" : false
              width: parent.width
              value: root.panelRoot ? root.panelRoot.videoPath : ""
              placeholderText: root.strings ? root.strings.t("fileChooser.videoPlaceholder") : ""
              browseText: root.strings ? root.strings.t("fileChooser.browse") : ""
              clearTooltip: root.strings ? root.strings.t("fileChooser.clear") : ""
              onBrowseRequested: {
                if (root.panelRoot && root.strings) {
                  root.panelRoot.openFileChooser("video", root.strings.t("fileChooser.pickVideo"), root.panelRoot.videoPath, function (picked) {
                    root.panelRoot.setValue("background.videoPath", picked);
                  });
                }
              }
              onClearRequested: {
                if (root.panelRoot)
                  root.panelRoot.setValue("background.videoPath", "");
              }
            }
          }
        }

        // Vendor controls
        Column {
          width: parent.width
          visible: root.activeMode === "vendor"
          spacing: Style.space(6)

          Row {
            width: parent.width
            spacing: Style.space(6)

            PanelSectionHeader {
              anchors.verticalCenter: parent.verticalCenter
              width: Math.max(0, parent.width - refreshBtn.width - Style.space(6))
              text: root.strings ? root.strings.t("section.vendors") : ""
            }

            PanelActionButton {
              id: refreshBtn
              iconText: "󰑐"
              tooltipText: root.strings ? root.strings.t("vendors.refresh") : ""
              fontFamily: Style.font.family
              foreground: Commons.Color.popups.text
              onClicked: if (root.panelRoot) root.panelRoot.refreshVendors()
            }
          }

          PlainText {
            width: parent.width
            wrapMode: Text.WordWrap
            visible: root.panelRoot ? root.panelRoot.vendorCatalog.length === 0 : true
            text: root.strings ? root.strings.t("vendors.noVendors") : ""
          }

          DropdownSelect {
            width: parent.width
            visible: root.panelRoot ? root.panelRoot.vendorCatalog.length > 0 : false
            showLabel: false
            label: root.strings ? root.strings.t("vendors.vendor") : ""
            value: root.currentVendor ? String(root.currentVendor.id) : (root.panelRoot ? root.panelRoot.vendorId : "")
            options: root.panelRoot ? root.panelRoot.vendorDropdownOptions() : []
            fontFamily: Style.font.family
            onChanged: function (next) {
              if (!root.panelRoot)
                return;
              root.panelRoot.setValue("vendor.id", next);
              var catalog = root.panelRoot.vendorCatalog;
              for (var i = 0; i < catalog.length; i++) {
                if (catalog[i].id === next && catalog[i].styles && catalog[i].styles.length > 0) {
                  root.panelRoot.setValue("vendor.style", String(catalog[i].styles[0].id));
                  break;
                }
              }
            }
          }

          Row {
            width: parent.width
            visible: root.panelRoot ? root.panelRoot.vendorCatalog.length > 0 : false
            spacing: Style.space(4)

            SearchableSelect {
              id: vendorStyleDropdown
              anchors.verticalCenter: parent.verticalCenter
              width: Math.max(0, parent.width - prevStyleBtn.width - nextStyleBtn.width - Style.space(8))
              showLabel: false
              label: root.strings ? root.strings.t("vendors.style") : ""
              value: root.activeStyleId
              options: root.panelRoot ? root.panelRoot.vendorStyleDropdownOptions() : []
              fontFamily: Style.font.family
              onChanged: function (next) {
                if (!root.panelRoot)
                  return;
                root.pendingStyleId = String(next);
                root.panelRoot.setValue("vendor.style", next);
              }
            }

            PanelActionButton {
              id: prevStyleBtn
              anchors.verticalCenter: parent.verticalCenter
              enabled: vendorStyleDropdown.options.length > 1
              focusable: true
              iconText: "󰅁"
              tooltipText: root.strings ? root.strings.t("vendors.prevStyle") : "Previous style"
              fontFamily: Style.font.family
              foreground: Commons.Color.popups.text
              onClicked: root.stepVendorStyle(-1)
            }

            PanelActionButton {
              id: nextStyleBtn
              anchors.verticalCenter: parent.verticalCenter
              enabled: vendorStyleDropdown.options.length > 1
              focusable: true
              iconText: "󰅂"
              tooltipText: root.strings ? root.strings.t("vendors.nextStyle") : "Next style"
              fontFamily: Style.font.family
              foreground: Commons.Color.popups.text
              onClicked: root.stepVendorStyle(1)
            }
          }

          ButtonGroup {
            width: parent.width
            visible: root.supportsHour
            options: [
              { value: "auto", label: root.strings ? root.strings.t("vendors.hourAuto") : "", tooltip: root.strings ? root.strings.t("vendors.hourAutoTooltip") : "", icon: "󰔚" },
              { value: "manual", label: root.strings ? root.strings.t("vendors.hourManual") : "", icon: "󰧓" },
              { value: "loop", label: root.strings ? root.strings.t("vendors.hourLoop") : "", icon: "󰑖" }
            ]
            value: root.panelRoot ? root.panelRoot.vendorHourMode : "auto"
            onChanged: function (next) {
              if (root.panelRoot)
                root.panelRoot.setValue("vendor.hourMode", next);
            }
          }

          Column {
            width: parent.width
            visible: root.supportsHour && (root.panelRoot ? root.panelRoot.vendorHourMode === "manual" : false)
            spacing: Style.spacing.xs

            PlainText {
              width: parent.width
              text: root.strings ? root.strings.t("vendors.hourValue").arg(Commons.I18n.formatNumber(Math.round(vendorHourSlider.liveValue))) : ""
            }

            PanelSlider {
              id: vendorHourSlider
              width: parent.width
              bar: root.panelRoot ? root.panelRoot.bar : null
              value: root.panelRoot ? root.panelRoot.vendorManualHour : 12
              minimum: 0
              maximum: 23
              step: 1
              integer: true
              onReleased: function (next) {
                if (root.panelRoot)
                  root.panelRoot.setValue("vendor.manualHour", Math.round(next));
              }
            }
          }

          Column {
            width: parent.width
            visible: root.supportsHour && (root.panelRoot ? root.panelRoot.vendorHourMode === "loop" : false)
            spacing: Style.spacing.xs

            PlainText {
              width: parent.width
              text: {
                var sec = Math.round(vendorLoopSlider.liveValue * 10) / 10;
                var formatted = Commons.I18n.formatNumber(sec, 1);
                return root.strings ? root.strings.t("vendors.loopIntervalValue").arg(formatted) : "";
              }
            }

            PanelSlider {
              id: vendorLoopSlider
              width: parent.width
              bar: root.panelRoot ? root.panelRoot.bar : null
              value: root.panelRoot ? root.panelRoot.vendorLoopInterval : 0.5
              minimum: 0.1
              maximum: 10.0
              step: 0.1
              onReleased: function (next) {
                if (root.panelRoot)
                  root.panelRoot.setValue("vendor.loopInterval", Math.round(next * 10) / 10);
              }
            }
          }
        }
      }
    }

    Column {
      width: parent.width
      visible: root.activeMode === "vendor" && !!root.currentVendor
      spacing: Style.space(6)

      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: {
          if (!root.currentVendor || !root.strings)
            return "";
          var parts = [];
          if (root.currentVendor.description)
            parts.push(String(root.currentVendor.description));
          if (root.currentVendor.author)
            parts.push(root.strings.t("vendors.author") + ": " + String(root.currentVendor.author));
          if (root.currentVendor.license)
            parts.push(String(root.currentVendor.license));
          return parts.join("  ·  ");
        }
      }

      Button {
        width: parent.width
        visible: root.hasCustomizations
        text: root.strings ? root.strings.t("vendors.applyCustomizations") : ""
        fontFamily: Style.font.family
        foreground: Commons.Color.popups.text
        bordered: true
        focusable: true
        onClicked: {
          if (root.panelRoot && root.currentVendor && root.currentStyle)
            root.panelRoot.applyVendorCustomizations(root.currentVendor.id, root.currentStyle.id);
        }
      }
    }
  }

  SectionCard {
    width: parent.width

    PanelSectionHeader {
      width: parent.width
      text: root.strings ? root.strings.t("backdrop.treatment") : ""
    }

    Row {
      width: parent.width
      spacing: Style.space(10)

      Column {
        width: (parent.width - Style.space(10)) / 2
        spacing: Style.spacing.xs

        PlainText {
          width: parent.width
          text: root.strings ? root.strings.t("motion.blur") + " · " + Commons.I18n.formatNumber(Math.round(blurSlider.liveValue * 100)) + "%" : ""
        }

        PanelSlider {
          id: blurSlider
          width: parent.width
          bar: root.panelRoot ? root.panelRoot.bar : null
          value: root.panelRoot ? root.panelRoot.blur : 0
          minimum: 0
          maximum: 1
          step: 0.05
          onReleased: function (next) {
            if (root.panelRoot)
              root.panelRoot.setValue("background.blur", Math.round(next * 100) / 100);
          }
        }
      }

      Column {
        width: (parent.width - Style.space(10)) / 2
        spacing: Style.spacing.xs

        PlainText {
          width: parent.width
          text: root.strings ? root.strings.t("motion.dim") + " · " + Commons.I18n.formatNumber(Math.round(dimSlider.liveValue * 100)) + "%" : ""
        }

        PanelSlider {
          id: dimSlider
          width: parent.width
          bar: root.panelRoot ? root.panelRoot.bar : null
          value: root.panelRoot ? root.panelRoot.dim : 0.35
          minimum: 0
          maximum: 1
          step: 0.05
          onReleased: function (next) {
            if (root.panelRoot)
              root.panelRoot.setValue("background.dim", Math.round(next * 100) / 100);
          }
        }
      }
    }

    Toggle {
      width: parent.width
      label: root.strings ? root.strings.t("motion.scrim") : ""
      description: root.strings ? root.strings.t("motion.scrimHint") : ""
      checked: root.panelRoot ? root.panelRoot.scrimEnabled : true
      foreground: Commons.Color.popups.text
      accent: Commons.Color.accent
      onClicked: if (root.panelRoot) root.panelRoot.setValue("background.scrim", !root.panelRoot.scrimEnabled)
    }
  }
}

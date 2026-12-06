import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
  id: root

  property var panelRoot: null
  property var strings: null

  readonly property var currentVendor: root.panelRoot ? root.panelRoot.activeVendorObj() : null
  readonly property var currentStyle: root.panelRoot ? root.panelRoot.activeVendorStyleObj() : null
  readonly property bool supportsHour: !!(currentStyle ? currentStyle.supportsHour : (currentVendor && currentVendor.supportsHour))
  readonly property bool hasCustomizations: !!(currentStyle && currentStyle.hasCustomizations)

  spacing: Style.space(8)

  PanelSectionHeader {
    width: parent.width
    text: root.strings ? root.strings.t("section.vendors") : ""
  }

  PlainText {
    width: parent.width
    wrapMode: Text.WordWrap
    text: root.strings ? root.strings.t("vendors.hint") : ""
  }

  Toggle {
    width: parent.width
    label: root.strings ? root.strings.t("vendors.enable") : ""
    description: root.strings ? root.strings.t("vendors.enableHint") : ""
    checked: root.panelRoot ? root.panelRoot.vendorEnabled : false
    foreground: Commons.Color.popups.text
    accent: Commons.Color.accent
    onClicked: if (root.panelRoot) root.panelRoot.setValue("vendor.enabled", !root.panelRoot.vendorEnabled)
  }

  PlainText {
    width: parent.width
    wrapMode: Text.WordWrap
    visible: root.panelRoot ? root.panelRoot.vendorCatalog.length === 0 : true
    text: root.strings ? root.strings.t("vendors.noVendors") : ""
  }

  Column {
    width: parent.width
    visible: root.panelRoot ? root.panelRoot.vendorCatalog.length > 0 : false
    spacing: Style.space(8)

    PlainText {
      width: parent.width
      text: root.strings ? root.strings.t("vendors.vendor") : ""
    }

    Dropdown {
      width: parent.width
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

    Rectangle {
      width: parent.width
      visible: !!root.currentVendor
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

        PlainText {
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.currentVendor ? String(root.currentVendor.description || "") : ""
          visible: text.length > 0
          color: Commons.Color.popups.text
        }

        PlainText {
          width: parent.width
          wrapMode: Text.WordWrap
          text: {
            if (!root.currentVendor || !root.strings)
              return "";
            var parts = [];
            if (root.currentVendor.author)
              parts.push(root.strings.t("vendors.author") + ": " + String(root.currentVendor.author));
            if (root.currentVendor.license)
              parts.push(root.strings.t("vendors.license") + ": " + String(root.currentVendor.license));
            if (root.currentVendor.capabilities && root.currentVendor.capabilities.length > 0)
              parts.push(root.strings.t("vendors.capabilities") + ": " + root.currentVendor.capabilities.join(", "));
            return parts.join("  ·  ");
          }
        }
      }
    }

    PlainText {
      width: parent.width
      text: root.strings ? root.strings.t("vendors.style") : ""
    }

    Dropdown {
      width: parent.width
      showLabel: false
      label: root.strings ? root.strings.t("vendors.style") : ""
      value: root.currentStyle ? String(root.currentStyle.id) : (root.panelRoot ? root.panelRoot.vendorStyle : "")
      options: root.panelRoot ? root.panelRoot.vendorStyleDropdownOptions() : []
      fontFamily: Style.font.family
      onChanged: function (next) {
        if (root.panelRoot)
          root.panelRoot.setValue("vendor.style", next);
      }
    }

    Column {
      width: parent.width
      visible: root.supportsHour
      spacing: Style.space(6)

      PlainText {
        width: parent.width
        text: root.strings ? root.strings.t("vendors.hourMode") : ""
      }

      ButtonGroup {
        width: parent.width
        options: [
          {
            value: "auto",
            label: root.strings ? root.strings.t("vendors.hourAuto") : "",
            icon: "󰔚"
          },
          {
            value: "manual",
            label: root.strings ? root.strings.t("vendors.hourManual") : "",
            icon: "󰧓"
          }
        ]
        value: root.panelRoot ? root.panelRoot.vendorHourMode : "auto"
        onChanged: function (next) {
          if (root.panelRoot)
            root.panelRoot.setValue("vendor.hourMode", next);
        }
      }

      PlainText {
        width: parent.width
        visible: root.panelRoot ? root.panelRoot.vendorHourMode === "auto" : false
        text: root.strings && root.panelRoot ? root.strings.t("vendors.hourCurrent").arg(Commons.I18n.formatNumber(root.panelRoot.vendorPreviewHour)) : ""
      }

      Column {
        width: parent.width
        visible: root.panelRoot ? root.panelRoot.vendorHourMode === "manual" : false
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
    }

    PanelSectionHeader {
      width: parent.width
      text: root.strings ? root.strings.t("vendors.preview") : ""
      visible: root.panelRoot ? root.panelRoot.vendorPreviewImagePath.length > 0 : false
    }

    Image {
      width: parent.width
      height: Style.space(130)
      fillMode: Image.PreserveAspectCrop
      visible: root.panelRoot ? root.panelRoot.vendorPreviewImagePath.length > 0 : false
      source: root.panelRoot && root.panelRoot.vendorPreviewImagePath.length > 0 ? Commons.Util.fileUrl(root.panelRoot.vendorPreviewImagePath) : ""
    }

    PlainText {
      width: parent.width
      visible: root.panelRoot ? root.panelRoot.vendorPreviewFileName.length > 0 : false
      elide: Text.ElideMiddle
      text: {
        if (!root.panelRoot)
          return "";
        var v = root.currentVendor ? String(root.currentVendor.name) : "";
        var s = root.currentStyle ? String(root.currentStyle.label) : "";
        return v + " · " + s + " · " + root.panelRoot.vendorPreviewFileName;
      }
    }

    Column {
      width: parent.width
      visible: root.hasCustomizations
      spacing: Style.space(6)

      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        text: root.strings ? root.strings.t("vendors.applyHint") : ""
      }

      Button {
        width: parent.width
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

    PlainText {
      width: parent.width
      wrapMode: Text.WordWrap
      visible: !root.hasCustomizations
      text: root.strings ? root.strings.t("vendors.backgroundOnlyHint") : ""
    }
  }

  Button {
    width: parent.width
    text: root.strings ? root.strings.t("vendors.refresh") : ""
    fontFamily: Style.font.family
    foreground: Commons.Color.popups.text
    bordered: true
    focusable: true
    onClicked: if (root.panelRoot) root.panelRoot.refreshVendors()
  }
}

import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// In-panel Theme Manager for switching the active Omarchy system theme,
// installing community themes from https://omarchy.org/themes/ (or Git URL),
// and removing user-installed themes.
Item {
  id: root

  property var panelRoot: null
  property var strings: null
  property bool opened: false
  property string activeSubTab: "installed"
  property string searchQuery: ""
  property string customRepoUrl: ""

  function openDialog() {
    root.searchQuery = "";
    searchField.text = "";
    root.opened = true;
    if (root.panelRoot)
      root.panelRoot.refreshAllThemes();
    searchField.forceActiveFocus();
  }

  function closeDialog() {
    root.opened = false;
  }

  visible: root.opened
  anchors.fill: parent
  z: 55

  Keys.onEscapePressed: function (event) {
    event.accepted = true;
    root.closeDialog();
  }

  // Backdrop click blocker
  Rectangle {
    anchors.fill: parent
    radius: Style.cornerRadius
    color: Qt.rgba(0, 0, 0, 0.58)

    MouseArea {
      anchors.fill: parent
      onClicked: root.closeDialog()
    }
  }

  Rectangle {
    anchors.fill: parent
    anchors.margins: Style.space(10)
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    border.width: Math.max(1, Style.space(1))
    border.color: Commons.Color.popups.border

    MouseArea {
      anchors.fill: parent
    }

    Column {
      anchors.fill: parent
      anchors.margins: Style.space(12)
      spacing: Style.space(8)

      // Header
      Row {
        id: headerRow
        width: parent.width
        spacing: Style.space(8)

        PlainText {
          anchors.verticalCenter: parent.verticalCenter
          width: Math.max(0, parent.width - activeBadge.width - closeBtn.width - Style.space(16))
          text: root.strings ? root.strings.t("themeManager.title") : "Theme Manager"
          color: Commons.Color.popups.text
          font.pixelSize: Style.font.subtitle
          font.bold: true
          elide: Text.ElideRight
        }

        BorderSurface {
          id: activeBadge
          anchors.verticalCenter: parent.verticalCenter
          visible: root.panelRoot && root.panelRoot.themeName.length > 0
          implicitWidth: activeBadgeText.implicitWidth + Style.space(12)
          implicitHeight: activeBadgeText.implicitHeight + Style.space(6)
          radius: Style.cornerRadius
          color: Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
          borderSpec: Border.controlSpec("selected", Commons.Color.foreground, Commons.Color.accent)

          PlainText {
            id: activeBadgeText
            anchors.centerIn: parent
            color: Commons.Color.popups.text
            text: root.panelRoot ? root.panelRoot.themeName : ""
          }
        }

        PanelActionButton {
          id: closeBtn
          iconText: "󰅖"
          tooltipText: root.strings ? root.strings.t("fileChooser.cancel") : "Close"
          fontFamily: Style.font.family
          foreground: Commons.Color.popups.text
          onClicked: root.closeDialog()
        }
      }

      // Sub-tabs: Installed | Omarchy Catalog
      ButtonGroup {
        id: subTabBar
        width: parent.width
        options: [
          { value: "installed", label: root.strings ? root.strings.t("themeManager.installed") : "Installed", icon: "󰸌" },
          { value: "catalog", label: root.strings ? root.strings.t("themeManager.catalog") : "Omarchy Repo", icon: "󰏓" }
        ]
        value: root.activeSubTab
        onChanged: function (next) {
          root.activeSubTab = next;
          if (next === "catalog" && root.panelRoot && root.panelRoot.themeCatalog.length === 0 && !root.panelRoot.themeCatalogLoading)
            root.panelRoot.fetchThemeCatalog();
        }
      }

      // Search + Refresh row
      Row {
        id: searchRow
        width: parent.width
        spacing: Style.space(6)

        TextField {
          id: searchField
          width: Math.max(0, parent.width - refreshCatalogBtn.width - Style.space(6))
          placeholderText: root.strings ? root.strings.t("themeManager.search") : "Filter themes…"
          onTextChanged: root.searchQuery = text.toLowerCase().trim()
        }

        PanelActionButton {
          id: refreshCatalogBtn
          anchors.verticalCenter: parent.verticalCenter
          iconText: "󰑐"
          tooltipText: root.strings ? root.strings.t("themeManager.refresh") : "Refresh"
          fontFamily: Style.font.family
          foreground: Commons.Color.popups.text
          onClicked: {
            if (!root.panelRoot)
              return;
            if (root.activeSubTab === "catalog")
              root.panelRoot.fetchThemeCatalog();
            else
              root.panelRoot.refreshAllThemes();
          }
        }
      }

      // Optional Git URL install row in Catalog mode
      Row {
        id: urlInstallRow
        width: parent.width
        visible: root.activeSubTab === "catalog"
        spacing: Style.space(6)

        TextField {
          id: gitUrlField
          width: Math.max(0, parent.width - urlInstallBtn.width - Style.space(6))
          placeholderText: root.strings ? root.strings.t("themeManager.gitUrlPlaceholder") : "https://github.com/user/omarchy-theme.git"
          onTextChanged: root.customRepoUrl = text.trim()
        }

        Button {
          id: urlInstallBtn
          anchors.verticalCenter: parent.verticalCenter
          text: root.strings ? root.strings.t("themeManager.installUrl") : "Install URL"
          iconText: "󰇚"
          bordered: true
          enabled: root.customRepoUrl.length > 0 && !(root.panelRoot && root.panelRoot.themeActionBusy)
          fontFamily: Style.font.family
          fontSize: Style.font.bodySmall
          foreground: Commons.Color.popups.text
          onClicked: {
            if (root.panelRoot && root.customRepoUrl.length > 0) {
              if (root.panelRoot.installSystemTheme(root.customRepoUrl, root.customRepoUrl))
                gitUrlField.text = "";
            }
          }
        }
      }

      // Main List Container
      Rectangle {
        width: parent.width
        height: Math.max(
          Style.space(180),
          parent.height - headerRow.height - subTabBar.height - searchRow.height - (urlInstallRow.visible ? urlInstallRow.height + Style.space(8) : 0) - footerRow.height - Style.space(32)
        )
        radius: Style.cornerRadius
        color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.03)
        border.width: 1
        border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.12)
        clip: true

        // Installed themes list
        ListView {
          id: installedList
          visible: root.activeSubTab === "installed"
          anchors.fill: parent
          anchors.margins: Style.space(6)
          spacing: Style.space(4)
          model: root.panelRoot ? root.panelRoot.allInstalledThemes : []
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

          delegate: Rectangle {
            id: instRow
            required property var modelData
            readonly property bool matches: root.searchQuery.length === 0 || modelData.label.toLowerCase().indexOf(root.searchQuery) !== -1 || modelData.value.toLowerCase().indexOf(root.searchQuery) !== -1
            readonly property bool isActive: root.panelRoot && root.panelRoot.themeName === modelData.value
            readonly property bool isUserTheme: modelData.origin === "user"

            width: installedList.width
            height: matches ? Style.space(36) : 0
            visible: matches
            radius: Style.cornerRadius
            color: isActive
              ? Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
              : Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.04)

            Row {
              anchors.fill: parent
              anchors.leftMargin: Style.space(8)
              anchors.rightMargin: Style.space(8)
              spacing: Style.space(6)

              Column {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, parent.width - actionsRow.width - Style.space(6))
                spacing: Style.space(1)

                PlainText {
                  width: parent.width
                  elide: Text.ElideRight
                  text: modelData.label
                  color: Commons.Color.popups.text
                  font.bold: instRow.isActive
                }

                PlainText {
                  width: parent.width
                  elide: Text.ElideRight
                  text: modelData.value + " · " + (instRow.isUserTheme ? (root.strings ? root.strings.t("themeManager.userOrigin") : "User") : (root.strings ? root.strings.t("themeManager.systemOrigin") : "Built-in"))
                  font.pixelSize: Style.font.caption
                }
              }

              Row {
                id: actionsRow
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.space(4)

                Button {
                  anchors.verticalCenter: parent.verticalCenter
                  text: instRow.isActive ? (root.strings ? root.strings.t("themeManager.active") : "Active") : (root.strings ? root.strings.t("themeManager.useSystem") : "Apply")
                  selected: instRow.isActive
                  enabled: !instRow.isActive && !(root.panelRoot && root.panelRoot.themeActionBusy)
                  bordered: true
                  fontFamily: Style.font.family
                  fontSize: Style.font.bodySmall
                  foreground: Commons.Color.foreground
                  background: Commons.Color.background
                  accent: Commons.Color.accent
                  onClicked: if (root.panelRoot) root.panelRoot.applySystemTheme(modelData.value)
                }

                PanelActionButton {
                  anchors.verticalCenter: parent.verticalCenter
                  visible: instRow.isUserTheme && !instRow.isActive
                  enabled: !(root.panelRoot && root.panelRoot.themeActionBusy)
                  iconText: "󰆴"
                  tooltipText: root.strings ? root.strings.t("themeManager.remove") : "Remove"
                  fontFamily: Style.font.family
                  foreground: Commons.Color.popups.text
                  onClicked: if (root.panelRoot) root.panelRoot.removeSystemTheme(modelData.value)
                }
              }
            }
          }
        }

        // Catalog themes list (from https://omarchy.org/themes/)
        ListView {
          id: catalogList
          visible: root.activeSubTab === "catalog" && !(root.panelRoot && root.panelRoot.themeCatalogLoading)
          anchors.fill: parent
          anchors.margins: Style.space(6)
          spacing: Style.space(4)
          model: root.panelRoot ? root.panelRoot.themeCatalog : []
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

          delegate: Rectangle {
            id: catRow
            required property var modelData
            readonly property bool matches: root.searchQuery.length === 0 || modelData.name.toLowerCase().indexOf(root.searchQuery) !== -1 || modelData.owner.toLowerCase().indexOf(root.searchQuery) !== -1 || modelData.slug.toLowerCase().indexOf(root.searchQuery) !== -1
            readonly property bool installed: root.panelRoot ? root.panelRoot.isThemeInstalled(modelData.slug) : false
            readonly property bool isActive: root.panelRoot && root.panelRoot.themeName === modelData.slug

            width: catalogList.width
            height: matches ? Style.space(36) : 0
            visible: matches
            radius: Style.cornerRadius
            color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.04)

            Row {
              anchors.fill: parent
              anchors.leftMargin: Style.space(8)
              anchors.rightMargin: Style.space(8)
              spacing: Style.space(6)

              Column {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, parent.width - catBtn.width - Style.space(6))
                spacing: Style.space(1)

                PlainText {
                  width: parent.width
                  elide: Text.ElideRight
                  text: modelData.name
                  color: Commons.Color.popups.text
                  font.bold: catRow.isActive
                }

                PlainText {
                  width: parent.width
                  elide: Text.ElideRight
                  text: modelData.owner + "/" + modelData.repo
                  font.pixelSize: Style.font.caption
                }
              }

              Button {
                id: catBtn
                anchors.verticalCenter: parent.verticalCenter
                text: catRow.isActive
                  ? (root.strings ? root.strings.t("themeManager.active") : "Active")
                  : (catRow.installed ? (root.strings ? root.strings.t("themeManager.useSystem") : "Apply") : (root.strings ? root.strings.t("themeManager.install") : "Install"))
                iconText: catRow.installed ? "" : "󰇚"
                selected: catRow.isActive
                enabled: !catRow.isActive && !(root.panelRoot && root.panelRoot.themeActionBusy)
                bordered: true
                fontFamily: Style.font.family
                fontSize: Style.font.bodySmall
                foreground: Commons.Color.foreground
                background: Commons.Color.background
                accent: Commons.Color.accent
                onClicked: {
                  if (!root.panelRoot)
                    return;
                  if (catRow.installed)
                    root.panelRoot.applySystemTheme(modelData.slug);
                  else
                    root.panelRoot.installSystemTheme(modelData.url, modelData.name);
                }
              }
            }
          }
        }

        PlainText {
          anchors.centerIn: parent
          width: parent.width - Style.space(24)
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.WordWrap
          visible: root.activeSubTab === "catalog" && ((root.panelRoot && root.panelRoot.themeCatalogLoading) || (root.panelRoot && root.panelRoot.themeCatalog.length === 0))
          text: {
            if (!root.panelRoot)
              return "";
            if (root.panelRoot.themeCatalogLoading)
              return root.strings ? root.strings.t("themeManager.loadingCatalog") : "Loading Omarchy themes catalog…";
            if (root.panelRoot.themeCatalogError.length > 0)
              return root.panelRoot.themeCatalogError;
            return root.strings ? root.strings.t("themeManager.emptyCatalog") : "No themes loaded.";
          }
        }
      }

      // Status / Close footer
      Row {
        id: footerRow
        width: parent.width
        spacing: Style.space(8)

        PlainText {
          anchors.verticalCenter: parent.verticalCenter
          width: Math.max(0, parent.width - doneBtn.width - Style.space(8))
          elide: Text.ElideRight
          color: (root.panelRoot && root.panelRoot.themeActionStatus.length > 0) ? Commons.Color.accent : Qt.darker(Commons.Color.popups.text, 1.35)
          text: {
            if (!root.panelRoot)
              return "";
            if (root.panelRoot.themeActionStatus.length > 0)
              return root.panelRoot.themeActionStatus;
            return root.activeSubTab === "catalog"
              ? (root.strings ? root.strings.t("themeManager.catalogSource") : "Source: omarchy.org/themes")
              : (root.strings ? root.strings.t("themeManager.installedHint") : "Built-in themes can be applied; user themes can also be removed.");
          }
        }

        Button {
          id: doneBtn
          text: root.strings ? root.strings.t("themeManager.done") : "Done"
          bordered: true
          fontFamily: Style.font.family
          fontSize: Style.font.bodySmall
          foreground: Commons.Color.popups.text
          onClicked: root.closeDialog()
        }
      }
    }
  }
}

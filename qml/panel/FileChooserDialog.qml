import QtQuick
import QtQuick.Controls
import Qt.labs.folderlistmodel
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// In-panel modal file chooser powered by FolderListModel.
// Prevents typing errors and stays inside Omarchy's KeyboardPanel without
// stealing Wayland focus.
Item {
  id: root

  property var strings: null
  property bool opened: false
  property string title: ""
  property string mode: "image"
  property string currentDir: Quickshell.env("HOME")
  property string selectedFile: ""
  property string filterText: ""
  property bool showHidden: false
  property var onPicked: null

  readonly property string homeDir: Quickshell.env("HOME")
  readonly property var activeFilters: root.mode === "video"
    ? ["*.mp4", "*.m4v", "*.mov", "*.webm", "*.mkv", "*.avi"]
    : ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.svg"]

  function dirnameOf(path) {
    var raw = String(path || "").trim();
    if (raw.length === 0 || raw.charAt(0) !== "/")
      return "";
    var idx = raw.lastIndexOf("/");
    return idx > 0 ? raw.slice(0, idx) : "/";
  }

  function basenameOf(path) {
    var raw = String(path || "").trim();
    var idx = raw.lastIndexOf("/");
    return idx >= 0 ? raw.slice(idx + 1) : raw;
  }

  function urlToPath(url) {
    var s = String(url || "");
    if (s.indexOf("file://") === 0)
      return decodeURIComponent(s.slice(7));
    return s;
  }

  function openFor(mode, title, currentPath, callback) {
    root.mode = mode === "video" ? "video" : "image";
    root.title = title || "";
    root.onPicked = callback || null;
    root.filterText = "";
    searchInput.text = "";
    var dir = root.dirnameOf(currentPath);
    root.currentDir = dir.length > 0 ? dir : root.homeDir;
    root.selectedFile = (currentPath && String(currentPath).charAt(0) === "/") ? String(currentPath) : "";
    root.opened = true;
    searchInput.forceActiveFocus();
  }

  function closeDialog() {
    root.opened = false;
    root.onPicked = null;
  }

  function confirmSelection() {
    if (root.selectedFile.length === 0)
      return;
    var cb = root.onPicked;
    var picked = root.selectedFile;
    root.closeDialog();
    if (typeof cb === "function")
      cb(picked);
  }

  function goUp() {
    var parentPath = root.urlToPath(folderModel.parentFolder);
    if (parentPath.length > 0 && parentPath !== root.currentDir)
      root.currentDir = parentPath;
  }

  visible: root.opened
  anchors.fill: parent
  z: 50

  Keys.onEscapePressed: function (event) {
    event.accepted = true;
    root.closeDialog();
  }

  FolderListModel {
    id: folderModel
    folder: Commons.Util.fileUrl(root.currentDir)
    nameFilters: root.activeFilters
    showDirs: true
    showFiles: true
    showDirsFirst: true
    showDotAndDotDot: false
    showHidden: root.showHidden
    caseSensitive: false
    sortField: FolderListModel.Name
  }

  // Click blocker behind dialog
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
    id: dialogCard
    anchors.fill: parent
    anchors.margins: Style.space(10)
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    border.width: Math.max(1, Style.space(1))
    border.color: Commons.Color.popups.border

    // Swallow clicks inside the card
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
          width: Math.max(0, parent.width - closeBtn.width - Style.space(8))
          text: root.title
          color: Commons.Color.popups.text
          font.pixelSize: Style.font.subtitle
          font.bold: true
          elide: Text.ElideRight
        }

        PanelActionButton {
          id: closeBtn
          iconText: "󰅖"
          tooltipText: root.strings ? root.strings.t("fileChooser.cancel") : "Cancel"
          fontFamily: Style.font.family
          foreground: Commons.Color.popups.text
          onClicked: root.closeDialog()
        }
      }

      // Quick places + Up
      Row {
        id: placesRow
        width: parent.width
        spacing: Style.space(4)

        Button {
          iconText: "󰁞"
          text: root.strings ? root.strings.t("fileChooser.up") : "Up"
          bordered: true
          fontFamily: Style.font.family
          fontSize: Style.font.bodySmall
          foreground: Commons.Color.popups.text
          onClicked: root.goUp()
        }

        Repeater {
          model: [
            { label: root.strings ? root.strings.t("fileChooser.home") : "Home", path: root.homeDir },
            { label: root.strings ? root.strings.t("fileChooser.pictures") : "Pictures", path: root.homeDir + "/Pictures" },
            { label: root.strings ? root.strings.t("fileChooser.videos") : "Videos", path: root.homeDir + "/Videos" },
            { label: root.strings ? root.strings.t("fileChooser.downloads") : "Downloads", path: root.homeDir + "/Downloads" },
            { label: root.strings ? root.strings.t("fileChooser.themes") : "Themes", path: root.homeDir + "/.local/state/omarchy/current/theme/backgrounds" }
          ]

          delegate: Button {
            required property var modelData
            text: modelData.label
            selected: root.currentDir === modelData.path
            bordered: true
            fontFamily: Style.font.family
            fontSize: Style.font.bodySmall
            foreground: Commons.Color.popups.text
            accent: Commons.Color.accent
            onClicked: root.currentDir = modelData.path
          }
        }
      }

      // Breadcrumb + search + hidden toggle
      Row {
        id: filterRow
        width: parent.width
        spacing: Style.space(6)

        TextField {
          id: searchInput
          width: Math.max(0, parent.width - hiddenRow.width - Style.space(6))
          placeholderText: root.strings ? root.strings.t("fileChooser.filter") : "Filter..."
          onTextChanged: root.filterText = text.toLowerCase().trim()
        }

        Row {
          id: hiddenRow
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(4)

          ToggleSwitch {
            anchors.verticalCenter: parent.verticalCenter
            checked: root.showHidden
            interactive: true
            trackHeight: 16
            foreground: Commons.Color.popups.text
            accent: Commons.Color.accent
            onToggled: root.showHidden = !root.showHidden
          }

          PlainText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.strings ? root.strings.t("fileChooser.hidden") : "Hidden"
          }
        }
      }

      PlainText {
        id: pathBreadcrumb
        width: parent.width
        elide: Text.ElideLeft
        text: root.currentDir
      }

      // Split list + optional image preview
      Row {
        width: parent.width
        height: Math.max(Style.space(160), parent.height - headerRow.height - placesRow.height - filterRow.height - pathBreadcrumb.height - footerRow.height - Style.space(40))
        spacing: Style.space(8)

        Rectangle {
          width: (root.mode === "image" && root.selectedFile.length > 0) ? Math.round(parent.width * 0.60) : parent.width
          height: parent.height
          radius: Style.cornerRadius
          color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.03)
          border.width: 1
          border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.12)
          clip: true

          ListView {
            id: fileList
            anchors.fill: parent
            anchors.margins: Style.space(4)
            model: folderModel
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            delegate: Rectangle {
              id: entryDelegate
              required property int index
              required property string fileName
              required property string filePath
              required property bool fileIsDir

              readonly property bool matches: root.filterText.length === 0 || fileName.toLowerCase().indexOf(root.filterText) !== -1
              readonly property bool isSelected: !fileIsDir && root.selectedFile === filePath

              width: fileList.width
              height: matches ? Style.space(28) : 0
              visible: matches
              radius: Style.cornerRadius
              color: isSelected
                ? Style.selectedFillFor(Commons.Color.accent, Commons.Color.accent)
                : (rowMouse.containsMouse ? Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.08) : "transparent")

              Row {
                anchors.fill: parent
                anchors.leftMargin: Style.space(8)
                anchors.rightMargin: Style.space(8)
                spacing: Style.space(8)

                PlainText {
                  anchors.verticalCenter: parent.verticalCenter
                  text: entryDelegate.fileIsDir ? "󰉋" : (root.mode === "video" ? "󰎁" : "󰋩")
                  color: entryDelegate.fileIsDir ? Commons.Color.accent : Commons.Color.popups.text
                }

                PlainText {
                  anchors.verticalCenter: parent.verticalCenter
                  width: Math.max(0, parent.width - Style.space(24))
                  elide: Text.ElideRight
                  text: entryDelegate.fileName
                  color: Commons.Color.popups.text
                  font.bold: entryDelegate.isSelected
                }
              }

              MouseArea {
                id: rowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  if (entryDelegate.fileIsDir) {
                    root.currentDir = entryDelegate.filePath;
                  } else {
                    root.selectedFile = entryDelegate.filePath;
                  }
                }
                onDoubleClicked: {
                  if (!entryDelegate.fileIsDir) {
                    root.selectedFile = entryDelegate.filePath;
                    root.confirmSelection();
                  }
                }
              }
            }
          }

          PlainText {
            anchors.centerIn: parent
            visible: folderModel.count === 0
            text: root.strings ? root.strings.t("fileChooser.empty") : "No matching files"
          }
        }

        Rectangle {
          width: Math.max(0, parent.width - Math.round(parent.width * 0.60) - Style.space(8))
          height: parent.height
          visible: root.mode === "image" && root.selectedFile.length > 0
          radius: Style.cornerRadius
          color: Commons.Color.lock.background
          border.width: 1
          border.color: Qt.rgba(Commons.Color.popups.text.r, Commons.Color.popups.text.g, Commons.Color.popups.text.b, 0.12)
          clip: true

          Image {
            anchors.fill: parent
            anchors.margins: Style.space(6)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            source: root.selectedFile.length > 0 ? Commons.Util.fileUrl(root.selectedFile) : ""
          }
        }
      }

      // Footer
      Row {
        id: footerRow
        width: parent.width
        spacing: Style.space(8)

        PlainText {
          anchors.verticalCenter: parent.verticalCenter
          width: Math.max(0, parent.width - cancelBtn.width - selectBtn.width - Style.space(16))
          elide: Text.ElideMiddle
          text: root.selectedFile.length > 0 ? root.basenameOf(root.selectedFile) : (root.strings ? root.strings.t("fileChooser.noneSelected") : "No file selected")
          color: root.selectedFile.length > 0 ? Commons.Color.popups.text : Qt.darker(Commons.Color.popups.text, 1.45)
        }

        Button {
          id: cancelBtn
          text: root.strings ? root.strings.t("fileChooser.cancel") : "Cancel"
          bordered: true
          fontFamily: Style.font.family
          fontSize: Style.font.bodySmall
          foreground: Commons.Color.popups.text
          onClicked: root.closeDialog()
        }

        Button {
          id: selectBtn
          text: root.strings ? root.strings.t("fileChooser.select") : "Select"
          selected: root.selectedFile.length > 0
          enabled: root.selectedFile.length > 0
          bordered: true
          fontFamily: Style.font.family
          fontSize: Style.font.bodySmall
          foreground: Commons.Color.foreground
          background: Commons.Color.background
          accent: Commons.Color.accent
          onClicked: root.confirmSelection()
        }
      }
    }
  }
}

import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
  id: root

  property var panelRoot: null
  property var strings: null

  spacing: Style.space(8)

  PanelSectionHeader {
    width: parent.width
    text: root.strings ? root.strings.t("section.motion") : ""
  }

  Toggle {
    width: parent.width
    label: root.strings ? root.strings.t("motion.animations") : ""
    description: root.strings ? root.strings.t("motion.animationsHint") : ""
    checked: root.panelRoot ? root.panelRoot.animationsEnabled : true
    foreground: Commons.Color.popups.text
    accent: Commons.Color.accent
    onClicked: if (root.panelRoot) root.panelRoot.setValue("animations.enabled", !root.panelRoot.animationsEnabled)
  }

  Toggle {
    width: parent.width
    label: root.strings ? root.strings.t("motion.glint") : ""
    description: root.strings ? root.strings.t("motion.glintHint") : ""
    checked: root.panelRoot ? root.panelRoot.glintEnabled : true
    foreground: Commons.Color.popups.text
    accent: Commons.Color.accent
    onClicked: if (root.panelRoot) root.panelRoot.setValue("animations.glint", !root.panelRoot.glintEnabled)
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

  Toggle {
    width: parent.width
    label: root.strings ? root.strings.t("clock.seconds") : ""
    checked: root.panelRoot ? root.panelRoot.secondsEnabled : false
    foreground: Commons.Color.popups.text
    accent: Commons.Color.accent
    onClicked: if (root.panelRoot) root.panelRoot.setValue("clock.seconds", !root.panelRoot.secondsEnabled)
  }

  Column {
    width: parent.width
    spacing: Style.spacing.xs

    PlainText {
      width: parent.width
      text: root.strings ? root.strings.t("motion.fade") + " · " + Commons.I18n.formatNumber(Math.round(fadeSlider.liveValue)) : ""
    }

    PanelSlider {
      id: fadeSlider
      width: parent.width
      bar: root.panelRoot ? root.panelRoot.bar : null
      value: root.panelRoot ? root.panelRoot.fade : 220
      minimum: 0
      maximum: 2000
      step: 20
      integer: true
      onReleased: function (next) {
        if (root.panelRoot)
          root.panelRoot.setValue("animations.fade", Math.round(next));
      }
    }
  }

  Column {
    width: parent.width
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

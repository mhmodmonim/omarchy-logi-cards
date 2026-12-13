import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons as Commons

Item {
  id: root
  property var shell: null
  property var manifest: null
  property bool suspended: false
  property var batteries: []
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Process {
    id: reader
    command: ["timeout", "25", "/usr/bin/python", "-I", decodeURIComponent(Qt.resolvedUrl("battery.py").toString().replace(/^file:\/\//, ""))]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const next = JSON.parse(text)
          if (Array.isArray(next) && JSON.stringify(next) !== JSON.stringify(root.batteries))
            root.batteries = next
        } catch (e) {
          // Never keep stale cards after a failed read or timeout.
          root.batteries = []
        }
      }
    }
  }
  Timer {
    interval: root.batteries.length > 0 ? 30000 : 60000
    running: !root.suspended
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!reader.running) reader.running = true
  }
  IpcHandler {
    target: "logitechDesktop"
    function status(): string { return JSON.stringify(root.batteries) }
  }
  Variants {
    model: Quickshell.screens
    PanelWindow {
      required property var modelData
      screen: modelData
      visible: !root.suspended && root.batteries.length > 0
      anchors.top: true
      anchors.right: true
      margins.right: 24
      margins.top: 24
      implicitWidth: 212
      implicitHeight: Math.max(1, Math.min(root.batteries.length * 120 - 10, modelData.height - 120))
      color: "transparent"
      exclusionMode: ExclusionMode.Normal
      WlrLayershell.namespace: "logitech-desktop"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      ListView {
        anchors.fill: parent
        spacing: 10
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.batteries
        delegate: Rectangle {
          id: card
          required property var modelData
          readonly property var reading: modelData
          readonly property int level: reading.level ?? -1
          readonly property bool charging: reading.charging
          readonly property bool full: reading.full
          readonly property bool low: !charging && !full && (reading.coarse
            ? ["lowLevel", "critical", "empty"].includes(reading.coarse) : level <= 15)
          readonly property bool showBadge: charging || (full && reading.coarse !== "full") || (low && !reading.coarse)
          readonly property color ink: low ? Commons.Color.urgent : Commons.Color.accent
          width: 212
          height: 110
          radius: 16
          color: Commons.Color.background
          border.width: pointer.containsMouse || low ? 3 : 1
          border.color: pointer.containsMouse || low ? ink : Commons.Color.muted
          Text {
            x: 14; y: 10
            width: parent.width - 28
            textFormat: Text.PlainText
            elide: Text.ElideRight
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 15
            readonly property string label: card.reading && card.reading.name
              ? card.reading.name.replace(/ for Business$/i, "") : strings.t(card.reading.kind)
            text: (card.reading.kind === "keyboard" ? "󰌌  " : "󰍽  ") + label
            font.family: Commons.Style.font.family
            font.pixelSize: 18
            font.bold: true
            color: Commons.Color.foreground
          }
          Text {
            x: 14; y: card.reading.coarse ? 48 : 38
            width: card.showBadge ? 92 : 184
            height: 40
            verticalAlignment: Text.AlignVCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 14
            text: card.reading.coarse ? strings.t(card.low && card.reading.coarse === "lowLevel" ? "low" : card.reading.coarse)
                                     : strings.t("percent").arg(Commons.I18n.formatNumber(card.level, 0))
            font.pixelSize: card.reading.coarse ? 24 : 32
            color: card.low && card.reading.coarse ? card.ink : Commons.Color.foreground
            font.bold: true
          }
          Rectangle {
            x: 108; y: 35; width: 90; height: 46
            radius: 9
            visible: card.showBadge
            color: card.charging ? "transparent" : card.ink
            Text {
              anchors.centerIn: parent
              width: parent.width - 6
              height: parent.height - 2
              verticalAlignment: Text.AlignVCenter
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.WordWrap
              fontSizeMode: Text.Fit
              minimumPixelSize: 12
              text: card.charging ? "⚡︎\n" + strings.t("charging")
                   : card.full ? strings.t("full") : strings.t("low")
              color: card.charging ? Commons.Color.accent : Commons.Color.background
              font.pixelSize: 17
              font.bold: true
            }
          }
          Rectangle {
            visible: !card.reading.coarse
            x: 14; y: 86; width: 184; height: 10; radius: 5
            color: Commons.Color.background
            border.color: Commons.Color.muted
            Rectangle {
              width: parent.width * Math.min(100, Math.max(0, card.level)) / 100
              height: parent.height; radius: 6
              color: card.ink
            }
          }
          MouseArea {
            id: pointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
              if (mouse.button === Qt.LeftButton) Quickshell.execDetached(["solaar"])
              else if (!reader.running) reader.running = true
            }
          }
        }
      }
    }
  }
}

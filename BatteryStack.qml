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
  property var batteries: null
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Process {
    id: reader
    command: ["timeout", "25", "/usr/bin/python", "-I", decodeURIComponent(Qt.resolvedUrl("battery.py").toString().replace(/^file:\/\//, ""))]
    stdout: StdioCollector {
      onStreamFinished: {
        try { root.batteries = JSON.parse(text) || {} }
        catch (e) { root.batteries = {} }
      }
    }
  }
  Timer {
    interval: root.batteries && root.batteries.keyboard && root.batteries.mouse ? 30000 : 60000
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
      visible: !root.suspended
      anchors.top: true
      anchors.right: true
      margins.right: 24
      margins.top: 24
      implicitWidth: 212
      implicitHeight: 230
      color: "transparent"
      exclusionMode: ExclusionMode.Normal
      WlrLayershell.namespace: "logitech-desktop"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      Column {
        spacing: 10
        Repeater {
          model: ["keyboard", "mouse"]
          Rectangle {
            id: card
            required property string modelData
            readonly property var reading: root.batteries && root.batteries[modelData]
            readonly property int level: reading ? reading.level : -1
            readonly property bool charging: !!reading && reading.charging
            readonly property bool full: !!reading && reading.full
            readonly property bool low: level >= 0 && level <= 15 && !charging && !full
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
                ? card.reading.name.replace(/ for Business$/i, "") : strings.t(card.modelData)
              text: (card.modelData === "keyboard" ? "󰌌  " : "󰍽  ") + label
              font.family: Commons.Style.font.family
              font.pixelSize: 18
              font.bold: true
              color: Commons.Color.foreground
            }
            Text {
              x: 14; y: 38
              text: card.level >= 0 ? strings.t("percent").arg(Commons.I18n.formatNumber(card.level, 0))
                                    : strings.t(root.batteries ? "offline" : "checking")
              font.pixelSize: card.level >= 0 ? 32 : 20
              font.bold: true
              color: Commons.Color.foreground
            }
            Rectangle {
              x: 108; y: 35; width: 90; height: 46
              radius: 9
              visible: card.low || card.charging || card.full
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
}

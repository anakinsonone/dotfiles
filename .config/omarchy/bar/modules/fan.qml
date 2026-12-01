import QtQuick
import Quickshell.Io

// Physical fan toggle. Talks to /usr/local/bin/fanctl, which writes the same
// EC byte as the fanon/fanoff aliases. Left click toggles, right click re-reads.
Item {
  id: root

  property var bar
  property string moduleName: "fan"
  property var settings

  // "on" | "off" | "unknown"
  property string fanState: "unknown"

  // Only a confirmed "on" draws the running fan. The old test singled out
  // "off", so "unknown" -- the startup state, and what a failed probe leaves
  // behind -- rendered as a running fan and claimed the fans were on.
  readonly property string fanIcon: fanState === "on" ? "󰈐" : "󰠝"

  implicitWidth: bar && bar.vertical ? bar.barSize : icon.implicitWidth + 10
  implicitHeight: bar ? bar.barSize : 26

  function fanctl(action) {
    if (proc.running)
      return
    proc.command = ["sudo", "-n", "/usr/local/bin/fanctl", action]
    proc.running = true
  }

  function tooltipText() {
    if (fanState === "unknown")
      return "Fan: unknown (is fanctl installed?)"
    return "Fan: " + fanState + " — click to turn " + (fanState === "on" ? "off" : "on")
  }

  Process {
    id: proc
    command: ["sudo", "-n", "/usr/local/bin/fanctl", "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        const out = text.trim()
        root.fanState = (out === "on" || out === "off") ? out : "unknown"
        if (mouse.containsMouse && root.bar)
          root.bar.showTooltip(root, root.tooltipText())
      }
    }
  }

  Timer {
    interval: 5000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.fanctl("status")
  }

  Text {
    id: icon
    anchors.centerIn: parent
    text: root.fanIcon
    color: root.bar ? root.bar.foreground : "white"
    opacity: root.fanState === "on" ? 1.0 : 0.45
    font.family: root.bar ? root.bar.fontFamily : "monospace"
    font.pixelSize: 14

    transform: Rotation {
      id: spin
      origin.x: icon.width / 2
      origin.y: icon.height / 2
      angle: 0
    }

    Behavior on opacity {
      NumberAnimation { duration: 150 }
    }
  }

  // Only the running fan spins; the crossed-out glyph parks upright.
  NumberAnimation {
    target: spin
    property: "angle"
    from: 0
    to: 360
    duration: 2500
    loops: Animation.Infinite
    running: root.fanState === "on"
    onRunningChanged: if (!running) spin.angle = 0
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onEntered: if (root.bar) root.bar.showTooltip(root, root.tooltipText())
    onExited: if (root.bar) root.bar.hideTooltip(root)
    onClicked: event => root.fanctl(event.button === Qt.RightButton ? "status" : "toggle")
  }
}

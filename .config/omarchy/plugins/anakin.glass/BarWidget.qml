import QtQuick
import Quickshell
import Quickshell.Io
import qs.Ui
import qs.Commons

// Bar icon for Liquid Glass (omarchy-liquid-glass). Full strength with glass
// everywhere, half with glass on the shell or the windows only, faded off.
// Left click toggles everything; right click opens the per-part menu.
BarWidget {
  id: root
  moduleName: "anakin.glass"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property string togglesDir: Quickshell.env("HOME") + "/.local/state/omarchy/toggles/hypr"
  property bool shellOn: false
  property bool windowsOn: false

  // The command writes these files from outside; existence is the state.
  function refresh() {
    if (!probe.running) probe.running = true
  }
  Process {
    id: probe
    command: ["sh", "-c", "d=\"$1\"; [ -f \"$d/anakin-shell-glass.lua\" ] && echo shell; [ -f \"$d/window-glassy.lua\" ] && echo windows; true", "sh", root.togglesDir]
    stdout: StdioCollector {
      onStreamFinished: {
        root.shellOn = text.indexOf("shell") !== -1
        root.windowsOn = text.indexOf("windows") !== -1
      }
    }
  }
  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  ShellIpc {
    target: "anakin.glass"
    function refresh(): void { root.refresh() }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "󰂵"
    opacity: root.shellOn && root.windowsOn ? 1 : (root.shellOn || root.windowsOn ? 0.7 : 0.4)
    tooltipText: "Liquid Glass: " + (root.shellOn && root.windowsOn ? "everywhere"
      : root.shellOn ? "shell only" : root.windowsOn ? "windows only" : "off")
      + "\nClick: toggle all · Right-click: choose"
    onPressed: function(b) {
      if (b === Qt.RightButton) Quickshell.execDetached(["omarchy", "menu", "summon", "glass"])
      else Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/omarchy-liquid-glass", "toggle", "all"])
    }
  }
}

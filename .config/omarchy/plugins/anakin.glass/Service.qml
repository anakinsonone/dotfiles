import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons

// Liquid Glass housekeeping that needs to watch the desktop: when a window
// enters or leaves fullscreen, have omarchy-liquid-glass turn a fullscreen
// kitty solid and give it its glass back afterwards.
Item {
  id: root

  property var shell: null
  property var manifest: null

  function sync() {
    Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/omarchy-liquid-glass", "fullscreen-sync"])
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "fullscreen" || event.name === "closewindow") debounce.restart()
    }
  }

  Timer {
    id: debounce
    interval: 60
    onTriggered: root.sync()
  }

  Component.onCompleted: root.sync()
}

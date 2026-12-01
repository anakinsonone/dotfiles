import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons

// Notification Center, after macOS: everything Omarchy's notification service
// showed in the last 24 hours, grouped by app, in a sheet that slides in from
// the right edge of the focused monitor. Read-only over Omarchy's own record;
// clearing only hides entries here (see CenterState.qml).
//
//   omarchy-shell anakin.notifications toggle    (also SUPER+N and the bell)
Item {
  id: root

  property var shell: null
  property var manifest: null

  CenterState { id: centerState }
  Apps { id: appsHelper }

  readonly property alias store: centerState
  readonly property alias apps: appsHelper

  property bool opened: false
  // The monitor the sheet opened on; it stays there until closed.
  property string screenName: ""

  function open() {
    var mon = Hyprland.focusedMonitor
    root.screenName = mon ? mon.name : ""
    root.opened = true
    centerState.markSeen()
  }
  function close() {
    if (!root.opened) return
    root.opened = false
    // What arrived while it was open has been seen too.
    centerState.markSeen()
  }
  function toggle() { if (root.opened) root.close(); else root.open() }

  function toggleDnd() {
    Quickshell.execDetached(["omarchy-shell", "-q", "notifications", "toggleDnd"])
  }

  ShellIpc {
    target: "anakin.notifications"

    function toggle(): void { root.toggle() }
    function open(): void { root.open() }
    function close(): void { root.close() }
    function clear(): void { centerState.clearAll() }
    function unread(): string { return String(centerState.unread) }
  }

  Variants {
    model: Quickshell.screens

    delegate: Component {
      NotificationSheet {
        required property var modelData

        screen: modelData
        monitorName: modelData.name
        center: root
      }
    }
  }
}

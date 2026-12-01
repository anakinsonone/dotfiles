import QtQuick
import Quickshell
import qs.Ui
import qs.Commons
import qs.Commons as Commons

// Bar bell: click opens the Notification Center. A badge counts what arrived
// since it was last opened; the bell turns to its silenced form under
// Do Not Disturb.
BarWidget {
  id: root
  moduleName: "anakin.notifications"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  CenterState { id: centerState }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: centerState.doNotDisturb ? "󰂛" : (centerState.unread > 0 ? "󰂞" : "󰂚")
    tooltipText: centerState.unread > 0
      ? centerState.unread + (centerState.unread === 1 ? " new notification" : " new notifications")
      : "Notifications"
    onPressed: function(b) {
      Quickshell.execDetached(["omarchy-shell", "-q", "anakin.notifications", "toggle"])
    }
  }

  Rectangle {
    visible: centerState.unread > 0
    readonly property int size: Math.round(14 * Style.fontScale)
    width: Math.max(size, badgeText.implicitWidth + Math.round(6 * Style.fontScale))
    height: size
    radius: size / 2
    x: button.width / 2 + Math.round(1 * Style.fontScale)
    y: Math.round(button.height / 2 - size - 1 * Style.fontScale)
    color: Commons.Color.accent
    Text {
      id: badgeText
      anchors.centerIn: parent
      text: centerState.unread > 99 ? "99+" : String(centerState.unread)
      color: Commons.Color.background
      font.family: Style.fontFamily
      font.pixelSize: Math.round(9 * Style.fontScale)
      font.weight: Font.Bold
    }
  }
}

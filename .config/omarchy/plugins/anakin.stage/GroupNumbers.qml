import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// With stage mode off, Hyprland draws its own tab bar over each group. This
// click-through overlay puts a number badge at the start of every tab, the
// number SUPER+ALT+<n> switches to.
PanelWindow {
  id: overlay

  property var stage: null

  readonly property var monitor: Hyprland.monitorFor(screen)
  readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1

  // Nothing while stage mode draws its own badges, or while a special
  // workspace (scratchpad, quake console) is open over this one.
  readonly property var state: (!stage || stage.active || stage.specialOpenOn(monitor))
    ? { fullscreen: false, groups: [] } : stage.groupsOn(activeId)
  // A stacked tab bar runs vertically; leave that layout alone.
  readonly property bool supported: !!stage && !stage.groupbar.stacked
  readonly property bool shown: supported && !state.fullscreen && state.groups.length > 0

  visible: overlay.shown
  color: "transparent"
  WlrLayershell.namespace: "anakin-stage-numbers"
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  exclusionMode: ExclusionMode.Ignore
  // Draw only; every click goes to the windows and tabs underneath.
  mask: Region {}

  anchors {
    left: true
    right: true
    top: true
    bottom: true
  }

  Repeater {
    model: overlay.state.groups

    delegate: Item {
      id: group
      required property var modelData

      readonly property var gb: overlay.stage ? overlay.stage.groupbar : ({})
      readonly property var first: modelData.members[0]
      readonly property int count: modelData.members.length
      // The tab bar sits on top of the group's windows: the title row, then
      // the indicator line, then the gap down to the window.
      readonly property real barBottom: first.y - (overlay.monitor ? overlay.monitor.y : 0) - (gb.gapsOut || 0)
      readonly property real rowTop: barBottom - (gb.indicatorHeight || 0) - (gb.indicatorGap || 0) - (gb.height || 0)
      readonly property real tabWidth: (first.w - (gb.gapsIn || 0) * (count - 1)) / count

      Repeater {
        model: group.modelData.members

        delegate: NumberBadge {
          required property var modelData
          required property int index

          size: Math.max(14, Math.min(20, (group.gb.height || 22) - 4))
          number: modelData.index
          highlighted: modelData.front
          x: Math.round(group.first.x - (overlay.monitor ? overlay.monitor.x : 0) + index * (group.tabWidth + (group.gb.gapsIn || 0)) + 4)
          y: Math.round(group.rowTop + ((group.gb.height || 22) - height) / 2)
        }
      }
    }
  }
}

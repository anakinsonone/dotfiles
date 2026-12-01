import QtQuick
import Quickshell
import qs.Ui
import qs.Commons

// Bar icon: click toggles Stage Manager. Full strength while on, faded off.
BarWidget {
  id: root
  moduleName: "anakin.stage"

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  StageState { id: stageState }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // nf-fa-columns
    text: ""
    opacity: stageState.enabled ? 1 : 0.45
    tooltipText: stageState.enabled ? "Stage Manager: on" : "Stage Manager: off"
    onPressed: function(b) { stageState.toggle() }
  }
}

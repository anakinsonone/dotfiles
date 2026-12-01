import QtQuick
import Quickshell
import Quickshell.Io

// On/off state shared by the service and the bar icon, kept in a file so it
// survives shell restarts and both sides see a toggle at once.
Item {
  id: state

  readonly property string dir: Quickshell.env("HOME") + "/.local/state/anakin-stage"
  readonly property string path: dir + "/state"
  readonly property bool enabled: String(file.text() || "").trim() !== "off"

  function setEnabled(value) {
    Quickshell.execDetached(["mkdir", "-p", state.dir])
    file.setText(value ? "on\n" : "off\n")
  }

  function toggle() { state.setEnabled(!state.enabled) }

  FileView {
    id: file
    path: state.path
    watchChanges: true
    printErrors: false
    atomicWrites: true
    onFileChanged: reload()
  }
}

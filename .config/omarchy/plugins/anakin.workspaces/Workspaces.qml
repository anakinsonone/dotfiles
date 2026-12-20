import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "omarchy.workspaces"

  // Every monitor has workspaces 1-10 of its own, which Hyprland numbers in a
  // block of ten per monitor: 1-10, 11-20, and so on (see
  // default/hypr/monitor-workspaces.lua). Each bar shows its own monitor's
  // block. Stock relabels the block back to 1-10 so every bar reads the same;
  // this one shows Hyprland's own number, so a workspace is called the same
  // thing here, in hyprctl, and on the other monitor's bar.
  readonly property int slots: 10

  readonly property var monitor: {
    var window = root.QsWindow.window
    var screen = window ? window.screen : null
    return screen ? Hyprland.monitorFor(screen) : Hyprland.focusedMonitor
  }
  readonly property string monitorName: root.monitor ? root.monitor.name : ""

  // Connector -> block, from the file Hyprland keeps them in.
  property var blocks: ({})

  function readBlocks(text) {
    var next = {}
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
      var fields = lines[i].split("\t")
      if (fields.length >= 3 && fields[1] !== "") next[fields[1]] = parseInt(fields[0], 10)
    }
    root.blocks = next
  }

  FileView {
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/monitor-workspaces"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.readBlocks(text())
    onLoadFailed: root.readBlocks("")
  }

  function blockOf(id) {
    return Math.floor((id - 1) / root.slots)
  }

  function slotOf(id) {
    return (id - 1) % root.slots + 1
  }

  function activeWorkspaceId() {
    return root.monitor && root.monitor.activeWorkspace ? root.monitor.activeWorkspace.id : -1
  }

  // Until Hyprland has written the file, the workspace a monitor shows is in
  // its own block.
  readonly property int block: {
    var block = root.blocks[root.monitorName]
    if (block !== undefined) return block
    var active = root.activeWorkspaceId()
    return active > 0 ? root.blockOf(active) : 0
  }

  function workspaceById(id) {
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      if (values[i].id === id) return values[i]
    }

    return null
  }

  // The first five of the monitor's own, and any of the rest that exist. After
  // them come workspaces that are only visiting: those of a monitor that is
  // unplugged, which had no room to join this one's.
  function workspaceIds() {
    var base = root.block * root.slots
    // Only what is in use: stock seeds slots 1-5 whether or not they exist.
    // The shown workspace is added below, so an empty one you are on still
    // appears. Hyprland discards an empty workspace once it is left.
    var ids = []
    var shown = root.activeWorkspaceId()
    if (shown > 0 && root.blockOf(shown) === root.block) ids.push(shown)
    var guests = []
    var values = Hyprland.workspaces.values

    for (var i = 0; i < values.length; i++) {
      var id = values[i].id
      if (id <= 0) continue
      var inUse = values[i].toplevels.values.length > 0
      if (root.blockOf(id) === root.block) {
        if (inUse && ids.indexOf(id) === -1) ids.push(id)
      } else if (values[i].monitor && values[i].monitor.name === root.monitorName) {
        guests.push(id)
      }
    }

    ids.sort(function(left, right) { return left - right })
    guests.sort(function(left, right) { return left - right })
    return ids.concat(guests)
  }

  function dispatch(expression) {
    if (root.bar) root.bar.run("hyprctl dispatch " + Util.shellQuote(expression))
  }

  function focusWorkspace(id) {
    if (root.blockOf(id) === root.block) {
      root.dispatch("o.workspaces.focus(" + root.slotOf(id) + ", \"" + root.monitorName + "\")")
    } else {
      root.dispatch("hl.dsp.focus({ workspace = \"" + id + "\" })")
    }
  }

  // A wheel notch moves one entry along the row, and a touchpad adds up its
  // smaller deltas until they make a notch's worth.
  property real wheelAccumulator: 0

  function scrollWorkspaces(delta) {
    var wheel = Util.wheelSteps(root.wheelAccumulator, delta)
    root.wheelAccumulator = wheel.remainder
    if (wheel.steps === 0) return

    // Holds at either end rather than wrapping, so a touchpad swipe that runs
    // long stops on the last workspace.
    var ids = root.workspaceIds()
    var index = ids.indexOf(root.activeWorkspaceId())
    if (index === -1) return
    var target = ids[Util.clamp(index - wheel.steps, 0, ids.length - 1)]
    if (target !== ids[index]) root.focusWorkspace(target)
  }

  // The workspace each monitor shows carries its layout: a square tiles, a
  // circle scrolls, and a triangle floats. Clicking it cycles to the next one,
  // as Super + L does.
  property string activeMode: "dwindle"
  property bool modeStale: false

  function modeGlyph(mode) {
    if (mode === "scrolling") return "󰝥"
    if (mode === "floating") return "󰔶"
    return "󱓻"
  }

  // A layout only changes through the layout commands, which ask for a refresh,
  // or a config reload, so each workspace's mode is read once and cached rather
  // than running the script on every workspace switch.
  property var modeCache: ({})
  property int modeGeneration: 0
  property int modeProcWorkspace: -1
  property int modeProcGeneration: 0

  function showActiveMode() {
    var mode = root.modeCache[root.activeWorkspaceId()]
    if (mode !== undefined) root.activeMode = mode
    else readMode()
  }

  function readMode() {
    if (modeProc.running) {
      root.modeStale = true
      return
    }
    var id = root.activeWorkspaceId()
    if (id === -1) return
    root.modeProcWorkspace = id
    root.modeProcGeneration = root.modeGeneration
    modeProc.command = ["omarchy-hyprland-workspace-layout-current", String(id)]
    modeProc.running = true
  }

  function refresh() {
    root.modeCache = ({})
    root.modeGeneration++
    readMode()
  }

  // The layout commands act on the focused workspace, so a click on another
  // monitor's bar focuses that monitor first.
  function cycleLayout() {
    if (!root.bar) return
    var command = "omarchy-hyprland-workspace-layout-toggle"
    if (root.monitor && !root.monitor.focused) {
      command = "hyprctl dispatch " + Util.shellQuote("hl.dsp.focus({ monitor = \"" + root.monitorName + "\" })") + " >/dev/null && " + command
    }
    root.bar.run(command)
  }

  Component.onCompleted: {
    refresh()
    Hyprland.refreshWorkspaces()
    Hyprland.refreshToplevels()
    noteFocus()
  }

  function peek(id) {
    if (root.cardOpen && root.hoverId === id) { root.close(); return }
    for (var i = 0; i < repeater.count; i++) {
      var item = repeater.itemAt(i)
      if (item && item.modelData === id && item.occupied) {
        root.hoverItem = item
        root.hoverId = id
        root.cardOpen = true
        popup.anchor.updateAnchor()
        return
      }
    }
  }
  onMonitorChanged: root.showActiveMode()

  Connections {
    target: root.monitor
    function onActiveWorkspaceChanged() { root.showActiveMode() }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var name = event ? String(event.name) : ""
      if (name === "configreloaded") root.refresh()
      // An X11 window's class is only known by asking.
      if (name === "openwindow") Hyprland.refreshToplevels()
      // Quickshell credits every workspace switch to the focused monitor, as
      // the event doesn't say which one switched, and misses the workspace a
      // monitor falls back to when its own is moved away. Moving workspaces
      // between monitors switches the others, so ask Hyprland for the truth.
      // A workspace that changes number is only learned by asking too. Every
      // bar shares what Hyprland answers, so one asks after a plain switch.
      var switched = name === "workspacev2" && root.monitor !== null && root.monitor.focused
      if (switched || name === "moveworkspacev2" || name === "changeworkspaceid") {
        Hyprland.refreshMonitors()
        Hyprland.refreshWorkspaces()
      }
    }
  }

  Process {
    id: modeProc
    stdout: StdioCollector {
      onStreamFinished: {
        var mode = text.trim()
        // A read that started before a refresh may predate the change.
        if (!mode || root.modeProcGeneration !== root.modeGeneration) return
        root.modeCache[root.modeProcWorkspace] = mode
        if (root.modeProcWorkspace === root.activeWorkspaceId()) root.activeMode = mode
      }
    }
    onExited: {
      if (!root.modeStale) return
      root.modeStale = false
      // Deferred: the process still reports running while it signals exit.
      Qt.callLater(root.showActiveMode)
    }
  }

  // Super + L and the default layout change the mode without a focus change,
  // so they ask every bar to read it again.
  ShellIpc {
    target: "omarchy.workspaces"

    function refresh(): void { root.broadcast("refresh") }

    // Open or close a workspace's window card without the pointer, by the
    // number shown on the bar: omarchy-shell omarchy.workspaces peek 3
    function peek(id: int): void {
      // Every monitor's bar has a copy; the one showing that number answers.
      var items = root.bar && typeof root.bar.moduleWidgets === "function" ? root.bar.moduleWidgets(root.moduleName) : [root]
      for (var i = 0; i < items.length; i++) {
        if (items[i] && typeof items[i].peek === "function") items[i].peek(id)
      }
    }
  }

  // ── Window icons ──────────────────────────────────────────────────────
  // Each number carries the icon of the window focused on that workspace,
  // and hovering it lists every window there. Hyprland says which window a
  // workspace focused last only when asked, so focus changes are noted here
  // as they happen and its answer is the fallback.
  property var lastFocused: ({})

  function addressOf(toplevel) {
    return String(toplevel && toplevel.address ? toplevel.address : "").replace(/^0x/, "").toLowerCase()
  }

  function noteFocus() {
    var toplevel = Hyprland.activeToplevel
    if (!toplevel || !toplevel.workspace) return
    var address = root.addressOf(toplevel)
    if (address === "" || root.lastFocused[toplevel.workspace.id] === address) return
    var next = Object.assign({}, root.lastFocused)
    next[toplevel.workspace.id] = address
    root.lastFocused = next
  }

  function focusedToplevel(workspace) {
    if (!workspace) return null
    var list = workspace.toplevels.values
    if (list.length === 0) return null
    var ipc = workspace.lastIpcObject
    var wanted = [root.lastFocused[workspace.id], ipc ? ipc.lastwindow : ""]
    for (var w = 0; w < wanted.length; w++) {
      var address = String(wanted[w] || "").replace(/^0x/, "").toLowerCase()
      if (address === "") continue
      for (var i = 0; i < list.length; i++) {
        if (root.addressOf(list[i]) === address) return list[i]
      }
    }
    return list[0]
  }

  // Every window on a workspace, the focused one first.
  function windowsOf(workspace) {
    if (!workspace) return []
    var focused = root.focusedToplevel(workspace)
    var list = workspace.toplevels.values
    var out = focused ? [focused] : []
    for (var i = 0; i < list.length; i++) {
      if (list[i] !== focused) out.push(list[i])
    }
    return out
  }

  function appIdOf(toplevel) {
    if (!toplevel) return ""
    if (toplevel.wayland && toplevel.wayland.appId) return String(toplevel.wayland.appId)
    var ipc = toplevel.lastIpcObject
    return ipc && ipc["class"] ? String(ipc["class"]) : ""
  }

  // The app's desktop entry names its icon, as the dock looks it up; an app
  // without one gets the generic icon.
  function iconSource(appId) {
    var id = String(appId || "")
    var candidates = []
    var entry = id !== "" ? DesktopEntries.heuristicLookup(id) : null
    if (entry && entry.icon) candidates.push(String(entry.icon))
    if (id !== "") { candidates.push(id); candidates.push(id.toLowerCase()) }
    for (var i = 0; i < candidates.length; i++) {
      if (candidates[i].charAt(0) === "/") return "file://" + candidates[i]
      var themed = Quickshell.iconPath(candidates[i], true)
      if (themed.length > 0) return themed
    }
    return Quickshell.iconPath("application-x-executable", true)
  }

  function focusWindow(toplevel) {
    var address = root.addressOf(toplevel)
    if (!/^[0-9a-f]+$/.test(address)) return
    root.close()
    root.dispatch("hl.dsp.focus({ window = \"address:0x" + address + "\" })")
  }

  // The card of a workspace's windows, opened by resting the pointer on its
  // number and closed a moment after the pointer leaves both.
  property var hoverItem: null
  property int hoverId: -1
  property bool cardOpen: false
  property string cardTitle: ""
  readonly property var cardWindows: root.cardOpen ? root.windowsOf(root.workspaceById(root.hoverId)) : []
  readonly property int cardMaxIcons: 12

  function close() {
    cardOpen = false
    cardTitle = ""
  }

  function hoverButton(item, id, inside, occupied) {
    if (inside && occupied) {
      closeTimer.stop()
      if (root.hoverItem !== item) root.cardTitle = ""
      root.hoverItem = item
      root.hoverId = id
      if (root.cardOpen) popup.anchor.updateAnchor()
      else openTimer.restart()
    } else {
      if (root.hoverItem === item || !inside) openTimer.stop()
      closeTimer.restart()
    }
  }

  Timer {
    id: openTimer
    interval: 300
    onTriggered: if (root.hoverItem && root.hoverItem.hoverInside) root.cardOpen = true
  }

  Timer {
    id: closeTimer
    interval: 220
    onTriggered: {
      if (popup.containsMouse) return
      if (root.hoverItem && root.hoverItem.hoverInside && root.hoverItem.occupied) return
      root.close()
    }
  }

  Connections {
    target: Hyprland
    function onActiveToplevelChanged() { root.noteFocus() }
  }

  readonly property real trailingGap: root.vertical ? 0 : Style.spaceReal(1.5)

  implicitWidth: grid.implicitWidth + trailingGap
  implicitHeight: grid.implicitHeight

  GridLayout {
    id: grid
    anchors.fill: parent
    anchors.rightMargin: root.trailingGap
    columns: root.vertical ? 1 : root.workspaceIds().length
    columnSpacing: root.vertical ? 0 : Style.space(1)
    rowSpacing: root.vertical ? Style.space(2) : 0

    Repeater {
      id: repeater
      model: root.workspaceIds()

      WidgetButton {
        id: slot
        required property int modelData


        readonly property var workspace: root.workspaceById(modelData)
        readonly property bool occupied: workspace !== null && workspace.toplevels.values.length > 0
        readonly property bool shown: root.monitor !== null && root.monitor.activeWorkspace !== null && root.monitor.activeWorkspace.id === modelData
        readonly property bool firstGuest: root.blockOf(modelData) !== root.block && index > 0 && root.blockOf(root.workspaceIds()[index - 1]) === root.block
        required property int index

        // A gap sets visiting workspaces apart from the monitor's own.
        Layout.leftMargin: firstGuest && !root.vertical ? Style.space(6) : 0
        Layout.topMargin: firstGuest && root.vertical ? Style.space(6) : 0

        // The focused window's icon rides beside the number, so the button
        // draws both itself in place of the stock label.
        readonly property var focusedWindow: root.focusedToplevel(workspace)
        readonly property string focusedIcon: focusedWindow && !vertical ? root.iconSource(root.appIdOf(focusedWindow)) : ""
        readonly property real iconSize: Style.spaceReal(14)
        readonly property real iconGap: Style.spaceReal(4)
        readonly property real contentWidth: numberText.implicitWidth + (focusedIcon !== "" ? iconSize + iconGap : 0)
        readonly property bool hoverInside: slotHover.hovered

        bar: root.bar
        text: String(modelData)
        labelVisible: false
        opacity: occupied || shown ? 1 : 0.5
        horizontalMargin: 6
        verticalPadding: 6
        // Two-digit numbers need more room than the stock single slot digit.
        // The button's own vertical/barSize, not root's: this binding also
        // depends on labelWidth, so it re-runs while the widget is being
        // built and torn down, when root is not reliably there.
        fixedWidth: vertical ? barSize
                             : Math.max(Style.space(20), contentWidth + Style.spaceReal(10))
        fixedHeight: root.barSize
        onPressed: function() {
          if (shown) root.cycleLayout()
          else root.focusWorkspace(modelData)
        }
        onWheelMoved: function(delta) { root.scrollWorkspaces(delta) }

        HoverHandler {
          id: slotHover
          onHoveredChanged: root.hoverButton(slot, slot.modelData, hovered, slot.occupied)
        }

        FontMetrics {
          id: numberMetrics
          font: numberText.font
        }

        Row {
          anchors.centerIn: parent
          spacing: slot.iconGap
          scale: slot.pressScale

          Text {
            id: numberText
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            // The figures' middle, not the line box's, as the stock label.
            anchors.verticalCenterOffset: slot.vertical ? 0
              : (numberMetrics.descent - numberMetrics.ascent + numberMetrics.tightBoundingRect("0").height) / 2
            text: slot.text
            color: slot.foreground
            font.family: slot.fontFamily
            font.pixelSize: slot.fontSize
            renderType: Text.NativeRendering
          }

          IconImage {
            visible: slot.focusedIcon !== ""
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: slot.iconSize
            source: slot.focusedIcon
            opacity: slot.shown ? 1 : 0.75
          }
        }

        // A box rather than swapping the numeral out: these numerals are
        // horizontal strokes, and losing the digit is what made the previous
        // marker unreadable.
        Rectangle {
          visible: shown
          anchors.centerIn: parent
          width: Math.max(Style.spaceReal(15), contentWidth + Style.spaceReal(7))
          height: parent.height - Style.spaceReal(7)
          radius: Style.spaceReal(3)
          color: "transparent"
          border.width: Math.max(1, Style.spaceReal(1))
          border.color: foreground
        }
      }
    }
  }

  PopupCard {
    id: popup
    anchorItem: root.hoverItem ? root.hoverItem : root
    bar: root.bar
    owner: root
    triggerMode: "hover"
    open: root.cardOpen && root.cardWindows.length > 0
    contentWidth: popup.fittedContentWidth(Math.max(Style.space(200), iconRow.implicitWidth))
    contentHeight: popup.fittedContentHeight(cardColumn.implicitHeight)
    onContainsMouseChanged: if (!containsMouse) closeTimer.restart()

    Column {
      id: cardColumn
      width: parent.width
      spacing: Style.space(8)

      Row {
        id: iconRow
        spacing: Style.space(8)

        Repeater {
          model: root.cardWindows.slice(0, root.cardMaxIcons)

          Item {
            id: windowIcon
            required property var modelData
            required property int index
            width: Style.space(30)
            height: Style.space(30)

            // The focused window, first in the row, is underlined.
            Rectangle {
              visible: windowIcon.index === 0 && root.cardWindows.length > 1
              anchors.horizontalCenter: parent.horizontalCenter
              anchors.bottom: parent.bottom
              anchors.bottomMargin: -Style.spaceReal(4)
              width: Style.spaceReal(12)
              height: Math.max(1, Style.spaceReal(2))
              radius: height / 2
              color: Commons.Color.popups.text
            }

            IconImage {
              anchors.fill: parent
              source: root.iconSource(root.appIdOf(windowIcon.modelData))
              scale: iconArea.pressed ? 0.94 : 1
            }

            MouseArea {
              id: iconArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onContainsMouseChanged: {
                if (containsMouse) root.cardTitle = String(windowIcon.modelData.title || "")
              }
              onClicked: root.focusWindow(windowIcon.modelData)
            }
          }
        }

        Text {
          visible: root.cardWindows.length > root.cardMaxIcons
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: "+" + Commons.I18n.formatNumber(root.cardWindows.length - root.cardMaxIcons)
          color: Commons.Color.popups.text
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
      }

      // The title of the window under the pointer, or of the focused one.
      Text {
        width: parent.width
        textFormat: Text.PlainText
        elide: Text.ElideRight
        maximumLineCount: 1
        text: root.cardTitle !== "" ? root.cardTitle
          : (root.cardWindows.length > 0 ? String(root.cardWindows[0].title || "") : "")
        color: Commons.Color.popups.text
        opacity: 0.8
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }
}

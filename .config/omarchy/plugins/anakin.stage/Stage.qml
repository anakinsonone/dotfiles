import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons

// Stage Manager for Hyprland groups. On a workspace that holds a group, the
// group's front window is the "stage" and its other members wait as live,
// tilted previews in a strip on the left, which reserves its own space so the
// tiles shrink to make room. Hyprland's tab bar is switched off while this is
// on: the strip replaces it. Click a preview to bring that window forward.
//
//   omarchy-shell anakin.stage toggle    (also SUPER+Z and the bar icon)
Item {
  id: root

  property var shell: null
  property var manifest: null

  StageState { id: stageState }

  // ── Icon files the icon theme misses ─────────────────────────────────────
  // Quickshell.iconPath finds nothing for some names that only exist as
  // hicolor or pixmap files (zed, ai.opencode, brave-desktop), so the strip
  // keeps its own index of those files, largest size first, scalable best.
  property var iconFiles: ({})
  Process {
    id: iconScan
    running: true
    command: ["sh", "-c", "for d in \"$HOME/.local/share/icons/hicolor\" /usr/share/icons/hicolor; do [ -d \"$d\" ] && find \"$d\" -path '*/apps/*' \\( -name '*.svg' -o -name '*.png' \\) 2>/dev/null; done; find /usr/share/pixmaps -maxdepth 1 \\( -name '*.svg' -o -name '*.png' \\) 2>/dev/null"]
    stdout: StdioCollector {
      onStreamFinished: {
        var rank = function(path) {
          if (path.indexOf("/scalable/") !== -1) return 100000
          var m = /\/(\d+)x\d+\//.exec(path)
          return m ? Number(m[1]) : 1
        }
        var best = {}, score = {}
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
          var path = lines[i]
          if (!path) continue
          var name = path.substring(path.lastIndexOf("/") + 1).replace(/\.(svg|png)$/, "")
          var r = rank(path)
          if (best[name] === undefined || r > score[name]) { best[name] = path; score[name] = r }
        }
        root.iconFiles = best
      }
    }
  }
  readonly property bool active: stageState.enabled

  // ── Hyprland's tab bar follows the toggle ────────────────────────────────
  function syncGroupbar() {
    var lua = "hl.config({ group = { groupbar = { enabled = " + (root.active ? "false" : "true") + " } } })"
    Quickshell.execDetached(["hyprctl", "eval", lua])
  }
  onActiveChanged: {
    syncGroupbar()
    settle()
  }
  Component.onCompleted: {
    syncGroupbar()
    readGroupbar()
    readBaseGaps()
    Hyprland.refreshToplevels()
  }

  // Leave every workspace with its normal gap when the plugin goes away.
  Component.onDestruction: {
    var rules = []
    for (var id in root.appliedGaps) rules.push(root.gapRule(id, root.baseGaps[3]))
    if (rules.length > 0) Quickshell.execDetached(["hyprctl", "eval", rules.join("\n")])
  }

  // ── Keep Hyprland's window snapshot fresh ────────────────────────────────
  // Group membership and the front window come from Hyprland's IPC snapshot,
  // which Quickshell only re-reads on request.
  readonly property var refreshEvents: [
    "openwindow", "closewindow", "movewindow", "movewindowv2",
    "activewindow", "activewindowv2", "workspace", "workspacev2",
    "togglegroup", "moveintogroup", "moveoutofgroup", "changefloatingmode",
    "fullscreen", "focusedmon", "focusedmonv2", "windowtitle", "windowtitlev2"
  ]

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      var name = event ? String(event.name) : ""
      // A config reload puts the tab bar back; take it away again.
      if (name === "configreloaded") {
        root.syncGroupbar()
        root.readGroupbar()
        // A reload drops runtime workspace rules; write them all again.
        root.appliedGaps = ({})
        root.readBaseGaps()
        gapTimer.restart()
      }
      if (name === "activespecial") root.noteSpecial(String(event.data || ""))
      if (root.refreshEvents.indexOf(name) >= 0) refreshTimer.restart()
    }
  }

  // ── Special workspaces (scratchpad, quake console, …) ────────────────────
  // They open over the regular workspace, which Hyprland still reports as
  // active, so the strip and badges would float on top of them. Track which
  // monitors have one open: { monitorName: true }.
  property var specialMonitors: ({})

  // "special:scratchpad,HDMI-A-2" when one opens, ",HDMI-A-2" when it closes.
  function noteSpecial(data) {
    var cut = data.lastIndexOf(",")
    if (cut < 0) return
    var next = Object.assign({}, root.specialMonitors)
    var monitorName = data.slice(cut + 1)
    if (data.slice(0, cut).length > 0) next[monitorName] = true
    else delete next[monitorName]
    root.specialMonitors = next
  }

  function specialOpenOn(monitor) {
    return !!monitor && root.specialMonitors[monitor.name] === true
  }

  // Seed from Hyprland, for a special workspace already open at startup.
  Process {
    id: specialProc
    command: ["hyprctl", "monitors", "-j"]
    running: true
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var next = {}
          var monitors = JSON.parse(text)
          for (var i = 0; i < monitors.length; i++) {
            var special = monitors[i].specialWorkspace
            if (special && special.name) next[monitors[i].name] = true
          }
          root.specialMonitors = next
        } catch (e) {}
      }
    }
  }

  // Coalesces a burst of events (a group toggle fires several) into one read.
  Timer {
    id: refreshTimer
    interval: 40
    onTriggered: Hyprland.refreshToplevels()
  }

  // Toggling the tab bar or a workspace gap moves windows without any event,
  // so the snapshot keeps their old places and the badges land wrong. Read it
  // again once the layout has moved, and once more after it has animated.
  function settle() {
    settleTimer.pass = 0
    settleTimer.restart()
  }
  Timer {
    id: settleTimer
    property int pass: 0
    interval: 120
    onTriggered: {
      Hyprland.refreshToplevels()
      if (++pass < 2) { interval = 500; restart() } else interval = 120
    }
  }

  // ── Helpers shared by the strips ─────────────────────────────────────────
  function normalizeAddress(address) {
    var a = String(address || "")
    return a.indexOf("0x") === 0 ? a : "0x" + a
  }

  function bringForward(address) {
    if (!address) return
    var step = "hl.dsp.focus({ window = \"address:" + root.normalizeAddress(address) + "\" })"
    Util.execDetached("hyprctl dispatch " + Util.shellQuote(step))
  }

  // The desktop entry that owns a window. Web apps and some Electron apps
  // only match through StartupWMClass, which heuristicLookup misses.
  function entryFor(appId) {
    if (!appId) return null
    var apps = DesktopEntries.applications.values
    for (var i = 0; i < apps.length; i++) {
      if (apps[i].startupClass && apps[i].startupClass === appId) return apps[i]
    }
    // A web app's class names the browser that runs it
    // (chrome-gemini.google.com__app-Default, brave-..., chromium-...), and
    // its desktop entry may name another one. Match on the part after it.
    var web = root.webAppKey(appId)
    if (web) {
      for (var j = 0; j < apps.length; j++) {
        if (apps[j].startupClass && root.webAppKey(apps[j].startupClass) === web) return apps[j]
      }
    }
    return DesktopEntries.heuristicLookup(appId)
  }

  function webAppKey(appClass) {
    var m = /^[a-z0-9]+-(.+__.*)$/i.exec(String(appClass || ""))
    return m ? m[1] : ""
  }

  function appName(appId) {
    var entry = root.entryFor(appId)
    if (entry && entry.name) return String(entry.name)
    return String(appId || "").split(".").pop()
  }

  function appIcon(appId) {
    var entry = root.entryFor(appId)
    var icon = entry && entry.icon ? String(entry.icon) : String(appId || "")
    if (icon.indexOf("/") === 0) return "file://" + icon
    var themed = Quickshell.iconPath(icon, true)
    if (themed) return themed
    var file = root.iconFiles[icon]
    return file ? "file://" + file : ""
  }

  // ── Groups on a workspace, shared by the strip and the number overlay ────
  // Returns { fullscreen, groups: [{ key, members: [{ toplevel, address,
  // appId, title, x, y, w, h, front, index }] }] }. index is the 1-based
  // position in the group, the same one SUPER+ALT+<n> switches to.
  function groupsOn(workspaceId) {
    var result = { fullscreen: false, groups: [] }
    if (!(workspaceId >= 1)) return result

    var byAddress = {}
    var toplevels = Hyprland.toplevels.values
    for (var i = 0; i < toplevels.length; i++) {
      var t = toplevels[i]
      if (!t.workspace || t.workspace.id !== workspaceId) continue
      var ipc = t.lastIpcObject || {}
      if (ipc.fullscreen >= 2) result.fullscreen = true
      byAddress[root.normalizeAddress(t.address)] = { toplevel: t, ipc: ipc }
    }

    var seenGroup = {}
    for (var addr in byAddress) {
      var list = byAddress[addr].ipc.grouped
      // A QVariantList from the IPC object: list-like, but not a JS Array.
      if (!list || !(list.length >= 2)) continue
      var key = String(list[0])
      if (seenGroup[key]) continue
      seenGroup[key] = true

      var members = []
      for (var m = 0; m < list.length; m++) {
        var entry = byAddress[root.normalizeAddress(list[m])]
        if (!entry || !entry.toplevel.wayland) continue
        var w = entry.toplevel.wayland
        var at = entry.ipc.at || [0, 0]
        var size = entry.ipc.size || [16, 9]
        members.push({
          toplevel: entry.toplevel,
          address: entry.toplevel.address,
          appId: String(w.appId || ""),
          title: String(entry.ipc.title || w.title || ""),
          x: at[0], y: at[1],
          w: Math.max(1, size[0]), h: Math.max(1, size[1]),
          // Hyprland 0.56 marks waiting members visible: false, not hidden.
          front: !(entry.ipc.hidden === true || entry.ipc.visible === false),
          index: m + 1
        })
      }
      if (members.length > 0) result.groups.push({ key: key, members: members })
    }
    return result
  }

  // ── Per-workspace room for the strip ─────────────────────────────────────
  // The strip's space is a left gap on each workspace that holds a group,
  // not a monitor-wide reserved zone. A reserved zone made Hyprland resize
  // every window on the monitor whenever the strip came or went, i.e. on
  // most workspace switches; with per-workspace gaps each workspace keeps
  // its own layout and a switch moves nothing.
  function stripWidth(screenWidth) {
    var card = Math.round(Math.min(340, Math.max(200, screenWidth * 0.1)))
    return card + Math.round(22 * Style.fontScale) * 2
  }

  // The room kept free at the left edge: the waiting previews rest mostly off
  // screen with only this much of them showing, and slide out on hover.
  function peekWidth() {
    return Math.round(52 * Style.fontScale)
  }

  // Workspace ids that hold a group, with the left room their monitor needs.
  readonly property var stagedWorkspaces: {
    var out = {}
    if (!root.active) return out
    var toplevels = Hyprland.toplevels.values
    for (var i = 0; i < toplevels.length; i++) {
      var t = toplevels[i]
      var ws = t.workspace
      if (!ws || ws.id < 1 || out[ws.id] !== undefined) continue
      var ipc = t.lastIpcObject || {}
      if (!ipc.grouped || !(ipc.grouped.length >= 2)) continue
      var mon = ws.monitor
      var screens = Quickshell.screens
      var width = 1920
      for (var j = 0; j < screens.length; j++) {
        if (mon && screens[j].name === mon.name) width = screens[j].width
      }
      out[ws.id] = root.peekWidth()
    }
    return out
  }

  // Base gaps_out [top, right, bottom, left], read from Hyprland.
  property var baseGaps: [5, 5, 5, 5]
  // What has been written per workspace id: the left gap, or absent.
  property var appliedGaps: ({})

  onStagedWorkspacesChanged: gapTimer.restart()
  onBaseGapsChanged: gapTimer.restart()

  // Settles a burst of changes into one batch of rules.
  Timer {
    id: gapTimer
    interval: 30
    onTriggered: root.syncGaps()
  }

  function gapRule(id, left) {
    var g = root.baseGaps
    return "hl.workspace_rule({ workspace = \"" + id + "\", gaps_out = { top = " + g[0]
      + ", right = " + g[1] + ", bottom = " + g[2] + ", left = " + left + " } })"
  }

  function syncGaps() {
    var want = root.stagedWorkspaces
    var next = {}
    var rules = []
    for (var id in want) {
      var left = root.baseGaps[3] + want[id]
      next[id] = left
      if (root.appliedGaps[id] !== left) rules.push(root.gapRule(id, left))
    }
    // Workspaces that no longer hold a group get their normal gap back.
    for (var old in root.appliedGaps) {
      if (next[old] === undefined) rules.push(root.gapRule(old, root.baseGaps[3]))
    }
    root.appliedGaps = next
    if (rules.length > 0) {
      Quickshell.execDetached(["hyprctl", "eval", rules.join("\n")])
      root.settle()
    }
  }

  function readBaseGaps() {
    if (!gapsProc.running) gapsProc.running = true
  }

  Process {
    id: gapsProc
    command: ["hyprctl", "getoption", "general:gaps_out", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var parts = String(JSON.parse(text).css || "").trim().split(/\s+/).map(Number)
          if (parts.length === 1) parts = [parts[0], parts[0], parts[0], parts[0]]
          if (parts.length === 2) parts = [parts[0], parts[1], parts[0], parts[1]]
          if (parts.length === 3) parts = [parts[0], parts[1], parts[2], parts[1]]
          if (parts.length === 4 && parts.every(function(n) { return n >= 0 })) root.baseGaps = parts
        } catch (e) {}
      }
    }
  }

  // Hyprland's tab bar geometry, read from its live options so the number
  // badges land on the tabs whatever the config says.
  property var groupbar: ({ height: 22, indicatorGap: 5, indicatorHeight: 1, gapsIn: 5, gapsOut: 0, stacked: false })

  function readGroupbar() {
    if (!groupbarProc.running) groupbarProc.running = true
  }

  Process {
    id: groupbarProc
    command: ["bash", "-c", "for k in height indicator_gap indicator_height gaps_in gaps_out stacked; do hyprctl getoption group:groupbar:$k -j | tr -d '\\n'; echo; done"]
    stdout: StdioCollector {
      onStreamFinished: {
        var next = Object.assign({}, root.groupbar)
        var names = { height: "height", indicator_gap: "indicatorGap", indicator_height: "indicatorHeight", gaps_in: "gapsIn", gaps_out: "gapsOut", stacked: "stacked" }
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
          try {
            var o = JSON.parse(lines[i])
            var k = String(o.option || "").split(":").pop()
            if (!names[k]) continue
            next[names[k]] = o.int !== undefined ? o.int : (o.bool !== undefined ? o.bool : next[names[k]])
          } catch (e) {}
        }
        root.groupbar = next
      }
    }
  }

  ShellIpc {
    target: "anakin.stage"

    function toggle(): void { stageState.toggle() }
    function on(): void { stageState.setEnabled(true) }
    function off(): void { stageState.setEnabled(false) }
  }

  Variants {
    model: Quickshell.screens

    delegate: Component {
      StageStrip {
        required property var modelData

        screen: modelData
        stage: root
      }
    }
  }

  // With stage mode off, number badges ride on Hyprland's own tab bar.
  Variants {
    model: Quickshell.screens

    delegate: Component {
      GroupNumbers {
        required property var modelData

        screen: modelData
        stage: root
      }
    }
  }
}

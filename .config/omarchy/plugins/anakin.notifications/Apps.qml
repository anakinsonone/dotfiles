import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// App lookups for notifications: the desktop entry behind a sender, its icon,
// and the window to bring forward. The same matching as anakin.stage:
// StartupWMClass first, web apps whatever browser runs them, and icon files
// the icon theme misses.
Item {
  id: apps

  function webAppKey(appClass) {
    var m = /^[a-z0-9]+-(.+__.*)$/i.exec(String(appClass || ""))
    return m ? m[1] : ""
  }

  function norm(s) { return String(s || "").toLowerCase().replace(/[^a-z0-9]+/g, "") }

  // A notification names its sender loosely: an icon name, an app name.
  function entryFor(row) {
    var list = DesktopEntries.applications.values
    var candidates = [row.appIcon, row.app]
    for (var c = 0; c < candidates.length; c++) {
      var want = String(candidates[c] || "")
      if (!want) continue
      var n = apps.norm(want)
      for (var i = 0; i < list.length; i++) {
        var e = list[i]
        if ((e.startupClass && apps.norm(e.startupClass) === n) || apps.norm(e.id) === n
            || apps.norm(e.icon) === n || apps.norm(e.name) === n) return e
      }
      var found = DesktopEntries.heuristicLookup(want)
      if (found) return found
    }
    return null
  }

  function iconFor(row) {
    var entry = apps.entryFor(row)
    var names = []
    if (entry && entry.icon) names.push(String(entry.icon))
    if (row.appIcon) names.push(row.appIcon)
    for (var i = 0; i < names.length; i++) {
      var icon = names[i]
      if (icon.indexOf("/") === 0) return "file://" + icon
      var themed = Quickshell.iconPath(icon, true)
      if (themed) return themed
      var file = apps.iconFiles[icon]
      if (file) return "file://" + file
    }
    return ""
  }

  function nameFor(row) {
    var entry = apps.entryFor(row)
    return entry && entry.name ? String(entry.name) : row.app
  }

  // Bring the sender's window forward, or start the app when none is open.
  function open(row) {
    var entry = apps.entryFor(row)
    var wanted = []
    if (entry && entry.startupClass) wanted.push(apps.norm(entry.startupClass))
    if (entry && entry.id) wanted.push(apps.norm(entry.id))
    if (row.appIcon) wanted.push(apps.norm(row.appIcon))
    wanted.push(apps.norm(row.app))
    var webKey = entry && entry.startupClass ? apps.webAppKey(entry.startupClass) : ""

    var best = null, bestFocus = 1e9
    var tops = Hyprland.toplevels.values
    for (var i = 0; i < tops.length; i++) {
      var t = tops[i]
      var ipc = t.lastIpcObject || {}
      var cls = String(ipc["class"] || (t.wayland ? t.wayland.appId : ""))
      var hit = wanted.indexOf(apps.norm(cls)) !== -1 || (webKey && apps.webAppKey(cls) === webKey)
      if (!hit) continue
      var focus = ipc.focusHistoryID !== undefined ? Number(ipc.focusHistoryID) : 9999
      if (focus < bestFocus) { best = t; bestFocus = focus }
    }
    if (best) {
      var address = String(best.address || "")
      if (address.indexOf("0x") !== 0) address = "0x" + address
      // Hyprland's Lua config takes dispatches as Lua.
      Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.focus({ window = \"address:" + address + "\" })"])
      return true
    }
    if (entry) { entry.execute(); return true }
    return false
  }

  // Icon files the theme misses (hicolor and pixmaps), largest size first.
  property var iconFiles: ({})
  Process {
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
        apps.iconFiles = best
      }
    }
  }
}

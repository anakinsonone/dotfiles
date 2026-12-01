import QtQuick
import Quickshell
import Quickshell.Io

// The Notification Center's data, shared by the service and the bar icon
// (each makes one; they agree through the files).
//
// Read only: Omarchy's notification service keeps what is on screen in
// live.json and everything that closed in the last 24 hours in history.json,
// and rewrites both from memory, so nothing here ever writes to them. What
// the user cleared, and when the center was last looked at, live in this
// plugin's own file instead.
Item {
  id: cs

  readonly property string omarchyDir: Quickshell.env("HOME") + "/.local/state/omarchy/notifications"
  readonly property string ownDir: Quickshell.env("HOME") + "/.local/state/anakin"
  readonly property real retentionSeconds: 24 * 3600

  // Ticks once a minute so relative times and the 24-hour cut stay current.
  property real now: Date.now() / 1000
  Timer {
    interval: 60000
    running: true
    repeat: true
    onTriggered: cs.now = Date.now() / 1000
  }

  // ── Liquid Glass for the shell (omarchy-liquid-glass) ──────────────────
  // On while its Hyprland toggle file exists; checked every couple of seconds.
  property bool glass: false
  Process {
    id: glassProbe
    command: ["sh", "-c", "[ -f \"$HOME/.local/state/omarchy/toggles/hypr/anakin-shell-glass.lua\" ] && echo on; true"]
    stdout: StdioCollector { onStreamFinished: cs.glass = text.indexOf("on") !== -1 }
  }
  Timer {
    interval: 2000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!glassProbe.running) glassProbe.running = true
  }

  // ── Own state ────────────────────────────────────────────────────────────
  readonly property var own: {
    var o = {}
    try { o = JSON.parse(ownFile.text() || "{}") || {} } catch (e) { o = {} }
    return {
      seenUntil: Number(o.seenUntil || 0),
      clearedBefore: Number(o.clearedBefore || 0),
      dismissed: (o.dismissed && typeof o.dismissed === "object") ? o.dismissed : {}
    }
  }

  function writeOwn(change) {
    var next = { seenUntil: cs.own.seenUntil, clearedBefore: cs.own.clearedBefore,
                 dismissed: Object.assign({}, cs.own.dismissed) }
    change(next)
    // Keys that have aged out of Omarchy's history no longer need hiding.
    var known = {}
    for (var i = 0; i < cs.all.length; i++) known[cs.all[i].key] = true
    for (var k in next.dismissed) if (!known[k]) delete next.dismissed[k]
    Quickshell.execDetached(["mkdir", "-p", cs.ownDir])
    ownFile.setText(JSON.stringify(next) + "\n")
  }

  function markSeen() {
    var t = Date.now() / 1000
    if (t - cs.own.seenUntil < 1) return
    writeOwn(function(o) { o.seenUntil = t })
  }
  function dismiss(key) { writeOwn(function(o) { o.dismissed[key] = true }) }
  function dismissGroup(groupKey) {
    writeOwn(function(o) {
      for (var i = 0; i < cs.entries.length; i++)
        if (cs.entries[i].groupKey === groupKey) o.dismissed[cs.entries[i].key] = true
    })
  }
  function clearAll() {
    var t = Date.now() / 1000
    writeOwn(function(o) { o.clearedBefore = t; o.dismissed = {} })
  }

  // The service and the bar icon each hold a copy of this file, and an
  // atomic write (a rename) does not reach the other copy's watch, nor does
  // a watch set up before the file first exists. It is tiny: re-read it.
  Timer {
    interval: 1500
    running: true
    repeat: true
    onTriggered: ownFile.reload()
  }

  FileView {
    id: ownFile
    path: cs.ownDir + "/notification-center.json"
    watchChanges: true
    printErrors: false
    atomicWrites: true
    onFileChanged: reload()
  }

  // ── Omarchy's record ─────────────────────────────────────────────────────
  FileView {
    id: liveFile
    path: cs.omarchyDir + "/live.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }
  FileView {
    id: historyFile
    path: cs.omarchyDir + "/history.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }
  FileView {
    id: quietFile
    path: cs.omarchyDir + "/quiet.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
  }

  readonly property bool doNotDisturb: {
    try { return JSON.parse(quietFile.text() || "{}").dnd === true } catch (e) { return false }
  }

  function parseRows(text) {
    try {
      var rows = JSON.parse(text || "[]")
      return Array.isArray(rows) ? rows : []
    } catch (e) { return [] }
  }

  function clean(row, onScreen) {
    var str = function(v) { return v === undefined || v === null ? "" : String(v) }
    var ts = Number(row.ts || 0)
    return {
      key: str(row.key),
      app: str(row.app) || str(row.source) || "Notification",
      appIcon: str(row.appIcon),
      glyph: str(row.glyph),
      summary: str(row.summary),
      body: str(row.body),
      groupKey: str(row.groupKey) || ("app:" + str(row.app).toLowerCase()),
      urgency: Number(row.urgency || 1),
      ts: ts,
      onScreen: onScreen
    }
  }

  // Everything still within 24 hours: on screen first, then history, newest
  // first, each key once.
  readonly property var all: {
    var cutoff = cs.now - cs.retentionSeconds
    var seen = {}, out = []
    var add = function(rows, onScreen) {
      for (var i = 0; i < rows.length; i++) {
        var r = cs.clean(rows[i], onScreen)
        if (!r.key || seen[r.key] || r.ts < cutoff) continue
        if (!r.summary && !r.body) continue
        seen[r.key] = true
        out.push(r)
      }
    }
    add(cs.parseRows(liveFile.text()), true)
    add(cs.parseRows(historyFile.text()), false)
    out.sort(function(a, b) { return b.ts - a.ts })
    return out
  }

  // What the center shows: all, minus what the user cleared.
  readonly property var entries: cs.all.filter(function(r) {
    return r.ts > cs.own.clearedBefore && cs.own.dismissed[r.key] !== true
  })

  readonly property int unread: {
    var n = 0
    for (var i = 0; i < cs.entries.length; i++) if (cs.entries[i].ts > cs.own.seenUntil) n++
    return n
  }

  // [{ groupKey, app, appIcon, glyph, latest, items: [...] }], newest group first.
  readonly property var groups: {
    var byKey = {}, order = []
    for (var i = 0; i < cs.entries.length; i++) {
      var r = cs.entries[i]
      if (!byKey[r.groupKey]) {
        byKey[r.groupKey] = { groupKey: r.groupKey, app: r.app, appIcon: r.appIcon, glyph: r.glyph, latest: r.ts, items: [] }
        order.push(byKey[r.groupKey])
      }
      byKey[r.groupKey].items.push(r)
    }
    return order
  }

  function relativeTime(ts) {
    var d = Math.max(0, cs.now - ts)
    if (d < 60) return "now"
    if (d < 3600) return Math.floor(d / 60) + "m"
    if (d < 86400) return Math.floor(d / 3600) + "h"
    return Math.floor(d / 86400) + "d"
  }
}

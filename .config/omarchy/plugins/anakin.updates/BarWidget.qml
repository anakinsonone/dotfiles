import QtQuick
import Quickshell.Io
import Quickshell.Networking
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Package update counter. Once an hour (and when the network comes back, the
// card opens, or an update finishes) it asks pacman's `checkupdates` and
// `yay -Qua` what is waiting and shows how many. Nothing is installed from
// here: "Update now" opens Omarchy's own updater.
BarWidget {
  id: root
  moduleName: "anakin.updates"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // One entry per waiting package: "name old -> new", AUR ones marked.
  property var packages: []
  readonly property int count: packages.length
  property bool checkedOnce: false
  property bool failed: false
  property bool refreshPending: false
  property var checkedAt: null
  property bool popupOpen: false

  readonly property int maxShown: 12
  readonly property int maxPackages: 2000
  readonly property int maxLineLength: 90

  function close() { popupOpen = false }

  function refresh() {
    if (checkProc.running) refreshPending = true
    else checkProc.running = true
  }

  function runUpdate() {
    close()
    if (root.bar) root.bar.run("omarchy-launch-floating-terminal-with-presentation omarchy-update")
  }

  // Command output is untrusted: keep only lines shaped like a package
  // update, bounded in length and number.
  function parse(text) {
    var out = []
    var bad = false
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length && out.length < maxPackages; i++) {
      var line = lines[i].trim()
      if (line === "") continue
      if (line === "!failed") { bad = true; continue }
      var aur = false
      if (line.indexOf("aur ") === 0) { aur = true; line = line.slice(4) }
      if (!/^[A-Za-z0-9@._+-]+ \S+ -> \S+$/.test(line)) continue
      if (line.length > maxLineLength) line = line.slice(0, maxLineLength - 1) + "…"
      out.push({ text: line, aur: aur })
    }
    return { packages: out, failed: bad }
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  ShellIpc {
    target: "anakin.updates"
    function refresh(): void { root.broadcast("refresh") }
    function toggle(): void { root.popupOpen = !root.popupOpen }
  }

  Process {
    id: checkProc
    // Each monitor's bar has its own copy of this widget; the lock keeps
    // their checks from running into each other. checkupdates exits 2 when
    // nothing is waiting and 1 when it could not check.
    command: ["sh", "-c",
      "exec 9>\"${XDG_RUNTIME_DIR:-/tmp}/anakin-updates.lock\"; flock -w 120 9; "
      + "timeout 90 checkupdates --nocolor 2>/dev/null; rc=$?; "
      + "[ $rc -eq 0 ] || [ $rc -eq 2 ] || echo '!failed'; "
      + "command -v yay >/dev/null 2>&1 && timeout 60 yay -Qua --color never 2>/dev/null | sed 's/ \\[[^]]*\\]$//; s/^/aur /'; true"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var result = root.parse(text)
        root.failed = result.failed
        // A failed check keeps what was known rather than claiming zero.
        if (!result.failed || result.packages.length > 0) root.packages = result.packages
        root.checkedOnce = true
        root.checkedAt = new Date()
      }
    }
    onExited: {
      if (root.refreshPending) {
        root.refreshPending = false
        Qt.callLater(root.refresh)
      }
    }
  }

  readonly property bool online: Networking.connectivity === NetworkConnectivity.Full
  onOnlineChanged: if (online) root.refresh()
  onPopupOpenChanged: if (popupOpen) root.refresh()

  Timer {
    interval: 3600000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.count > 0 ? "\u{F03D4} " + Commons.I18n.formatNumber(root.count) : "\u{F03D7}"
    dimmed: root.count === 0
    tooltipText: root.popupOpen ? ""
      : !root.checkedOnce ? strings.t("tooltip.checking")
      : root.failed ? strings.t("tooltip.failed")
      : root.count === 0 ? strings.t("tooltip.none")
      : strings.tn("tooltip.count", root.count).arg(Commons.I18n.formatNumber(root.count))
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.refresh()
      else if (mouseButton === Qt.MiddleButton) root.runUpdate()
      else root.popupOpen = !root.popupOpen
    }
  }

  component PlainText: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
    width: parent ? parent.width : implicitWidth
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(360))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(6)

      PlainText {
        text: root.count > 0
          ? strings.tn("card.title", root.count).arg(Commons.I18n.formatNumber(root.count))
          : strings.t("card.none")
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }

      PlainText {
        visible: root.failed
        text: strings.t("card.failed")
        wrapMode: Text.WordWrap
        elide: Text.ElideNone
        opacity: 0.7
      }

      Repeater {
        model: root.packages.slice(0, root.maxShown)
        PlainText {
          required property var modelData
          text: (modelData.aur ? "AUR  " : "") + modelData.text
          font.family: root.bar ? root.bar.fontFamily : Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }

      PlainText {
        visible: root.count > root.maxShown
        text: strings.tn("card.more", root.count - root.maxShown).arg(Commons.I18n.formatNumber(root.count - root.maxShown))
        opacity: 0.7
      }

      PlainText {
        visible: root.checkedAt !== null
        text: root.checkedAt
          ? strings.t("card.checked").arg(Qt.locale(Commons.I18n.formatLocale).toString(root.checkedAt, "HH:mm"))
          : ""
        font.pixelSize: Style.font.bodySmall
        opacity: 0.6
      }

      Row {
        spacing: Style.space(8)
        Button {
          visible: root.count > 0
          text: strings.t("card.update")
          bordered: true
          onClicked: root.runUpdate()
        }
        Button {
          text: strings.t("card.refresh")
          bordered: true
          onClicked: root.refresh()
        }
      }
    }
  }
}

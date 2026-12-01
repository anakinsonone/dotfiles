import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.Ui
import qs.Commons

// Media player bar widget.
//
// Compact state: play/pause glyph + "Title · Artist" (scrolling marquee if
// the text overflows). Only visible when something is playing.
//
// On hover: a PopupCard drops down showing album art, track metadata,
// previous/play-pause/next buttons, and a seek bar with time readout.
BarWidget {
  id: root
  moduleName: "anakin.media"

  // ── Media service bridge ──────────────────────────────────────────────
  readonly property var mediaService: bar?.shell?.firstPartyServiceFor("omarchy.media")
  readonly property var activePlayer: mediaService ? mediaService.activePlayer : null
  readonly property var sourcePlayers: mediaService ? mediaService.sourcePlayers : []

  // The packaged service throws away an explicit source choice whenever some
  // other player is holding an idle Pipewire stream — Spotify keeps one open
  // while paused — so with everything paused its `activePlayer` stays pinned
  // to Spotify and the card could only ever resume that one. Keep the card's
  // own choice here and let it win.
  property string selectedKey: ""

  readonly property var selectedPlayer: {
    if (selectedKey === "" || !mediaService) return null
    var list = sourcePlayers
    for (var i = 0; i < list.length; i++) {
      if (list[i] && mediaService.playerKey(list[i]) === selectedKey) return list[i]
    }
    return null
  }

  // Everything below drives off this rather than the service's pick. A manual
  // choice is for a quiet moment, so a player that actually starts playing
  // takes the widget back.
  readonly property var player: {
    var picked = selectedPlayer
    if (!picked) return activePlayer
    if (!picked.isPlaying && activePlayer && activePlayer.isPlaying) return activePlayer
    return picked
  }

  readonly property bool hasMedia: player !== null && (player.trackTitle || player.trackArtist)
  readonly property string playIcon: player && player.isPlaying ? "󰏤" : "󰐊"
  readonly property string title: player ? (player.trackTitle || "") : ""
  readonly property string artist: player ? (player.trackArtist || "") : ""
  readonly property string album: player ? (player.trackAlbum || "") : ""
  readonly property string artUrl: player && player.trackArtUrl ? player.trackArtUrl : ""
  readonly property string identity: player ? (player.identity || player.desktopEntry || "") : ""

  // ── Popup state ───────────────────────────────────────────────────────
  // Click-driven. PopupCard runs a HyprlandFocusGrab in click mode and calls
  // close() on its `owner` when the grab is cleared by an outside click.
  property bool popupVisible: false

  function close() { popupVisible = false }

  // playerForAction() returns an explicitly targeted player before it applies
  // any "what's playing" heuristic, so naming the target is what makes a
  // paused, stream-less player controllable at all.
  function targetKey() {
    return mediaService && player ? mediaService.playerKey(player) : ""
  }

  property real maxLabelWidth: 180

  // ── Sizing ────────────────────────────────────────────────────────────
  visible: hasMedia
  implicitWidth: hasMedia ? row.implicitWidth + Style.space(14) : 0
  implicitHeight: barSize

  // ── Position timer for seekbar ────────────────────────────────────────
  Timer {
    id: positionTimer
    interval: 1000
    running: root.popupVisible && root.player && root.player.isPlaying
    repeat: true
    onTriggered: {
      if (root.player) root.player.positionChanged()
    }
  }

  // ── Compact bar content ───────────────────────────────────────────────
  Row {
    id: row
    anchors.centerIn: parent
    spacing: Style.space(6)

    // Play/pause glyph
    Text {
      id: glyph
      anchors.verticalCenter: parent.verticalCenter
      text: root.playIcon
      color: root.player && root.player.isPlaying ? root.bar.barForeground : Qt.darker(root.bar.barForeground, 1.5)
      font.family: root.bar.fontFamily
      font.pixelSize: Style.font.body
      Behavior on color {
        enabled: !root.bar || root.bar.foregroundAnimationEnabled
        ColorAnimation { duration: 160 }
      }
    }

    // Scrolling title · artist label
    Item {
      id: scrollClip
      width: Math.min(root.maxLabelWidth, labelText.implicitWidth)
      height: glyph.height
      clip: true
      anchors.verticalCenter: parent.verticalCenter
      visible: !root.bar.vertical && root.title !== ""

      Text {
        id: labelText
        text: root.title + (root.artist ? "  ·  " + root.artist : "")
        color: root.bar.barForeground
        font.family: root.bar.fontFamily
        font.pixelSize: Style.font.body
        anchors.verticalCenter: parent.verticalCenter

        property bool needsScroll: implicitWidth > scrollClip.width

        NumberAnimation on x {
          id: scrollAnim
          // Paused media holds still; a title creeping past a stopped player
          // reads as motion for no reason.
          running: labelText.needsScroll && !root.popupVisible && !root.bar.vertical
                   && root.player && root.player.isPlaying
          onRunningChanged: if (!running) labelText.x = 0
          loops: Animation.Infinite
          duration: Math.max(6000, labelText.implicitWidth * 25)
          from: scrollClip.width
          to: -labelText.implicitWidth
          easing.type: Easing.Linear
        }
      }
    }
  }

  // ── Mouse handling for bar area ───────────────────────────────────────
  // A single area covers the widget and picks its action from where the press
  // landed: the glyph toggles playback, everything else opens the card. The
  // glyph is only a glyph wide, so its hit zone is padded rather than the
  // glyph being drawn bigger.
  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: root.player ? Qt.PointingHandCursor : Qt.ArrowCursor
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton

    function overGlyph(x) {
      return x <= glyph.mapToItem(root, glyph.width, 0).x + Style.space(4)
    }

    onClicked: function(mouse) {
      if (!root.player || !root.mediaService) return
      if (mouse.button === Qt.MiddleButton) {
        root.mediaService.runAction("next", false, root.targetKey())
      } else if (overGlyph(mouse.x)) {
        root.mediaService.runAction("playPause", false, root.targetKey())
      } else {
        root.popupVisible = !root.popupVisible
      }
    }
    onWheel: function(wheel) {
      if (!root.player) return
      if (wheel.angleDelta.y > 0 && root.mediaService) root.mediaService.runAction("previous", false, root.targetKey())
      else if (wheel.angleDelta.y < 0 && root.mediaService) root.mediaService.runAction("next", false, root.targetKey())
    }
    onEntered: if (root.bar) root.bar.showTooltip(root, root.hasMedia ? (root.title + (root.artist ? " — " + root.artist : "")) : "")
    onExited: if (root.bar) root.bar.hideTooltip(root)
  }

  // ── Click popup ───────────────────────────────────────────────────────
  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupVisible
    contentWidth: popup.fittedContentWidth(Style.space(320))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      anchors.fill: parent
      spacing: Style.space(10)

      // ── App identity ──────────────────────────────────────────
      Text {
        text: root.identity
        color: Qt.darker(root.bar.foreground, 1.6)
        font.family: root.bar.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1.2
        elide: Text.ElideRight
        width: parent.width
        visible: text !== ""
      }

      // ── Artwork + track info ──────────────────────────────────
      Row {
        spacing: Style.space(10)
        width: parent.width

        BorderSurface {
          width: Style.space(64)
          height: Style.space(64)
          radius: Style.spacing.labelGap
          color: Style.normalFillFor(root.bar.foreground, Color.accent)
          borderSpec: Border.controlSpec("normal", root.bar.foreground, Color.accent)

          Image {
            anchors.fill: parent
            anchors.margins: Style.space(2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            source: root.artUrl
            visible: source !== ""
          }

          Text {
            anchors.centerIn: parent
            visible: root.artUrl === ""
            text: "󰝚"
            color: root.bar.foreground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.displayLarge
          }
        }

        Column {
          spacing: Style.space(4)
          width: parent.width - Style.space(74)

          Text {
            text: root.title || "Nothing playing"
            color: root.bar.foreground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.subtitle
            font.bold: true
            elide: Text.ElideRight
            width: parent.width
          }

          Text {
            text: root.artist
            color: Qt.darker(root.bar.foreground, 1.3)
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.bodySmall
            elide: Text.ElideRight
            width: parent.width
            visible: text !== ""
          }

          Text {
            text: root.album
            color: Qt.darker(root.bar.foreground, 1.6)
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
            width: parent.width
            visible: text !== ""
          }
        }
      }

      // ── Seek bar ──────────────────────────────────────────────
      Column {
        width: parent.width
        spacing: Style.space(2)
        visible: root.player && root.player.lengthSupported && root.player.length > 0

        PanelSlider {
          id: seekBar
          bar: root.bar
          width: parent.width
          height: Style.space(22)
          minimum: 0
          maximum: root.player && root.player.length > 0 ? root.player.length : 1
          value: root.player ? root.player.position : 0
          step: 5
          trackHeight: Math.max(3, Math.round(Style.spacing.controlHeight * 0.08))
          knobSize: Math.max(10, Math.round(Style.spacing.controlHeight * 0.28))
          enabled: root.player && root.player.canSeek && root.player.positionSupported

          onMoved: function(v) {
            if (root.player && root.player.canSeek) {
              root.player.position = v
            }
          }
        }

        Row {
          width: parent.width

          Text {
            id: elapsedText
            // While dragging, follow the knob rather than the player's
            // still-unmoved position.
            text: formatTime(seekBar.dragging ? seekBar.liveValue
                                              : (root.player ? root.player.position : 0))
            color: Qt.darker(root.bar.foreground, 1.5)
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.caption
          }

          Item { width: parent.width - elapsedText.implicitWidth - durationText.implicitWidth; height: 1 }

          Text {
            id: durationText
            text: formatTime(root.player && root.player.length > 0 ? root.player.length : 0)
            color: Qt.darker(root.bar.foreground, 1.5)
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
      }

      // ── Playback controls ─────────────────────────────────────
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Style.space(6)

        Button {
          iconText: "󰒮"
          foreground: root.bar.foreground
          horizontalPadding: Style.spacing.controlPaddingX
          verticalPadding: Style.spacing.controlPaddingY
          enabled: root.player && root.player.canGoPrevious
          opacity: enabled ? 1.0 : 0.4
          onClicked: if (root.mediaService) root.mediaService.runAction("previous", false, root.mediaService.playerKey(root.player))
        }

        Button {
          iconText: root.player && root.player.isPlaying ? "󰏤" : "󰐊"
          foreground: root.bar.foreground
          horizontalPadding: Style.spacing.panelGap
          verticalPadding: Style.spacing.controlPaddingY
          iconSize: Style.font.iconLarge
          enabled: root.player && (root.player.canTogglePlaying || root.player.canPlay || root.player.canPause)
          opacity: enabled ? 1.0 : 0.4
          onClicked: if (root.mediaService) root.mediaService.runAction("playPause", false, root.mediaService.playerKey(root.player))
        }

        Button {
          iconText: "󰒭"
          foreground: root.bar.foreground
          horizontalPadding: Style.spacing.controlPaddingX
          verticalPadding: Style.spacing.controlPaddingY
          enabled: root.player && root.player.canGoNext
          opacity: enabled ? 1.0 : 0.4
          onClicked: if (root.mediaService) root.mediaService.runAction("next", false, root.mediaService.playerKey(root.player))
        }
      }

      // ── Source switcher (when multiple players) ───────────────
      PanelSeparator {
        visible: root.sourcePlayers.length > 1
        foreground: root.bar.foreground
      }

      Column {
        id: sourceList
        visible: root.sourcePlayers.length > 1
        width: parent.width
        spacing: Style.space(4)

        Repeater {
          model: root.sourcePlayers

          BorderSurface {
            id: sourceRow
            required property var modelData

            readonly property var player: modelData
            readonly property bool selected: root.player && player
              && root.mediaService.playerKey(root.player) === root.mediaService.playerKey(player)
            readonly property string sourceTitle: player ? (player.trackTitle || player.identity || player.desktopEntry || "Media source") : "Media source"
            readonly property string sourceDetail: player && player.trackArtist ? player.trackArtist : (player && player.identity ? player.identity : "")

            width: sourceList.width
            height: sourceInner.implicitHeight + Style.space(10)
            radius: Style.spacing.labelGap
            color: selected ? Style.selectedFillFor(root.bar.foreground, Color.accent) : "transparent"
            borderSpec: selected ? Border.controlSpec("normal", root.bar.foreground, Color.accent) : Border.none()

            Row {
              id: sourceInner
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              anchors.leftMargin: sourceRow.borderLeft + Style.space(8)
              anchors.rightMargin: sourceRow.borderRight + Style.space(8)
              spacing: Style.space(8)

              Text {
                text: sourceRow.player && sourceRow.player.isPlaying ? "󰏤" : "󰐊"
                color: root.bar.foreground
                font.family: root.bar.fontFamily
                font.pixelSize: Style.font.body
                width: Style.space(18)
                horizontalAlignment: Text.AlignHCenter
                anchors.verticalCenter: parent.verticalCenter
              }

              Column {
                width: parent.width - Style.space(26)
                spacing: Style.space(1)
                anchors.verticalCenter: parent.verticalCenter

                Text {
                  text: sourceRow.sourceTitle
                  color: root.bar.foreground
                  font.family: root.bar.fontFamily
                  font.pixelSize: Style.font.bodySmall
                  font.bold: sourceRow.selected
                  elide: Text.ElideRight
                  width: parent.width
                }

                Text {
                  text: sourceRow.sourceDetail
                  color: Qt.darker(root.bar.foreground, 1.5)
                  font.family: root.bar.fontFamily
                  font.pixelSize: Style.font.caption
                  elide: Text.ElideRight
                  width: parent.width
                  visible: text !== ""
                }
              }
            }

            MouseArea {
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (!root.mediaService) return
                root.selectedKey = root.mediaService.playerKey(sourceRow.player)
                // Tell the service too: once this player is playing, its own
                // preference handling agrees with ours.
                root.mediaService.selectPlayer(root.selectedKey)
              }
            }
          }
        }
      }
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────
  function formatTime(seconds) {
    if (!seconds || isNaN(seconds) || seconds < 0) return "0:00"
    var mins = Math.floor(seconds / 60)
    var secs = Math.floor(seconds % 60)
    return mins + ":" + (secs < 10 ? "0" : "") + secs
  }
}

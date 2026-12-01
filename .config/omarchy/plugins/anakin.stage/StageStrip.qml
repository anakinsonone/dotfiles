import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons

// One monitor's strip: the waiting windows of a group as live previews that
// rest mostly off the left screen edge, only a sliver showing beside the
// front window, and slide out when the pointer reaches them. Rounded corners,
// a soft shadow, the app's icon and number key on the peeking edge. Only a
// narrow gap is kept free for it, so the front window gets nearly the whole
// screen.
PanelWindow {
  id: strip

  property var stage: null

  readonly property var monitor: Hyprland.monitorFor(screen)
  readonly property var activeWorkspace: monitor ? monitor.activeWorkspace : null
  readonly property int activeId: activeWorkspace ? activeWorkspace.id : -1

  // ── Sizing ───────────────────────────────────────────────────────────────
  readonly property int sideMargin: Math.round(22 * Style.fontScale)
  readonly property int gap: Math.round(22 * Style.fontScale)
  // How much of each preview shows while it rests at the edge.
  readonly property int peekWidth: strip.stage ? strip.stage.peekWidth() : Math.round(52 * Style.fontScale)
  readonly property int peekShown: peekWidth - Math.round(6 * Style.fontScale)
  // The preview under the pointer, slid out over the window; null otherwise.
  property var hoverCard: null
  readonly property int groupGap: Math.round(44 * Style.fontScale)
  readonly property int cardWidth: Math.round(Math.min(220, Math.max(150, screen.width * 0.1)))
  // Previews slide in from the edge when they arrive (stage turned on, a
  // window added to a group, a new front window), in step with the windows
  // moving over to make room. A workspace switch shows them at once: the
  // switch itself is the motion.
  property bool animateEntrance: false
  // Addresses already on screen, so the snapshot refreshes that rebuild the
  // cards on every window event don't replay the entrance.
  property var seen: ({})
  onActiveIdChanged: {
    strip.animateEntrance = false
    strip.seen = ({})
    entranceTimer.restart()
  }
  // Forget windows that left the strip, so they slide in again on return.
  onGroupsChanged: {
    var keep = {}
    for (var i = 0; i < strip.groups.length; i++)
      for (var j = 0; j < strip.groups[i].tabs.length; j++) {
        var address = strip.groups[i].tabs[j].address
        if (strip.seen[address] === true) keep[address] = true
      }
    strip.seen = keep
  }
  Timer {
    id: entranceTimer
    interval: 350
    onTriggered: strip.animateEntrance = true
  }
  Component.onCompleted: entranceTimer.restart()
  readonly property int maxThumbHeight: Math.round(cardWidth * 0.85)
  readonly property int iconSize: Math.round(34 * Style.fontScale)
  // The same corner as the windows (Hyprland decoration:rounding).
  readonly property int cornerRadius: Style.cornerRadius
  // Resting turn toward the stage, and the turn under the pointer.
  readonly property real restAngle: 18
  readonly property real hoverAngle: 4

  // ── Background members of every group on the active workspace ────────────
  // [{ key, tabs: [{ toplevel, address, appId, title, w, h }] }] in group order.
  readonly property var groups: {
    if (!strip.stage || !strip.stage.active) return []
    // A special workspace (scratchpad, quake console) is open over this one.
    if (strip.stage.specialOpenOn(strip.monitor)) return []
    var state = strip.stage.groupsOn(strip.activeId)
    // A fullscreen window wants the whole screen; the strip steps aside.
    if (state.fullscreen) return []
    var out = []
    for (var i = 0; i < state.groups.length; i++) {
      // The front window is the stage itself; only the waiting ones go here.
      var tabs = state.groups[i].members.filter(function(m) { return !m.front })
      if (tabs.length > 0) out.push({ key: state.groups[i].key, tabs: tabs })
    }
    return out
  }

  readonly property bool hasStage: groups.length > 0

  // ── Surface ──────────────────────────────────────────────────────────────
  // Always mapped, so a switch never waits on a new surface; with nothing to
  // show the input mask is empty and clicks fall through.
  visible: true
  color: "transparent"
  WlrLayershell.namespace: "anakin-stage"
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  exclusionMode: ExclusionMode.Normal
  // No reserved zone: the room comes from a left gap on each workspace that
  // holds a group (see Stage.qml), so switching workspaces resizes nothing.
  exclusiveZone: 0
  // Input only over the peeking edge, and over a preview while it is slid
  // out; everywhere else clicks go to the window underneath.
  mask: Region { item: strip.hasStage ? hitArea : null }

  Item {
    id: hitArea
    width: strip.hoverCard ? strip.width : strip.peekWidth
    height: strip.height
  }

  anchors {
    left: true
    top: true
    bottom: true
  }
  implicitWidth: strip.stage ? strip.stage.stripWidth(screen.width) : strip.cardWidth + strip.sideMargin * 2

  Flickable {
    id: scroller
    anchors.fill: parent
    contentWidth: width
    contentHeight: Math.max(height, column.implicitHeight + strip.gap * 2)
    interactive: column.implicitHeight + strip.gap * 2 > height
    boundsBehavior: Flickable.StopAtBounds

    Column {
      id: column
      // Centered while it fits, top-aligned and scrollable once it doesn't.
      y: Math.max(strip.gap, Math.round((scroller.height - implicitHeight) / 2))
      spacing: strip.groupGap

      Repeater {
        model: strip.groups

        delegate: Column {
          id: groupColumn
          required property var modelData
          spacing: strip.gap

          Repeater {
            model: groupColumn.modelData.tabs
            delegate: StageCard {}
          }
        }
      }
    }
  }

  // ── One waiting window ───────────────────────────────────────────────────
  component StageCard: Item {
    id: card

    required property var modelData
    required property int index
    // Slid out, the card leaves a strip between itself and the screen edge;
    // a pointer pushed against the edge would fall off it, slide it back in
    // under itself and catch it again, over and over. The edge pad below
    // keeps that strip part of the card.
    // The pointer crossing from the card onto the pad (or the card sliding
    // out from under it) reports a leave a moment before the enter, which
    // would send the card back in for a frame or two. Hover arrives at once
    // and leaves only once it has stayed gone for a beat.
    readonly property bool pointerOver: cardHover.hovered || edgeHover.hovered
    property bool hovered: false
    onPointerOverChanged: {
      if (card.pointerOver) { leaveTimer.stop(); card.hovered = true }
      else leaveTimer.restart()
    }
    Timer {
      id: leaveTimer
      interval: 140
      onTriggered: card.hovered = card.pointerOver
    }
    // Every card has the same 16:10 shape, so the strip reads as one even
    // column whatever size each window last drew at.
    readonly property int thumbHeight: Math.round(strip.cardWidth * 10 / 16)

    width: strip.cardWidth
    // Resting mostly off screen, only the right edge peeking out; slid fully
    // out under the pointer.
    x: card.hovered ? strip.sideMargin : strip.peekShown - strip.cardWidth
    Behavior on x {
      NumberAnimation { duration: Style.duration(260); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
    }
    onHoveredChanged: {
      if (card.hovered) strip.hoverCard = card
      else if (strip.hoverCard === card) strip.hoverCard = null
    }
    Component.onDestruction: if (strip.hoverCard === card) strip.hoverCard = null
    // Room under the preview for the icon overhang and, on hover, the title.
    height: thumbHeight + Math.round(strip.iconSize * 0.5) + titleText.implicitHeight

    // Slide in from the edge, as the windows leave the stage. Hyprland
    // starts moving the tiles a beat after the toggle, so wait that beat,
    // then follow one card after another down the strip.
    property real enter: 1
    opacity: enter
    transform: Translate { x: (card.enter - 1) * (strip.cardWidth + strip.sideMargin * 2) }

    SequentialAnimation {
      id: entrance
      PauseAnimation { duration: Style.duration(70 + card.index * 55) }
      NumberAnimation {
        target: card; property: "enter"; to: 1
        duration: Style.duration(420)
        easing.type: Easing.OutBack; easing.overshoot: 0.8
      }
    }

    Component.onCompleted: {
      var address = card.modelData.address
      var isNew = strip.seen[address] !== true
      strip.seen[address] = true
      if (strip.animateEntrance && isNew && Style.duration(1) > 0) {
        card.enter = 0
        entrance.start()
      }
    }

    HoverHandler { id: cardHover; cursorShape: Qt.PointingHandCursor }
    // From the screen edge to the card's left side, whatever its position.
    Item {
      x: -Math.max(0, card.x)
      width: Math.max(0, card.x)
      height: card.height
      HoverHandler { id: edgeHover; cursorShape: Qt.PointingHandCursor }
      TapHandler {
        onTapped: if (strip.stage) strip.stage.bringForward(card.modelData.address)
      }
    }
    TapHandler {
      onTapped: if (strip.stage) strip.stage.bringForward(card.modelData.address)
    }

    // The preview, turned in toward the stage around its left edge.
    Item {
      id: tilt
      width: parent.width
      height: card.thumbHeight
      scale: card.hovered ? 1.06 : 1
      transformOrigin: Item.Center

      transform: Rotation {
        // Turned about the peeking right edge, which keeps its full height
        // while the hidden part falls away behind the screen edge.
        origin.x: tilt.width
        origin.y: tilt.height / 2
        axis { x: 0; y: 1; z: 0 }
        angle: -(card.hovered ? strip.hoverAngle : strip.restAngle)
        Behavior on angle {
          NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
        }
      }
      Behavior on scale {
        NumberAnimation { duration: Style.duration(220); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
      }

      // Soft macOS shadow under the rounded window.
      Item {
        id: shadowed
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
          shadowEnabled: true
          shadowColor: "#000000"
          shadowOpacity: card.hovered ? 0.6 : 0.45
          shadowBlur: 1.0
          blurMax: 36
          shadowVerticalOffset: 8
          shadowHorizontalOffset: 0
          autoPaddingEnabled: true
        }

        Item {
          id: rounded
          anchors.fill: parent
          layer.enabled: true
          layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: roundMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
          }

          Rectangle {
            anchors.fill: parent
            color: Commons.Color.background
          }

          // A window waiting in a group keeps the buffer size it last drew
          // at, which need not match the size Hyprland reports for it. Size
          // the view from the captured buffer itself and scale it to cover
          // the card, centred, like a cropped photo: nothing stretched, no
          // bands. The rounded mask trims the overflow.
          ScreencopyView {
            id: view
            readonly property real srcW: sourceSize.width > 0 ? sourceSize.width : card.modelData.w
            readonly property real srcH: sourceSize.height > 0 ? sourceSize.height : card.modelData.h
            readonly property real cover: Math.max(parent.width / srcW, parent.height / srcH)
            width: Math.ceil(srcW * cover)
            height: Math.ceil(srcH * cover)
            anchors.centerIn: parent
            captureSource: card.modelData.toplevel.wayland
            live: true
            constraintSize: Qt.size(parent.width * 2, parent.height * 2)
          }
        }
      }

      // A hairline edge, as macOS draws around windows.
      Rectangle {
        anchors.fill: parent
        radius: strip.cornerRadius
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, card.hovered ? 0.28 : 0.14)
      }
    }

    Item {
      id: roundMask
      width: tilt.width
      height: tilt.height
      visible: false
      layer.enabled: true
      Rectangle {
        anchors.fill: parent
        radius: strip.cornerRadius
        color: "black"
      }
    }

    // The SUPER+ALT+<n> key for this window, on the edge that peeks out.
    NumberBadge {
      x: card.width - width - Math.round(5 * Style.fontScale)
      y: Math.round(5 * Style.fontScale)
      z: 2
      number: card.modelData.index
      highlighted: card.hovered
    }

    // App icon tucked under the peeking bottom-right corner.
    IconImage {
      id: appIcon
      x: card.width - strip.iconSize - Math.round(3 * Style.fontScale)
      y: card.thumbHeight - Math.round(strip.iconSize * 0.5)
      implicitSize: strip.iconSize
      source: strip.stage ? strip.stage.appIcon(card.modelData.appId) : ""
      asynchronous: true
      scale: card.hovered ? 1.08 : 1
      Behavior on scale { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }

      layer.enabled: true
      layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: "#000000"
        shadowOpacity: 0.5
        shadowBlur: 0.6
        blurMax: 16
        shadowVerticalOffset: 2
        autoPaddingEnabled: true
      }
    }

    // Title, shown on hover only, like macOS keeps the strip quiet.
    Text {
      id: titleText
      x: 0
      y: card.thumbHeight + Style.spacing.sm
      width: appIcon.x - Style.spacing.md
      opacity: card.hovered ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Style.duration(150); easing.type: Easing.OutCubic } }
      elide: Text.ElideRight
      maximumLineCount: 1
      textFormat: Text.PlainText
      text: card.modelData.title || (strip.stage ? strip.stage.appName(card.modelData.appId) : "")
      color: "#ffffff"
      style: Text.Raised
      styleColor: Qt.rgba(0, 0, 0, 0.6)
      font.family: "sans-serif"
      font.pixelSize: Math.round(11 * Style.fontScale)
      font.weight: Font.Medium
    }
  }
}

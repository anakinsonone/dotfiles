import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Commons
import qs.Commons as Commons

// One monitor's Notification Center sheet. The surface covers the whole
// screen while open, so a click anywhere outside the sheet closes it; the
// sheet itself slides in from the right edge and fills the full height of the
// screen, flush against the top, right, and bottom edges.
PanelWindow {
  id: sheet

  property var center: null

  property string monitorName: ""
  readonly property bool shown: !!center && center.opened && center.screenName === monitorName
  // 0 closed, 1 open; the surface stays mapped until the slide-out ends.
  property real progress: shown ? 1 : 0
  Behavior on progress {
    NumberAnimation { duration: Style.duration(sheet.shown ? 280 : 200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }

  visible: shown || progress > 0
  color: "transparent"
  WlrLayershell.namespace: "anakin-notification-center"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
  exclusionMode: ExclusionMode.Ignore
  anchors { top: true; bottom: true; left: true; right: true }

  readonly property real fs: Style.fontScale
  readonly property int sheetWidth: Math.round(380 * fs)
  readonly property int pad: Math.round(14 * fs)
  // The same corner as the windows (Hyprland decoration:rounding).
  readonly property int radius: Style.cornerRadius
  readonly property int iconSize: Math.round(30 * fs)
  readonly property color fg: Commons.Color.foreground
  readonly property color bg: Commons.Color.background
  readonly property color accent: Commons.Color.accent
  readonly property var st: center ? center.store : null

  // Groups the user opened past their stacked look.
  property var expanded: ({})
  onShownChanged: if (!shown) expanded = ({})

  // Clicks outside the sheet close it.
  MouseArea {
    anchors.fill: parent
    enabled: sheet.shown
    onClicked: sheet.center.close()
  }

  Item {
    anchors.fill: parent
    focus: sheet.shown
    Keys.onEscapePressed: sheet.center.close()
  }

  Item {
    id: panel
    width: sheet.sheetWidth
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    x: parent.width - width + (1 - sheet.progress) * width
    opacity: sheet.progress

    // Swallow clicks on the sheet's own background.
    MouseArea { anchors.fill: parent; onClicked: {} }

    // ── Liquid glass ───────────────────────────────────────────────────────
    // Hyprland blurs what is behind (layer rule in looknfeel.lua, which
    // blurs only where this surface is more than 12% opaque). On top: a thin
    // tint of the theme background, a light sheen falling from the top, a
    // specular rim bright along the top edge and faint below, and an inner
    // highlight line, the way Apple's glass catches light on its edge.
    GlassSurface {
      anchors.fill: parent
      // Square, so no screen shows through at the corners.
      radius: 0
      tint: 0.42
      // No rim on the screen edges; the left border below is the only edge.
      rim: 0
      enabled: sheet.st ? sheet.st.glass : false
    }

    // The one visible edge: the rim light, down the left side only, so the
    // sheet reads as part of the screen edging in.
    Rectangle {
      anchors.left: parent.left
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      width: 1
      gradient: Gradient {
        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.55) }
        GradientStop { position: 0.12; color: Qt.rgba(1, 1, 1, 0.22) }
        GradientStop { position: 0.6; color: Qt.rgba(1, 1, 1, 0.08) }
        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.20) }
      }
    }

    // ── Header ─────────────────────────────────────────────────────────────
    Item {
      id: header
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: sheet.pad
      height: Math.round(30 * sheet.fs)

      Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: "Notifications"
        color: sheet.fg
        font.family: Style.fontFamily
        font.pixelSize: Math.round(16 * sheet.fs)
        font.weight: Font.DemiBold
      }

      Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(6 * sheet.fs)

        Pill {
          text: sheet.st && sheet.st.doNotDisturb ? "󰂛  Silenced" : "󰂚  On"
          active: sheet.st ? sheet.st.doNotDisturb : false
          tooltip: "Do Not Disturb"
          onClicked: sheet.center.toggleDnd()
        }
        Pill {
          text: "Clear all"
          visible: sheet.st ? sheet.st.entries.length > 0 : false
          onClicked: sheet.st.clearAll()
        }
      }
    }

    // ── List ───────────────────────────────────────────────────────────────
    Flickable {
      id: list
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: header.bottom
      anchors.bottom: parent.bottom
      anchors.topMargin: sheet.pad * 0.6
      anchors.leftMargin: sheet.pad
      anchors.rightMargin: sheet.pad
      anchors.bottomMargin: sheet.pad
      clip: true
      contentWidth: width
      contentHeight: column.implicitHeight
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: column
        width: list.width
        spacing: Math.round(14 * sheet.fs)

        Repeater {
          model: sheet.st ? sheet.st.groups : []
          delegate: Group {}
        }
      }
    }

    Text {
      anchors.centerIn: list
      visible: !sheet.st || sheet.st.entries.length === 0
      text: "No notifications"
      color: Qt.rgba(sheet.fg.r, sheet.fg.g, sheet.fg.b, 0.5)
      font.family: Style.fontFamily
      font.pixelSize: Math.round(13 * sheet.fs)
    }
  }

  // ── One app's notifications ──────────────────────────────────────────────
  component Group: Column {
    id: group
    required property var modelData
    readonly property bool open: sheet.expanded[modelData.groupKey] === true
    readonly property int stackLimit: 1
    readonly property var visibleItems: open ? modelData.items : modelData.items.slice(0, stackLimit)
    readonly property int hiddenCount: modelData.items.length - visibleItems.length
    width: column.width
    spacing: Math.round(6 * sheet.fs)

    Item {
      width: parent.width
      height: Math.round(22 * sheet.fs)

      Text {
        anchors.left: parent.left
        anchors.leftMargin: Math.round(4 * sheet.fs)
        anchors.verticalCenter: parent.verticalCenter
        text: sheet.center ? sheet.center.apps.nameFor(group.modelData) : group.modelData.app
        color: Qt.rgba(sheet.fg.r, sheet.fg.g, sheet.fg.b, 0.7)
        font.family: Style.fontFamily
        font.pixelSize: Math.round(12 * sheet.fs)
        font.weight: Font.DemiBold
      }

      Row {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(6 * sheet.fs)

        Pill {
          visible: group.modelData.items.length > group.stackLimit
          text: group.open ? "Show less" : group.modelData.items.length + " · Show all"
          small: true
          onClicked: {
            var next = Object.assign({}, sheet.expanded)
            if (group.open) delete next[group.modelData.groupKey]
            else next[group.modelData.groupKey] = true
            sheet.expanded = next
          }
        }
        Pill {
          text: "✕"
          small: true
          tooltip: "Clear"
          onClicked: sheet.st.dismissGroup(group.modelData.groupKey)
        }
      }
    }

    Item {
      width: parent.width
      // Collapsed groups show the newest card with the rest stacked behind it.
      height: cards.implicitHeight + (group.hiddenCount > 0 ? Math.round(12 * sheet.fs) : 0)

      Repeater {
        model: Math.min(group.hiddenCount, 2)
        delegate: Rectangle {
          required property int index
          readonly property int depth: index + 1
          width: parent.width - depth * Math.round(14 * sheet.fs)
          x: depth * Math.round(7 * sheet.fs)
          y: cards.y + Math.min(cards.implicitHeight, Math.round(70 * sheet.fs)) - Math.round(60 * sheet.fs) + depth * Math.round(6 * sheet.fs)
          height: Math.round(60 * sheet.fs)
          z: -depth
          radius: sheet.radius
          color: Qt.rgba(sheet.fg.r, sheet.fg.g, sheet.fg.b, 0.06 - depth * 0.015)
          border.width: 1
          border.color: Qt.rgba(sheet.fg.r, sheet.fg.g, sheet.fg.b, 0.05)
        }
      }

      Column {
        id: cards
        width: parent.width
        spacing: Math.round(6 * sheet.fs)
        Repeater {
          model: group.visibleItems
          delegate: Card {}
        }
      }
    }
  }

  // ── One notification ─────────────────────────────────────────────────────
  component Card: Rectangle {
    id: card
    required property var modelData
    readonly property bool hovered: cardHover.hovered
    width: parent ? parent.width : 0
    implicitHeight: Math.max(sheet.iconSize, textCol.implicitHeight) + sheet.pad * 1.4
    height: implicitHeight
    radius: sheet.radius
    color: "transparent"

    // A smaller pane of the same glass, catching more light under the pointer.
    GlassSurface {
      anchors.fill: parent
      z: -1
      radius: card.radius
      tint: 0.18
      sheen: card.hovered ? 0.20 : 0.12
      rim: card.hovered ? 0.8 : 0.55
      enabled: sheet.st ? sheet.st.glass : false
      offColor: Qt.rgba(sheet.fg.r, sheet.fg.g, sheet.fg.b, card.hovered ? 0.11 : 0.07)
    }

    HoverHandler { id: cardHover; cursorShape: Qt.PointingHandCursor }
    TapHandler {
      onTapped: {
        if (sheet.center.apps.open(card.modelData)) sheet.center.close()
      }
    }

    readonly property string iconSource: sheet.center ? sheet.center.apps.iconFor(card.modelData) : ""

    IconImage {
      id: icon
      x: sheet.pad * 0.7
      y: sheet.pad * 0.7
      implicitSize: sheet.iconSize
      source: card.iconSource
      visible: card.iconSource !== ""
      asynchronous: true
    }
    Rectangle {
      visible: card.iconSource === ""
      x: icon.x; y: icon.y
      width: sheet.iconSize; height: sheet.iconSize
      radius: sheet.radius
      color: Qt.rgba(sheet.accent.r, sheet.accent.g, sheet.accent.b, 0.25)
      Text {
        anchors.centerIn: parent
        text: card.modelData.glyph || card.modelData.app.charAt(0).toUpperCase()
        color: sheet.fg
        font.family: Style.fontFamily
        font.pixelSize: Math.round(15 * sheet.fs)
      }
    }

    Column {
      id: textCol
      anchors.left: icon.right
      anchors.leftMargin: sheet.pad * 0.7
      anchors.right: parent.right
      anchors.rightMargin: sheet.pad * 0.7
      y: sheet.pad * 0.7
      spacing: Math.round(2 * sheet.fs)

      Item {
        width: parent.width
        height: summary.implicitHeight
        Text {
          id: summary
          anchors.left: parent.left
          anchors.right: time.left
          anchors.rightMargin: Math.round(6 * sheet.fs)
          text: card.modelData.summary || card.modelData.app
          textFormat: Text.PlainText
          elide: Text.ElideRight
          maximumLineCount: 1
          color: sheet.fg
          font.family: Style.fontFamily
          font.pixelSize: Math.round(13 * sheet.fs)
          font.weight: Font.DemiBold
        }
        Text {
          id: time
          anchors.right: parent.right
          anchors.verticalCenter: summary.verticalCenter
          visible: !card.hovered
          text: sheet.st ? sheet.st.relativeTime(card.modelData.ts) : ""
          color: Qt.rgba(sheet.fg.r, sheet.fg.g, sheet.fg.b, 0.5)
          font.family: Style.fontFamily
          font.pixelSize: Math.round(11 * sheet.fs)
        }
      }

      Text {
        width: parent.width
        visible: text !== ""
        text: card.modelData.body
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        elide: Text.ElideRight
        maximumLineCount: 2
        color: Qt.rgba(sheet.fg.r, sheet.fg.g, sheet.fg.b, 0.78)
        font.family: Style.fontFamily
        font.pixelSize: Math.round(12 * sheet.fs)
      }
    }

    // Dismiss, on hover, where the time sits.
    Rectangle {
      visible: card.hovered
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.margins: Math.round(6 * sheet.fs)
      width: Math.round(20 * sheet.fs)
      height: width
      radius: width / 2
      color: closeHover.hovered ? Qt.rgba(sheet.fg.r, sheet.fg.g, sheet.fg.b, 0.25) : Qt.rgba(sheet.fg.r, sheet.fg.g, sheet.fg.b, 0.12)
      Text {
        anchors.centerIn: parent
        text: "✕"
        color: sheet.fg
        font.pixelSize: Math.round(10 * sheet.fs)
      }
      HoverHandler { id: closeHover }
      TapHandler { onTapped: sheet.st.dismiss(card.modelData.key) }
    }
  }

  // ── Small rounded button ─────────────────────────────────────────────────
  component Pill: Rectangle {
    id: pill
    property alias text: label.text
    property bool active: false
    property bool small: false
    property string tooltip: ""
    signal clicked()
    implicitWidth: label.implicitWidth + Math.round((small ? 14 : 20) * sheet.fs)
    implicitHeight: Math.round((small ? 20 : 26) * sheet.fs)
    width: implicitWidth
    height: implicitHeight
    radius: height / 2
    color: active ? Qt.rgba(sheet.accent.r, sheet.accent.g, sheet.accent.b, pillHover.hovered ? 0.45 : 0.32)
                  : Qt.rgba(sheet.fg.r, sheet.fg.g, sheet.fg.b, pillHover.hovered ? 0.16 : 0.08)
    Text {
      id: label
      anchors.centerIn: parent
      color: sheet.fg
      font.family: Style.fontFamily
      font.pixelSize: Math.round((pill.small ? 11 : 12) * sheet.fs)
    }
    HoverHandler { id: pillHover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: pill.clicked() }
  }
}

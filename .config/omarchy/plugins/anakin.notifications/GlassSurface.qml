import QtQuick
import QtQuick.Effects
import qs.Commons as Commons

// A pane of "liquid glass", after Apple's material: see-through (Hyprland
// blurs what is behind it), a thin tint, a sheen that falls from the top, a
// specular rim brightest along the top edge, and a fine inner highlight line.
Item {
  id: glass

  property real radius: Commons.Style.cornerRadius
  // Opacity of the theme-background tint.
  property real tint: 0.4
  // Strength of the white sheen at the top.
  property real sheen: 0.10
  // Strength of the rim light.
  property real rim: 1.0
  // Liquid Glass for the shell is off (omarchy-liquid-glass): a plain pane
  // in this color instead, no sheen, no rim.
  property bool enabled: true
  property color offColor: Qt.rgba(bg.r, bg.g, bg.b, 0.96)

  readonly property color bg: Commons.Color.background

  Rectangle {
    anchors.fill: parent
    radius: glass.radius
    color: glass.enabled ? Qt.rgba(glass.bg.r, glass.bg.g, glass.bg.b, glass.tint) : glass.offColor
  }

  Rectangle {
    anchors.fill: parent
    visible: glass.enabled
    radius: glass.radius
    gradient: Gradient {
      GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, glass.sheen) }
      GradientStop { position: 0.28; color: Qt.rgba(1, 1, 1, glass.sheen * 0.3) }
      GradientStop { position: 0.75; color: Qt.rgba(1, 1, 1, 0) }
      GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, glass.sheen * 0.35) }
    }
  }

  // The rim: a gradient ring, cut out of a full gradient pane by an inset
  // rounded mask.
  Item {
    anchors.fill: parent
    visible: glass.enabled
    layer.enabled: true
    layer.effect: MultiEffect {
      maskEnabled: true
      maskInverted: true
      maskSource: rimMask
      maskThresholdMin: 0.5
      maskSpreadAtMin: 1.0
    }

    Rectangle {
      anchors.fill: parent
      radius: glass.radius
      gradient: Gradient {
        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.55 * glass.rim) }
        GradientStop { position: 0.12; color: Qt.rgba(1, 1, 1, 0.22 * glass.rim) }
        GradientStop { position: 0.6; color: Qt.rgba(1, 1, 1, 0.08 * glass.rim) }
        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.20 * glass.rim) }
      }
    }
  }

  Item {
    id: rimMask
    width: glass.width
    height: glass.height
    visible: false
    layer.enabled: true
    Rectangle {
      anchors.fill: parent
      anchors.margins: 1
      radius: Math.max(0, glass.radius - 1)
      color: "black"
    }
  }

  // Fine highlight just inside the top edge, fading out toward the corners.
  Rectangle {
    visible: glass.enabled
    x: Math.max(8, glass.radius * 1.5)
    y: 1.5
    width: Math.max(0, glass.width - x * 2)
    height: 1
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0) }
      GradientStop { position: 0.3; color: Qt.rgba(1, 1, 1, 0.35 * glass.rim) }
      GradientStop { position: 0.7; color: Qt.rgba(1, 1, 1, 0.35 * glass.rim) }
      GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0) }
    }
  }
}

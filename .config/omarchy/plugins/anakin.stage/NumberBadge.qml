import QtQuick
import QtQuick.Effects
import qs.Commons

// A keycap-style number: the key that, with SUPER+ALT, brings this window
// forward in its group.
Rectangle {
  id: badge

  property int number: 0
  property bool highlighted: false
  property real size: Math.round(18 * Style.fontScale)

  width: Math.max(size, label.implicitWidth + Math.round(size * 0.5))
  height: size
  radius: Math.round(size * 0.3)
  color: highlighted ? Qt.rgba(1, 1, 1, 0.92) : Qt.rgba(0.08, 0.08, 0.1, 0.78)
  border.width: 1
  border.color: Qt.rgba(1, 1, 1, highlighted ? 0 : 0.22)

  layer.enabled: true
  layer.effect: MultiEffect {
    shadowEnabled: true
    shadowColor: "#000000"
    shadowOpacity: 0.45
    shadowBlur: 0.5
    blurMax: 12
    shadowVerticalOffset: 1
    autoPaddingEnabled: true
  }

  Text {
    id: label
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: String(badge.number)
    color: badge.highlighted ? "#111111" : "#ffffff"
    font.family: "sans-serif"
    font.weight: Font.DemiBold
    font.pixelSize: Math.round(badge.size * 0.62)
  }
}

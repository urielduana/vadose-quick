import QtQuick
import qs.Commons

// A small tile: a glyph over a word.
QsSpot {
  id: root
  property string name: ""
  property string glyph: ""
  property string label: ""
  property bool on: false

  navKey: "small:" + name
  implicitHeight: Style.space(56)
  radius: Style.space(12)
  rest: on ? Util.alpha(home.accent, 0.20) : home.cardColor
  lit: on ? Util.alpha(home.accent, 0.30) : Util.alpha(home.fg, 0.12)

  Column {
    anchors.centerIn: parent
    width: parent.width - Style.space(6)
    spacing: Style.space(5)
    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      textFormat: Text.PlainText
      text: root.glyph
      color: root.on ? root.home.accent : root.home.fg
      font.family: Style.font.family
      font.pixelSize: Style.font.iconLarge
      scale: root.held ? 0.92 : 1
      Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    }
    QsText {
      width: parent.width
      text: root.label
      horizontalAlignment: Text.AlignHCenter
      color: root.on ? root.home.fg : root.home.dim
      font.pixelSize: Style.font.caption
      fontSizeMode: Text.HorizontalFit
      minimumPixelSize: Math.round(Style.font.caption * 0.8)
    }
  }
}

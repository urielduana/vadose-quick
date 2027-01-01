import QtQuick
import qs.Commons

// A row of a list: a glyph, a name, a line under it, and at the end what a
// click would do, shown under the pointer or cursor, or a lasting mark.
QsSpot {
  id: root
  property string glyph: ""
  property string title: ""
  property string detail: ""
  property string hint: ""
  property string mark: ""
  property bool on: false
  property bool waiting: false
  property bool bad: false

  implicitHeight: Style.space(44)
  width: parent ? parent.width : 0

  Text {
    id: icon
    width: Style.space(22)
    anchors.left: parent.left
    anchors.leftMargin: Style.space(8)
    anchors.verticalCenter: parent.verticalCenter
    horizontalAlignment: Text.AlignHCenter
    textFormat: Text.PlainText
    text: root.glyph
    color: root.on ? root.home.accent : root.home.fg
    font.family: Style.font.family
    font.pixelSize: Style.font.iconLarge
  }

  Column {
    anchors.left: icon.right
    anchors.leftMargin: Style.space(10)
    anchors.right: end.left
    anchors.rightMargin: Style.space(8)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(1)
    QsText { width: parent.width; text: root.title; font.bold: root.on }
    QsText {
      width: parent.width
      visible: text !== ""
      text: root.detail
      color: root.bad ? root.home.urgent : root.home.dim
      font.pixelSize: Style.font.bodySmall
    }
  }

  QsText {
    id: end
    readonly property bool telling: root.hot && root.hint !== "" && !root.waiting
    anchors.right: parent.right
    anchors.rightMargin: Style.space(10)
    anchors.verticalCenter: parent.verticalCenter
    width: Math.min(implicitWidth, root.width * 0.4)
    text: telling ? root.hint : root.mark
    color: telling ? root.home.fg : root.on ? root.home.accent : root.home.dim
    font.pixelSize: telling ? Style.font.bodySmall : Style.font.icon
  }
}

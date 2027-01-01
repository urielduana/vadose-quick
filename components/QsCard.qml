import QtQuick
import qs.Commons

// Rows on one card, with an optional heading over it.
Column {
  id: root
  required property var home
  property string heading: ""
  property real inset: Style.space(6)
  default property alias content: column.data

  width: parent ? parent.width : 0
  spacing: Style.space(6)

  QsText {
    visible: root.heading !== ""
    leftPadding: Style.space(6)
    width: parent.width
    text: root.heading
    color: root.home.dim
    font.pixelSize: Style.font.bodySmall
  }
  Rectangle {
    width: parent.width
    implicitHeight: column.implicitHeight + root.inset * 2
    radius: Style.space(14)
    color: root.home.cardColor
    Column {
      id: column
      x: root.inset
      y: root.inset
      width: parent.width - root.inset * 2
    }
  }
}

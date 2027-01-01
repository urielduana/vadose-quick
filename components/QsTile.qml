import QtQuick
import qs.Commons
import qs.Commons as Commons

// A large tile: a glyph in a circle, what it is and how it stands. The tile
// itself switches; the chevron at its end opens the page behind it.
Item {
  id: root

  required property var home
  property string name: ""
  property string glyph: ""
  property string title: ""
  property string detail: ""
  property bool on: false
  property bool waiting: false
  property bool usable: true
  property bool more: true

  signal clicked()
  signal opened()

  implicitHeight: Style.space(58)
  opacity: usable ? 1 : 0.5

  Rectangle {
    anchors.fill: parent
    radius: Style.space(14)
    color: root.on ? Util.alpha(root.home.accent, 0.20) : root.home.cardColor
    Behavior on color { ColorAnimation { duration: Style.duration(140) } }
  }

  QsSpot {
    id: body
    home: root.home
    navKey: "tile:" + root.name
    anchors.fill: parent
    radius: Style.space(14)
    lit: Util.alpha(root.home.fg, 0.06)
    enabled: root.usable
    onClicked: root.clicked()

    Rectangle {
      id: circle
      anchors.left: parent.left
      anchors.leftMargin: Style.space(10)
      anchors.verticalCenter: parent.verticalCenter
      width: Style.space(34)
      height: width
      radius: width / 2
      color: root.on ? root.home.accent : Util.alpha(root.home.fg, 0.10)
      opacity: root.waiting ? 0.6 : 1
      scale: body.held ? 0.94 : 1
      Behavior on color { ColorAnimation { duration: Style.duration(140) } }
      Behavior on opacity { NumberAnimation { duration: Style.duration(140) } }
      Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: root.glyph
        color: root.on ? root.home.onAccent : root.home.fg
        font.family: Style.font.family
        font.pixelSize: Style.font.iconLarge
      }
    }

    Column {
      anchors.left: circle.right
      anchors.leftMargin: Style.space(9)
      anchors.right: parent.right
      anchors.rightMargin: root.more ? chevron.width + Style.space(4) : Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(2)
      QsText { width: parent.width; text: root.title; font.bold: true }
      QsText { width: parent.width; text: root.detail; color: root.home.dim; font.pixelSize: Style.font.bodySmall }
    }
  }

  QsSpot {
    id: chevron
    home: root.home
    navKey: root.more ? "more:" + root.name : ""
    visible: root.more
    anchors.right: parent.right
    anchors.rightMargin: Style.space(3)
    anchors.verticalCenter: parent.verticalCenter
    width: Style.space(26)
    height: parent.height - Style.space(6)
    radius: Style.space(11)
    onClicked: root.opened()
    Text {
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: Commons.I18n.rightToLeft ? "\u{F0141}" : "\u{F0142}"
      color: chevron.hot ? root.home.fg : root.home.dim
      font.family: Style.font.family
      font.pixelSize: Style.font.icon
    }
  }
}

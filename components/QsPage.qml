import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// A page behind a tile: a way back, a title and a switch, a card of rows, and
// a way on to Omarchy's own panel, which knows the rest.
Item {
  id: root
  required property var home
  property string title: ""
  property string stock: ""
  property bool switchable: false
  property bool on: false
  property bool waiting: false
  property bool switchEnabled: true
  property alias extra: extras.data
  default property alias content: column.data
  readonly property alias scroller: scroller
  signal switched()

  width: parent ? parent.width : 0
  implicitHeight: header.height + Style.space(10) + scroller.contentHeight

  Item {
    id: header
    width: parent.width
    height: Style.space(32)
    QsIconButton {
      id: back
      home: root.home
      navKey: "back"
      anchors.verticalCenter: parent.verticalCenter
      anchors.left: parent.left
      size: Style.space(30)
      glyphSize: Style.font.iconLarge
      glyph: Commons.I18n.rightToLeft ? "\u{F0142}" : "\u{F0141}"
      onClicked: root.home.goBack()
    }
    QsText {
      anchors.left: back.right
      anchors.leftMargin: Style.space(8)
      anchors.right: extras.left
      anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      text: root.title
      font.pixelSize: Style.font.title
      font.bold: true
    }
    Row {
      id: extras
      anchors.right: toggle.visible ? toggle.left : parent.right
      anchors.rightMargin: toggle.visible ? Style.space(8) : 0
      anchors.verticalCenter: parent.verticalCenter
    }
    QsSwitch {
      id: toggle
      home: root.home
      navKey: "switch"
      visible: root.switchable
      enabled: root.switchEnabled
      anchors.right: parent.right
      anchors.rightMargin: Style.space(2)
      anchors.verticalCenter: parent.verticalCenter
      on: root.on
      waiting: root.waiting
      onClicked: root.switched()
    }
  }

  // The way back stays put; only what is under it scrolls.
  Flickable {
    id: scroller
    anchors.top: header.bottom
    anchors.topMargin: Style.space(10)
    anchors.bottom: parent.bottom
    width: parent.width
    contentWidth: width
    contentHeight: column.implicitHeight + (root.stock !== "" ? Style.space(8) + foot.height : 0)
    boundsBehavior: Flickable.StopAtBounds
    interactive: contentHeight > height + 1
    clip: interactive
    onContentHeightChanged: contentY = Math.max(0, Math.min(contentY, contentHeight - height))
    onHeightChanged: contentY = Math.max(0, Math.min(contentY, contentHeight - height))
    WheelScroll { flickable: scroller; enabled: scroller.interactive }

    Column {
      id: column
      width: scroller.width
      spacing: Style.space(10)
    }

    QsSpot {
      id: foot
      home: root.home
      navKey: "stock"
      visible: root.stock !== ""
      anchors.left: parent.left
      y: column.implicitHeight + Style.space(8)
      width: words.implicitWidth + Style.space(20)
      height: Style.space(30)
      radius: height / 2
      onClicked: root.home.openStock(root.stock)
      QsText {
        id: words
        anchors.centerIn: parent
        text: root.home.strings.t("page.more")
        color: foot.hot ? root.home.fg : root.home.dim
        font.pixelSize: Style.font.bodySmall
      }
    }
  }
}

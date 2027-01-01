import QtQuick
import qs.Commons
import qs.Commons as Commons

// A row with a glyph (a button when it can mute), a slider, its value and
// room for one more button at the end.
Item {
  id: root
  required property var home
  property string name: ""
  property string glyph: ""
  property string caption: ""
  property url picture: ""
  property bool mutes: true
  property bool muted: false
  property real value: 0
  // Lines the glyph up with those of the rows under it.
  property real inset: 0
  property real tail: 0
  property real tailGap: tail > 0 ? Style.space(4) : 0
  signal moved(real value)
  signal muteClicked()

  implicitHeight: caption !== "" ? Style.space(45) : Style.space(30)

  QsIconButton {
    id: button
    home: root.home
    navKey: root.mutes ? "mute:" + root.name : ""
    clickable: root.mutes
    anchors.left: parent.left
    anchors.leftMargin: root.inset
    anchors.verticalCenter: root.caption !== "" ? parent.verticalCenter : slider.verticalCenter
    glyph: root.glyph
    tint: root.muted ? root.home.dim : root.home.fg
    glyphSize: Style.font.iconLarge
    onClicked: root.muteClicked()
    Image {
      anchors.centerIn: parent
      visible: status === Image.Ready
      onVisibleChanged: button.glyphSize = visible ? 1 : Style.font.iconLarge
      source: root.picture
      sourceSize: Qt.size(Style.space(20) * 2, Style.space(20) * 2)
      width: Style.space(20)
      height: width
      asynchronous: true
      opacity: root.muted ? 0.45 : 1
    }
  }

  QsText {
    visible: root.caption !== ""
    anchors.left: slider.left
    anchors.leftMargin: Style.space(6)
    anchors.right: number.right
    text: root.caption
    color: root.home.dim
    font.pixelSize: Style.font.bodySmall
  }

  QsSlider {
    id: slider
    home: root.home
    navKey: "level:" + root.name
    anchors.left: button.right
    anchors.leftMargin: Style.space(4)
    anchors.right: number.left
    anchors.bottom: root.caption !== "" ? parent.bottom : undefined
    anchors.verticalCenter: root.caption !== "" ? undefined : parent.verticalCenter
    value: root.value
    dimmed: root.muted
    onMoved: function(value) { root.moved(value) }
    onClicked: if (root.mutes) root.muteClicked()
  }

  QsText {
    id: number
    anchors.right: parent.right
    anchors.rightMargin: root.tail + root.tailGap + Style.space(4)
    anchors.verticalCenter: slider.verticalCenter
    width: Math.ceil(widest.width) + Style.space(4)
    horizontalAlignment: Text.AlignRight
    text: Commons.I18n.formatNumber(Math.round(slider.shownValue * 100))
    color: root.home.dim
    font.pixelSize: Style.font.bodySmall
    TextMetrics { id: widest; font: number.font; text: "100" }
  }
}

import QtQuick
import qs.Commons

// A place that takes a click, the pointer's highlight and the keyboard's
// cursor. The panel finds these by walking the page, so a spot only needs a
// name of its own; `slides` are the ones Left and Right change.
Rectangle {
  id: root

  required property var home
  property string navKey: ""
  property bool slides: false
  property bool clickable: true
  property color rest: "transparent"
  property color lit: Util.alpha(home.fg, 0.10)
  readonly property bool cursor: home.keyboardMode && home.current === root
  readonly property bool hot: enabled && ((pointer.hovered && !home.keyboardMode) || cursor)
  readonly property alias held: mouse.pressed

  signal clicked()
  signal adjusted(int step)
  function activate() { clicked() }

  radius: Style.space(10)
  color: hot && clickable ? lit : rest
  border.width: cursor ? Math.max(1, Style.space(1.5)) : 0
  border.color: Util.alpha(home.fg, 0.55)
  Behavior on color { ColorAnimation { duration: Style.duration(100) } }

  HoverHandler { id: pointer }
  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: root.clickable
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}

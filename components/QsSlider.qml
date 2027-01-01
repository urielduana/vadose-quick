import QtQuick
import qs.Commons

// A level from 0 to 1. The knob follows the pointer at once; `moved` tells
// every step of it. Enter on the keyboard does what the glyph beside it does.
QsSpot {
  id: root
  property real value: 0
  property bool dimmed: false
  property real step: 0.05
  signal moved(real value)

  slides: true
  clickable: false
  implicitHeight: Style.space(26)
  radius: height / 2
  onAdjusted: function(dx) { moved(Math.max(0, Math.min(1, value + dx * step))) }

  property bool dragging: false
  property real dragValue: 0
  property real turned: 0
  readonly property real shownValue: Math.max(0, Math.min(1, dragging ? dragValue : value))
  readonly property real knob: Style.space(16)

  Item {
    id: track
    anchors.fill: parent
    anchors.leftMargin: Style.space(6)
    anchors.rightMargin: Style.space(6)
    readonly property real place: (width - root.knob) * root.shownValue

    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      height: Style.space(6)
      radius: height / 2
      color: Util.alpha(root.home.fg, 0.16)
      Rectangle {
        anchors.left: parent.left
        height: parent.height
        radius: height / 2
        width: track.place + root.knob / 2
        color: root.dimmed ? Util.alpha(root.home.fg, 0.35) : root.home.accent
        Behavior on color { ColorAnimation { duration: Style.duration(120) } }
      }
    }
    Rectangle {
      x: root.LayoutMirroring.enabled ? track.width - width - track.place : track.place
      anchors.verticalCenter: parent.verticalCenter
      width: root.knob
      height: width
      radius: width / 2
      color: root.home.fg
      opacity: root.dimmed ? 0.7 : 1
      scale: root.dragging || root.hot ? 1 : 0.85
      Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    }
  }

  MouseArea {
    anchors.fill: parent
    preventStealing: true
    cursorShape: Qt.PointingHandCursor
    function follow(x) {
      var fraction = Math.max(0, Math.min(1, (x - Style.space(6) - root.knob / 2) / Math.max(1, track.width - root.knob)))
      root.dragValue = root.LayoutMirroring.enabled ? 1 - fraction : fraction
      root.moved(root.dragValue)
    }
    onPressed: function(mouse) { follow(mouse.x); root.dragging = true }
    onPositionChanged: function(mouse) { if (root.dragging) follow(mouse.x) }
    onReleased: root.dragging = false
    onCanceled: root.dragging = false
    onWheel: function(wheel) {
      var turn = Util.wheelSteps(root.turned, wheel.angleDelta.y)
      root.turned = turn.remainder
      if (turn.steps !== 0) root.moved(Math.max(0, Math.min(1, root.value + turn.steps * root.step)))
    }
  }
}

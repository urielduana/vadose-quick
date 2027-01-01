import QtQuick
import qs.Commons

// A round button with one glyph.
QsSpot {
  id: root
  property string glyph: ""
  property real size: Style.space(28)
  property real glyphSize: Style.font.icon
  property color tint: home.fg
  property bool turning: false
  property real glyphRotation: 0

  implicitWidth: size
  implicitHeight: size
  radius: size / 2
  opacity: enabled ? 1 : 0.4

  Text {
    id: mark
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: root.glyph
    color: root.tint
    font.family: Style.font.family
    font.pixelSize: root.glyphSize
    scale: root.held ? 0.9 : 1
    rotation: root.glyphRotation
    Behavior on scale { NumberAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic } }
    Behavior on rotation { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
    RotationAnimator on rotation {
      from: 0; to: 360; duration: 1100; loops: Animation.Infinite
      running: root.turning && root.visible && root.home.shown && !Style.reduceMotion
      onRunningChanged: if (!running) mark.rotation = Qt.binding(function() { return root.glyphRotation })
    }
  }
}

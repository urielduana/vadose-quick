import QtQuick
import qs.Commons

// On or off. Shows what is, and dims while a change is on its way.
QsSpot {
  id: root
  property bool on: false
  property bool waiting: false

  implicitWidth: Style.space(38)
  implicitHeight: Style.space(22)
  radius: height / 2
  rest: on ? home.accent : Util.alpha(home.fg, 0.16)
  lit: on ? Qt.lighter(home.accent, 1.1) : Util.alpha(home.fg, 0.24)
  opacity: !enabled ? 0.4 : waiting ? 0.6 : 1
  Behavior on opacity { NumberAnimation { duration: Style.duration(120) } }

  Rectangle {
    readonly property real inset: Style.space(3)
    readonly property bool far: root.on !== root.LayoutMirroring.enabled
    x: far ? parent.width - width - inset : inset
    anchors.verticalCenter: parent.verticalCenter
    width: parent.height - inset * 2
    height: width
    radius: width / 2
    color: root.on ? root.home.onAccent : root.home.fg
    Behavior on x { NumberAnimation { duration: Style.duration(160); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
  }
}

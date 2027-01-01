import QtQuick
import qs.Commons

// What a page says when there is nothing to list.
QsText {
  required property var home
  width: parent ? parent.width : 0
  topPadding: Style.space(14)
  bottomPadding: Style.space(14)
  leftPadding: Style.space(12)
  rightPadding: Style.space(12)
  horizontalAlignment: Text.AlignHCenter
  wrapMode: Text.Wrap
  maximumLineCount: 3
  color: home.dim
  font.pixelSize: Style.font.bodySmall
}

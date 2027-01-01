import QtQuick
import qs.Commons
import qs.Commons as Commons

// Text in the panel. Always plain: names come from other machines.
Text {
  textFormat: Text.PlainText
  color: Commons.Color.popups.text
  font.family: Style.font.family
  font.pixelSize: Style.font.body
  elide: Text.ElideRight
  maximumLineCount: 1
  horizontalAlignment: Text.AlignLeft
}

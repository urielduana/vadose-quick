import QtQuick
import qs.Commons
import qs.Commons as Commons

QsPage {
  id: root
  readonly property var bt: home.store.bt
  readonly property var known: bt.rows.filter(function(row) { return row.known })
  readonly property var found: bt.rows.filter(function(row) { return !row.known })
  title: home.strings.t("bluetooth.title")
  stock: "omarchy.bluetooth"
  switchable: bt.available
  on: bt.asked === null ? bt.on : bt.asked
  waiting: bt.switching
  onSwitched: bt.setOn(!bt.on)

  extra: QsIconButton {
    home: root.home
    navKey: "seek"
    visible: root.bt.on
    glyph: "\u{F0450}"
    tint: root.home.dim
    turning: root.bt.searching
    clickable: !root.bt.searching
    onClicked: root.bt.seek()
  }

  component Device: QsRow {
    id: row
    required property var modelData
    readonly property string busy: root.bt.busy[modelData.address] || ""
    home: root.home
    navKey: modelData.key
    glyph: root.home.deviceGlyph(modelData.icon)
    title: modelData.name
    on: modelData.connected
    waiting: busy !== ""
    bad: root.bt.failed === modelData.address
    mark: modelData.connected ? "\u{F012C}" : ""
    detail: busy === "disconnect" ? root.home.strings.t("state.disconnecting") : busy === "pair" ? root.home.strings.t("bluetooth.pairing")
      : busy !== "" ? root.home.strings.t("state.connecting") : bad ? root.home.strings.t("bluetooth.failed")
      : modelData.connected && modelData.battery >= 0 ? root.home.strings.t("bluetooth.battery").arg(Commons.I18n.formatNumber(modelData.battery))
      : modelData.connected ? root.home.strings.t("state.connected") : modelData.known ? root.home.strings.t("bluetooth.paired") : ""
    hint: root.home.strings.t(modelData.connected ? "action.disconnect" : modelData.known ? "action.connect" : "action.pair")
    onClicked: root.bt.toggleDevice(modelData)
  }

  QsCard {
    home: root.home
    visible: root.known.length > 0 || root.found.length === 0
    QsNote {
      home: root.home
      visible: root.known.length === 0
      text: root.home.strings.t(!root.bt.available ? "bluetooth.none" : !root.bt.on ? "bluetooth.offNote" : root.bt.searching || root.bt.seeking ? "bluetooth.searching" : "bluetooth.empty")
    }
    Repeater { model: root.known; delegate: Device {} }
  }
  QsCard {
    home: root.home
    visible: root.found.length > 0
    heading: root.home.strings.t("bluetooth.nearby")
    Repeater { model: root.found; delegate: Device {} }
  }
}

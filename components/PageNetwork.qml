import QtQuick
import qs.Commons
import "../services/Model.js" as Model

QsPage {
  id: root
  readonly property var net: home.store.net
  title: home.strings.t(net.hasWifi ? "wifi.title" : "network.title")
  stock: "omarchy.network"
  switchable: net.hasWifi
  switchEnabled: !net.radioBlocked
  on: net.radioAsked === null ? net.radioOn : net.radioAsked
  waiting: net.switching
  onSwitched: net.setRadio(!net.radioOn)

  QsCard {
    home: root.home
    visible: root.net.ethernet
    QsRow {
      home: root.home
      clickable: false
      glyph: "\u{F0200}"
      title: root.home.strings.t("ethernet.title")
      detail: root.home.strings.t(root.net.restricted ? "network.restricted" : "state.connected")
      on: true
    }
  }

  QsCard {
    home: root.home
    visible: root.net.hasWifi || !root.net.ethernet
    QsNote {
      home: root.home
      visible: root.net.rows.length === 0
      text: root.home.strings.t(!root.net.hasWifi ? "network.none" : root.net.radioBlocked ? "wifi.blocked" : !root.net.radioOn ? "wifi.offNote" : "wifi.searching")
    }
    Repeater {
      model: root.net.rows
      delegate: QsRow {
        id: row
        required property var modelData
        readonly property bool busy: root.net.busySsid === modelData.ssid
        readonly property bool failed: root.net.failedSsid === modelData.ssid
        // A network that needs a password this panel never asks for.
        readonly property bool asks: !modelData.connected && !modelData.open && (!modelData.known || failed)
        home: root.home
        navKey: modelData.key
        glyph: root.home.wifiGlyph(modelData.bars)
        title: Model.clean(modelData.ssid, 64)
        on: modelData.connected
        waiting: busy
        bad: failed
        mark: modelData.connected ? "\u{F012C}" : modelData.open ? "" : "\u{F0341}"
        detail: root.home.strings.t(busy ? (root.net.busyAction === "connect" ? "state.connecting" : "state.disconnecting")
          : failed ? "wifi.failed" : modelData.connected ? (root.net.restricted ? "network.restricted" : "state.connected")
          : modelData.known ? "wifi.saved" : modelData.open ? "wifi.open" : "wifi.secured")
        hint: root.home.strings.t(modelData.connected ? "action.disconnect" : asks ? "action.password" : "action.connect")
        onClicked: {
          if (modelData.connected) root.net.disconnect(modelData.ssid)
          else if (asks) root.home.openStock("omarchy.network")
          else root.net.connectTo(modelData.ssid)
        }
      }
    }
  }
}

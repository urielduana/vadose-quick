import QtQuick
import Quickshell.Networking
import "Model.js" as Model

// Wi-Fi and Ethernet. Reads NetworkManager through Quickshell and changes
// things through Omarchy's own command, as its network panel does.
Item {
  id: root

  required property var runner
  property var source: Networking
  // Someone looks at the list of networks.
  property bool wanted: false
  // A panel of another plugin is open; it may be using the scan too.
  property bool othersOpen: false

  readonly property var devices: source && source.devices ? Model.list(source.devices.values) : []
  readonly property var wifi: pick(DeviceType.Wifi)
  readonly property var wired: pick(DeviceType.Wired)
  readonly property bool hasWifi: wifi !== null
  readonly property bool radioOn: !!source && source.wifiEnabled === true
  readonly property bool radioBlocked: !!source && source.wifiHardwareEnabled === false
  readonly property bool ethernet: wired !== null && wired.connected === true
  readonly property bool restricted: !!source && source.connectivityCheckEnabled === true
    && (source.connectivity === NetworkConnectivity.Portal || source.connectivity === NetworkConnectivity.Limited)

  // The network in use, or null.
  readonly property var current: {
    var networks = wifi && wifi.networks ? Model.list(wifi.networks.values) : []
    for (var i = 0; i < networks.length; i++) if (networks[i].connected) return networks[i]
    return null
  }
  readonly property string ssid: current ? Model.clean(current.name, 64) : ""
  readonly property int bars: current ? Model.bars(current.signalStrength) : 0
  // "ethernet", "wifi", "idle" (on, not connected), "off" or "none".
  readonly property string kind: ethernet ? "ethernet" : !hasWifi ? "none" : !radioOn ? "off" : current ? "wifi" : "idle"

  function pick(type) {
    var fallback = null
    for (var i = 0; i < devices.length; i++) {
      if (devices[i].type !== type) continue
      if (devices[i].connected) return devices[i]
      if (!fallback) fallback = devices[i]
    }
    return fallback
  }

  // ---- The list, as plain rows: one holding a network itself would outlive it.

  property var rows: []
  readonly property var liveRows: wanted && wifi && radioOn && wifi.networks
    ? Model.networkRows(wifi.networks.values, [WifiSecurityType.Open, WifiSecurityType.Owe], [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap, WifiSecurityType.Wpa3SuiteB192])
    : []
  onLiveRowsChanged: settle.restart()
  Timer {
    id: settle
    interval: 60
    onTriggered: if (JSON.stringify(root.rows) !== JSON.stringify(root.liveRows)) root.rows = root.liveRows
  }

  // ---- Scanning: only while the list is looked at, and always given back.

  property var scanned: null
  readonly property var scanTarget: wanted && radioOn ? wifi : null
  onScanTargetChanged: {
    if (scanTarget) {
      release.stop()
      if (scanned && scanned !== scanTarget) scanned.scannerEnabled = false
      scanned = scanTarget
      if (!scanned.scannerEnabled) scanned.scannerEnabled = true
    } else if (scanned) {
      release.waited = 0
      release.restart()
    }
  }
  // The write blocks for a moment, so it waits for the panel to be gone; and
  // for another panel to close, which may have taken over the same scan.
  Timer {
    id: release
    property int waited: 0
    interval: 400
    onTriggered: {
      waited++
      if (root.othersOpen && waited < 75) { restart(); return }
      root.stopScan()
    }
  }
  function stopScan() {
    release.stop()
    if (scanned && scanned.scannerEnabled) scanned.scannerEnabled = false
    scanned = null
  }
  Component.onDestruction: stopScan()

  // ---- Changes

  // The state asked for, until the radio says so itself or has had its time.
  property var radioAsked: null
  readonly property bool switching: radioAsked !== null
  onRadioOnChanged: if (radioAsked === radioOn) radioAsked = null
  Timer { id: radioLimit; interval: 6000; onTriggered: root.radioAsked = null }

  function setRadio(on) {
    if (!hasWifi || radioBlocked || switching || on === radioOn) return
    radioAsked = on
    radioLimit.restart()
    runner.run(["omarchy-network-wifi", on ? "on" : "off"], function(code) {
      if (code !== 0) root.radioAsked = null
    })
  }

  property string busySsid: ""
  property string busyAction: ""
  property string failedSsid: ""

  function connectTo(ssid) {
    if (busySsid !== "" || !wifi) return
    act("connect", ssid, ["omarchy-network-wifi", "connect", "--interface", String(wifi.name), "--", ssid])
  }
  function disconnect(ssid) {
    if (busySsid !== "" || !wifi || !current || current.name !== ssid) return
    act("disconnect", ssid, ["omarchy-network-wifi", "disconnect", "--", String(wifi.name)])
  }
  function act(action, ssid, command) {
    failedSsid = ""
    busySsid = ssid
    busyAction = action
    runner.run(command, function(code) {
      root.busySsid = ""
      root.busyAction = ""
      if (code !== 0) root.failedSsid = ssid
    })
  }
  onWantedChanged: if (!wanted) failedSsid = ""
}

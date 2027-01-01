import QtQuick
import Quickshell.Bluetooth
import "Model.js" as Model

// Bluetooth, read from BlueZ and changed through omarchy-bluetooth, whose
// power switch lasts across restarts.
Item {
  id: root

  required property var runner
  property var source: Bluetooth
  property bool wanted: false
  property bool othersOpen: false

  readonly property var adapter: source ? source.defaultAdapter : null
  readonly property bool available: !!adapter
  readonly property bool on: available && adapter.enabled === true
  readonly property var all: source && source.devices ? Model.list(source.devices.values) : []
  readonly property var connected: all.filter(function(device) { return device.connected })
  readonly property string connectedName: connected.length > 0 ? Model.clean(connected[0].name || connected[0].deviceName, 64) : ""
  readonly property int connectedBattery: connected.length > 0 && connected[0].batteryAvailable ? Math.round(connected[0].battery * 100) : -1

  signal deviceConnected(string address)

  // ---- The list

  property var rows: []
  readonly property var liveRows: wanted && on ? Model.deviceRows(all) : []
  onLiveRowsChanged: settle.restart()
  Timer {
    id: settle
    interval: 60
    onTriggered: if (JSON.stringify(root.rows) !== JSON.stringify(root.liveRows)) root.rows = root.liveRows
  }

  // ---- Discovery: half a minute at a time, while the list is looked at. It
  //      makes sound over Bluetooth stutter, so it never runs on.

  readonly property bool searching: available && adapter.discovering === true
  readonly property bool seeking: wanted && on && seekLimit.running
  // This shell asked BlueZ to look around and has not seen it stop since.
  property bool owes: false

  function seek() { if (wanted && on) seekLimit.restart() }
  readonly property bool ready: wanted && on
  onReadyChanged: if (ready) seekLimit.restart(); else seekLimit.stop()
  onSearchingChanged: if (!searching && !seeking) owes = false

  Timer { id: seekLimit; interval: 30000 }
  // BlueZ refuses while the adapter is still starting, hence the retries.
  Timer {
    interval: 1000
    repeat: true
    triggeredOnStart: true
    running: root.seeking && !root.searching
    onTriggered: { root.owes = true; root.adapter.discovering = true }
  }
  // Quickshell drops a stop asked for before the start was confirmed, so this
  // follows what BlueZ reports rather than the moment the panel closed.
  Timer {
    property int tries: 0
    interval: 500
    repeat: true
    running: root.owes && !root.seeking && root.searching
    onRunningChanged: if (running) tries = 0
    onTriggered: {
      tries++
      if (root.othersOpen && tries < 60) return
      root.adapter.discovering = false
      if (tries >= 64) root.owes = false
    }
  }
  // A start that was never confirmed leaves nothing to stop.
  Timer { interval: 10000; running: root.owes && !root.seeking && !root.searching; onTriggered: root.owes = false }
  Component.onDestruction: if (owes && adapter && adapter.discovering) adapter.discovering = false

  // ---- Changes

  property var asked: null
  readonly property bool switching: asked !== null
  onOnChanged: if (asked === on) asked = null
  Timer { id: askLimit; interval: 8000; onTriggered: root.asked = null }

  function setOn(value) {
    if (!available || switching || value === on) return
    asked = value
    askLimit.restart()
    runner.run(["omarchy-bluetooth", value ? "on" : "off"], function(code) { if (code !== 0) root.asked = null })
  }

  // Address to "connect", "pair" or "disconnect", while that is on its way.
  property var busy: ({})
  property string failed: ""

  function mark(address, action) {
    var next = Object.assign({}, busy)
    if (action) next[address] = action
    else delete next[address]
    busy = next
  }
  function toggleDevice(row) {
    if (!row || busy[row.address] || !Model.addressLike(row.address)) return
    var action = row.connected ? "disconnect" : row.known ? "connect" : "pair"
    failed = ""
    mark(row.address, action)
    runner.run(["omarchy-bluetooth", action, "--", row.address], function(code) {
      root.mark(row.address, "")
      if (code !== 0) root.failed = row.address
      else if (action !== "disconnect") root.deviceConnected(row.address)
    })
  }
  onWantedChanged: if (!wanted) failed = ""
}

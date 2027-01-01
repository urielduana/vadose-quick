pragma Singleton
import QtQuick
import Quickshell
import "services"

// Everything the quick settings know, once for the widgets of every monitor.
// Panels say what they need through want(); nothing runs that nobody needs.
Singleton {
  id: root

  // Panel to the page it shows; closed panels are not in it.
  property var needs: ({})
  readonly property var pages: Object.keys(needs).map(function(key) { return needs[key] })
  readonly property bool watched: pages.length > 0
  // The bar has a panel of another plugin open.
  property bool othersOpen: false

  function want(who, page) {
    if ((needs[who] || "") === (page || "")) return
    var next = Object.assign({}, needs)
    if (page) next[who] = page
    else delete next[who]
    needs = next
  }

  readonly property alias net: netService
  readonly property alias bt: btService
  readonly property alias sound: soundService
  readonly property alias power: powerService
  readonly property alias light: lightService
  readonly property alias toggles: togglesService
  readonly property alias drives: drivesService

  Runner { id: runner }
  function start(argv) { Quickshell.execDetached(argv) }

  Net { id: netService; runner: runner; wanted: root.pages.indexOf("network") >= 0; othersOpen: root.othersOpen }
  Bt { id: btService; runner: runner; wanted: root.pages.indexOf("bluetooth") >= 0; othersOpen: root.othersOpen; onDeviceConnected: function(address) { soundService.expect(address) } }
  Sound { id: soundService; runner: runner; watched: root.watched; wanted: root.pages.indexOf("sound") >= 0 }
  Power { id: powerService; runner: runner; watched: root.watched }
  Light { id: lightService; runner: runner; watched: root.watched }
  Toggles { id: togglesService; runner: runner; watched: root.watched }
  Drives { id: drivesService; runner: runner; watched: root.watched }

  // The level shown on screen after the wheel turned over the bar: one at a
  // time, and always the last.
  property bool osdBusy: false
  property bool osdAgain: false
  function showVolume() {
    if (osdBusy) { osdAgain = true; return }
    osdBusy = true
    var level = Math.round(soundService.volume * 100)
    runner.run(["omarchy-osd", "-i", soundService.muted || level === 0 ? "volume-muted" : "volume-high", "-p", String(level)], function() {
      root.osdBusy = false
      if (root.osdAgain) { root.osdAgain = false; root.showVolume() }
    })
  }
}

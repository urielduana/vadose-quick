import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower

// The power profile, the battery if there is one, and how long it has been on.
Item {
  id: root

  required property var runner
  property var source: PowerProfiles
  property var battery: UPower.displayDevice
  property bool watched: false

  readonly property bool hasBattery: !!battery && battery.isPresent === true && battery.isLaptopBattery === true
  readonly property int percent: hasBattery ? Math.round(battery.percentage * 100) : -1
  readonly property bool charging: hasBattery && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged || battery.state === UPowerDeviceState.PendingCharge)

  // From the thriftiest up, as the daemon has them; empty without one.
  property var profiles: []
  readonly property var names: ["power-saver", "balanced", "performance"]
  readonly property string actual: {
    if (!source) return ""
    return source.profile === PowerProfile.PowerSaver ? names[0] : source.profile === PowerProfile.Performance ? names[2] : names[1]
  }
  property string asked: ""
  readonly property string profile: asked || actual
  onActualChanged: asked = ""
  Timer { id: limit; interval: 4000; onTriggered: root.asked = "" }

  function read() {
    runner.run(["omarchy-powerprofiles-list"], function(code, out) {
      var found = out.split("\n").map(function(line) { return line.trim() })
      root.profiles = root.names.filter(function(name) { return found.indexOf(name) >= 0 })
    })
  }
  // Omarchy's command also remembers the choice, for mains and battery apart.
  function set(name) {
    if (profiles.indexOf(name) < 0 || name === profile) return
    asked = name
    limit.restart()
    runner.run(["omarchy-powerprofiles-set", "autodetect", name], function(code) { if (code !== 0) root.asked = "" })
  }
  function cycle() { if (profiles.length > 1) set(profiles[(profiles.indexOf(profile) + 1) % profiles.length]) }

  property real uptime: 0
  onWatchedChanged: if (watched) { read(); clock.reload() }
  FileView {
    id: clock
    path: "/proc/uptime"
    printErrors: false
    onLoaded: root.uptime = parseFloat(text()) || 0
  }
  Timer { interval: 60000; repeat: true; running: root.watched; onTriggered: clock.reload() }
}

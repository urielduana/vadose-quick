import QtQuick
import Quickshell

// The small switches and captures. Each is Omarchy's own command; the state is
// read when the panel opens and again after a change, never in between.
Item {
  id: root

  required property var runner
  property bool watched: false

  property bool dnd: false
  property bool dndKnown: true
  property bool night: false
  property bool awake: false
  property bool recording: false
  // Programs the captures and the night light need, as far as this machine
  // has them; everything until that is known.
  property var has: ({ hyprsunset: true, omasnap: true, hyprpicker: true, tesseract: true, recorder: true })
  property bool looked: false

  onWatchedChanged: if (watched) { look(); read() }

  function look() {
    if (looked) return
    looked = true
    runner.run(["sh", "-c", "for c; do command -v \"$c\" >/dev/null 2>&1 && echo \"$c\"; done; true", "sh", "hyprsunset", "omasnap", "hyprpicker", "tesseract", "gpu-screen-recorder", "wf-recorder"], function(code, out) {
      if (code !== 0) return
      var found = out.split("\n")
      function there(name) { return found.indexOf(name) >= 0 }
      root.has = { hyprsunset: there("hyprsunset"), omasnap: there("omasnap"), hyprpicker: there("hyprpicker"), tesseract: there("tesseract"), recorder: there("gpu-screen-recorder") || there("wf-recorder") }
    })
  }

  function read() { readDnd(); readNight(); readAwake(); runner.run(["omarchy-capture-screenrecording", "--status"], function(code) { root.recording = code === 0 }) }
  function takeDnd(code, out) {
    var said = out.trim()
    dndKnown = code === 0 && (said === "on" || said === "off")
    if (dndKnown) dnd = said === "on"
  }
  function readDnd() { runner.run(["omarchy-shell", "notifications", "isDnd"], takeDnd) }
  function enabledIn(out) { try { return JSON.parse(out).enabled === true } catch (e) { return false } }
  function readNight() { runner.run(["omarchy-toggle-nightlight", "--status"], function(code, out) { if (!root.nightBusy) root.night = root.enabledIn(out) }) }
  function readAwake() { runner.run(["omarchy-toggle-idle", "--status"], function(code, out) { root.awake = root.enabledIn(out) }) }

  function toggleDnd() { dnd = !dnd; runner.run(["omarchy-shell", "notifications", "setDnd", dnd ? "on" : "off"], takeDnd) }
  // This one keeps trying for up to two seconds while hyprsunset starts.
  property bool nightBusy: false
  function toggleNight() {
    if (nightBusy) return
    nightBusy = true
    night = !night
    runner.run(["omarchy-toggle-nightlight"], function() { root.nightBusy = false; root.readNight() })
  }
  function toggleAwake() { awake = !awake; runner.run(["omarchy-toggle-idle", awake ? "stay-awake" : "allow-idle"], function() { root.readAwake() }) }

  // Captures start once the panel has gone from the screen.
  readonly property var captures: ({
    screenshot: ["omarchy-capture-screenshot"],
    color: ["hyprpicker", "-a"],
    text: ["omarchy-capture-text"],
    record: ["omarchy-menu", "summon", "trigger.capture.screenrecord"],
    stop: ["omarchy-capture-screenrecording", "--stop-recording"]
  })
  property var next: null
  function capture(which) {
    next = captures[which === "record" && recording ? "stop" : which] || null
    if (next) after.restart()
  }
  Timer {
    id: after
    interval: 350
    onTriggered: { if (root.next) Quickshell.execDetached(root.next); root.next = null }
  }
}

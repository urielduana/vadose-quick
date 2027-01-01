import QtQuick
import Quickshell
import "Model.js" as Model

// Brightness of every display that has one to set. External monitors answer
// slowly over DDC, so they are read once when the panel opens and written one
// at a time, only when the slider has come to rest.
Item {
  id: root

  required property var runner
  property bool watched: false

  property var rows: []
  property var levels: ({})
  property bool reading: false
  property real readAt: 0
  // Levels asked for and not written yet, by display.
  property var pending: ({})
  property bool writing: false

  onWatchedChanged: if (watched) read(false)
  readonly property string screens: Quickshell.screens.map(function(s) { return s.name }).sort().join()
  onScreensChanged: { readAt = 0; if (watched) read(true) }

  function read(force) {
    if (reading || writing || (!force && Date.now() - readAt < 10000)) return
    reading = true
    runner.run(["omarchy-monitor-state"], function(code, out) {
      root.reading = false
      var found = code === 0 ? Model.displays(out) : null
      if (!found) return
      root.readAt = Date.now()
      var next = {}
      found.forEach(function(row) { next[row.name] = root.pending[row.name] !== undefined || rest.running ? root.levels[row.name] || row.level : row.level; delete row.level })
      root.levels = next
      if (JSON.stringify(found) !== JSON.stringify(root.rows)) root.rows = found
    })
  }

  function set(name, percent) {
    if (levels[name] === undefined || !isFinite(percent)) return
    var level = Model.clamp(Math.round(percent), 1, 100)
    if (level === levels[name]) return
    var shown = Object.assign({}, levels)
    shown[name] = level
    levels = shown
    var waiting = Object.assign({}, pending)
    waiting[name] = level
    pending = waiting
    rest.restart()
  }
  Timer { id: rest; interval: 160; onTriggered: root.write() }

  function write() {
    var names = Object.keys(pending)
    if (writing || names.length === 0) return
    var name = names[0], level = pending[name]
    var waiting = Object.assign({}, pending)
    delete waiting[name]
    pending = waiting
    writing = true
    runner.run(["omarchy-brightness-display", "--no-osd", "--monitor", name, level + "%"], function(code) {
      root.writing = false
      if (Object.keys(root.pending).length > 0) { if (!rest.running) root.write() }
      else if (code !== 0) root.read(true)
    })
  }
}

import QtQuick
import Quickshell
import "Model.js" as Model

// Drives that can be pulled out. Looked for only while the panel is open; the
// udisksctl calls ask for no rights beyond what the user already has.
Item {
  id: root

  required property var runner
  property bool watched: false

  property var rows: []
  // Disk to "open" or "eject" while that runs, and to what went wrong.
  property var busy: ({})
  property var problems: ({})
  property bool reading: false

  function put(map, key, value) {
    var next = Object.assign({}, map)
    if (value) next[key] = value
    else delete next[key]
    return next
  }

  Timer { interval: 3000; repeat: true; triggeredOnStart: true; running: root.watched; onTriggered: root.read() }
  onWatchedChanged: if (!watched) problems = ({})

  function read(then) {
    if (reading && !then) return
    reading = true
    runner.run(["lsblk", "-J", "-b", "-o", "NAME,PATH,TYPE,RM,HOTPLUG,TRAN,FSTYPE,LABEL,VENDOR,MODEL,SIZE,MOUNTPOINTS"], function(code, out) {
      root.reading = false
      var found = code === 0 ? Model.drives(out) : null
      if (found && JSON.stringify(found) !== JSON.stringify(root.rows)) root.rows = found
      if (then) then()
    })
  }

  signal opened()

  function open(row) {
    if (busy[row.disk]) return
    problems = put(problems, row.disk, "")
    if (row.locked) { Quickshell.execDetached(["omarchy-drive-unlock", row.locked]); opened(); return }
    if (row.mount) { show(row.mount); return }
    busy = put(busy, row.disk, "open")
    runner.run(["udisksctl", "mount", "--no-user-interaction", "-b", row.volume], function(code) {
      root.read(function() {
        root.busy = root.put(root.busy, row.disk, "")
        var now = root.rows.filter(function(r) { return r.disk === row.disk })[0]
        if (now && now.mount) root.show(now.mount)
        else root.problems = root.put(root.problems, row.disk, "open")
      })
    }, { LC_ALL: "C" })
  }
  function show(path) {
    if (path.charAt(0) !== "/") return
    Quickshell.execDetached(["xdg-open", path])
    opened()
  }

  function eject(row) {
    if (busy[row.disk]) return
    problems = put(problems, row.disk, "")
    busy = put(busy, row.disk, "eject")
    step(row, Model.ejectSteps(row), 0)
  }
  function step(row, steps, index) {
    if (index >= steps.length) { finish(row, ""); return }
    runner.run(steps[index], function(code, out, errors) {
      if (code === 0) root.step(row, steps, index + 1)
      else root.finish(row, /busy/i.test(errors) ? "busy" : "eject")
    }, { LC_ALL: "C" })
  }
  function finish(row, problem) {
    read(function() {
      root.busy = root.put(root.busy, row.disk, "")
      root.problems = root.put(root.problems, row.disk, problem)
    })
  }
}

import QtQuick
import Quickshell.Io

// Runs commands given as argument lists, never as a shell string, and hands
// back how each ended: the exit code (-1 when it never ran or took too long),
// its output and its errors.
QtObject {
  id: root

  function run(argv, done, environment) {
    job.createObject(root, { command: argv, done: done || null, environment: environment || ({}) }).running = true
  }

  property Component job: Component {
    Process {
      id: process
      property var done: null
      property int code: -1
      property bool over: false
      stdout: StdioCollector { id: output; waitForEnd: true }
      stderr: StdioCollector { id: errors; waitForEnd: true }
      onExited: function(exitCode) { code = exitCode }
      onRunningChanged: if (!running) Qt.callLater(finish)
      function finish() {
        if (over) return
        over = true
        if (done) done(code, String(output.text || "").slice(0, 262144), String(errors.text || "").slice(0, 4096))
        process.destroy()
      }
      property Timer limit: Timer { interval: 60000; running: process.running; onTriggered: { process.running = false } }
    }
  }
}

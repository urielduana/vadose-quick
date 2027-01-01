import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.Commons
import "Model.js" as Model

// Outputs, inputs and what plays, from PipeWire.
Item {
  id: root

  required property var runner
  property var source: Pipewire
  property bool live: true
  // The panel is open; and, further in, its list of devices.
  property bool watched: false
  property bool wanted: false

  readonly property var nodes: source && source.nodes ? Model.list(source.nodes.values) : []
  readonly property var sink: source ? source.defaultAudioSink : null
  readonly property var input: source ? source.defaultAudioSource : null

  function find(id, name) {
    for (var i = 0; i < nodes.length; i++) if (nodes[i].id === id && String(nodes[i].name || "") === name) return nodes[i]
    return null
  }

  // ---- Output volume. A sink that only processes sound has its loudness in
  //      the one it feeds; omarchy-audio-output-sink says which.

  property string loudName: ""
  readonly property var loud: {
    if (!sink || loudName === "" || loudName === String(sink.name)) return sink
    for (var i = 0; i < nodes.length; i++)
      if (nodes[i].isSink && !nodes[i].isStream && nodes[i].audio && String(nodes[i].name) === loudName) return nodes[i]
    return sink
  }
  readonly property string sinkName: sink ? String(sink.name || "") : ""
  onSinkNameChanged: resolve.restart()
  onNodesChanged: if (!hardware) resolve.restart()
  readonly property bool hardware: /^(alsa|bluez)_output\./.test(sinkName)
  Timer {
    id: resolve
    interval: 300
    onTriggered: {
      if (root.hardware || root.sinkName === "" || !root.live) { root.loudName = ""; return }
      var asked = root.sinkName
      root.runner.run(["omarchy-audio-output-sink"], function(code, out) {
        if (code === 0 && asked === root.sinkName) root.loudName = out.trim()
      })
    }
  }

  readonly property bool hasOutput: !!loud && !!loud.audio
  readonly property real volume: hasOutput ? loud.audio.volume : 0
  readonly property bool muted: hasOutput && loud.audio.muted === true
  readonly property string outputLabel: Model.deviceLabel(sink)
  readonly property string outputKind: Model.sinkKind(sink, PulseAudio.portFor(sink))

  function setVolume(value) {
    if (!hasOutput || !isFinite(value)) return
    loud.audio.volume = Model.clamp(value, 0, 1)
    if (value > 0 && loud.audio.muted) loud.audio.muted = false
  }
  // Up never pulls down an output that something raised past 100 %.
  function changeVolume(step) {
    if (!hasOutput) return
    loud.audio.volume = Model.clamp(volume + step, 0, Math.max(1, volume))
    if (step > 0 && loud.audio.muted) loud.audio.muted = false
  }
  function toggleMute() { if (hasOutput) loud.audio.muted = !loud.audio.muted }

  // ---- Microphone. Quickshell gives a virtual one no level of its own.

  readonly property bool inputByHand: live && UntypedInput.active
  readonly property bool hasInput: inputByHand ? UntypedInput.known : !!input && !!input.audio
  readonly property real inputVolume: inputByHand ? UntypedInput.volume : hasInput ? input.audio.volume : 0
  readonly property bool inputMuted: hasInput && (inputByHand ? UntypedInput.muted : input.audio.muted === true)
  readonly property string inputLabel: Model.deviceLabel(input)

  function setInputVolume(value) {
    if (!hasInput || !isFinite(value)) return
    if (inputByHand) UntypedInput.setVolume(value)
    else input.audio.volume = Model.clamp(value, 0, 1)
  }
  function toggleInputMute() {
    if (!hasInput) return
    if (inputByHand) UntypedInput.setMuted(!UntypedInput.muted)
    else input.audio.muted = !input.audio.muted
  }

  // Some program takes sound from a microphone. Links tell a microphone from
  // the monitor of an output, which visualizers and screen recorders take.
  readonly property bool inputInUse: {
    if (!hasInput || inputMuted || !source.linkGroups) return false
    var links = Model.list(source.linkGroups.values)
    for (var i = 0; i < links.length; i++) {
      var from = links[i].source, to = links[i].target
      if (!from || !to || from.isSink || from.isStream || !to.isStream || to.isSink) continue
      if (!from.audio && from !== input) continue
      if (AudioNodes.isShellLevelMeter(to.name) || AudioNodes.platformHides(to.name, names)) continue
      return true
    }
    return false
  }
  readonly property var names: nodes.map(function(node) { return String(node.name || "") })

  // ---- Lists, as plain rows; delegates find their node by id and name.

  // Spotifast's own way to its equalizer: sound sent there by hand is lost.
  readonly property var privateSink: /^spotifast\.soloist\./
  property var sinkThere: ({})
  property var sourceThere: ({})
  readonly property var sinkNodes: watched || wanted ? nodes.filter(function(n) { return n.isSink && !n.isStream && !privateSink.test(String(n.name)) && !AudioNodes.platformHides(n.name, names) }) : []
  readonly property var sourceNodes: watched || wanted ? nodes.filter(function(n) {
    return !n.isSink && !n.isStream && (n.audio || sourceThere[String(n.name)] !== undefined) && !AudioNodes.platformHides(n.name, names)
  }) : []
  readonly property var playing: watched ? nodes.filter(function(n) {
    return n.isStream && n.isSink && n.audio && String(n.name).indexOf("omarchy_speaker_tuning") !== 0 && !AudioNodes.platformHides(n.name, names)
  }) : []

  function deviceRows(list, there, current, kind) {
    return list.filter(function(n) { return n === current || there[String(n.name)] !== false }).map(function(n) {
      return { key: "node:" + n.id, id: n.id, name: String(n.name || ""), label: Model.deviceLabel(n), kind: kind(n), current: n === current }
    }).sort(function(a, b) { return a.label.localeCompare(b.label) })
  }
  readonly property var liveLists: ({
    outputs: deviceRows(sinkNodes, sinkThere, sink, function(n) { return Model.sinkKind(n, PulseAudio.portFor(n)) }),
    inputs: deviceRows(sourceNodes, sourceThere, input, Model.sourceKind),
    apps: Model.appRows(playing)
  })
  property var outputs: []
  property var inputs: []
  property var apps: []
  onLiveListsChanged: settle.restart()
  // PipeWire may be taking a node away just now; rows wait for it to be done.
  Timer {
    id: settle
    interval: 75
    onTriggered: ["outputs", "inputs", "apps"].forEach(function(which) {
      if (JSON.stringify(root[which]) !== JSON.stringify(root.liveLists[which])) root[which] = root.liveLists[which]
    })
  }

  // Which devices have something plugged in, asked when the list is opened
  // and when devices come or go under it.
  readonly property string deviceKey: wanted || routing ? nodes.filter(function(n) { return !n.isStream }).map(function(n) { return n.id }).join() : ""
  onDeviceKeyChanged: if (deviceKey !== "" && live) check.restart()
  Timer {
    id: check
    interval: 50
    onTriggered: {
      root.runner.run(["omarchy-audio-sink-availability"], function(code, out) { if (code === 0) root.sinkThere = Model.availability(out) })
      root.runner.run(["omarchy-audio-sink-availability", "sources"], function(code, out) { if (code === 0) root.sourceThere = Model.availability(out) })
    }
  }

  function choose(row, isOutput) {
    var node = row ? find(row.id, row.name) : null
    if (!node) return
    if (isOutput) source.preferredDefaultAudioSink = node
    else if (node.audio) source.preferredDefaultAudioSource = node
    runner.run([isOutput ? "omarchy-audio-output-set-default" : "omarchy-audio-input-set-default", String(node.id), String(node.name)])
  }

  // A headset just connected from here becomes the output, once it shows up.
  property string awaited: ""
  function expect(address) { awaited = String(address).toLowerCase().replace(/[^0-9a-f]/g, ""); patience.tries = 0; patience.restart() }
  Timer {
    id: patience
    property int tries: 0
    interval: 500
    repeat: true
    onTriggered: {
      tries++
      var found = root.nodes.filter(function(n) {
        return n.isSink && !n.isStream && /^bluez/.test(String(n.name)) && String(n.name).toLowerCase().replace(/[^0-9a-f]/g, "").indexOf(root.awaited) >= 0
      })[0]
      if (found) root.choose({ id: found.id, name: String(found.name) }, true)
      if (found || tries >= 8) stop()
    }
  }

  // ---- Where each program plays. WirePlumber keeps the choice for the next
  //      time the program plays; without one it follows the main output.

  property bool routing: false
  property var pins: ({})
  readonly property string playingKey: playing.map(function(n) { return n.id }).join()
  onPlayingKeyChanged: if (playingKey !== "") pinsSoon.restart()
  onWatchedChanged: if (watched) pinsSoon.restart()
  Timer { id: pinsSoon; interval: 120; onTriggered: root.readPins() }
  function readPins() {
    if (!live) return
    runner.run(["pw-metadata"], function(code, out) { if (code === 0) root.pins = Model.pins(out) })
  }
  function serialOf(node) { return node && node.ready && node.properties ? String(node.properties["object.serial"] || "") : "" }
  // The output a program was sent to, as its row in `outputs`; null when it follows.
  function routeOf(app) {
    for (var i = 0; app && i < app.ids.length; i++) {
      var serial = pins[app.ids[i].id]
      if (!serial) continue
      for (var j = 0; j < outputs.length; j++) if (serialOf(find(outputs[j].id, outputs[j].name)) === serial) return outputs[j]
    }
    return null
  }
  function route(app, row) {
    var target = row ? serialOf(find(row.id, row.name)) : "-1"
    if (!/^(-1|[0-9]+)$/.test(target)) return
    nodesOf(app).forEach(function(node) {
      runner.run(["pw-metadata", "--", String(node.id), "target.object", target, "Spa:Id"], function() { pinsSoon.restart() })
    })
  }

  function nodesOf(app) {
    var found = []
    for (var i = 0; app && i < app.ids.length; i++) {
      var node = find(app.ids[i].id, app.ids[i].name)
      if (node && node.audio) found.push(node)
    }
    return found
  }
  function setAppVolume(app, value) { nodesOf(app).forEach(function(node) { node.audio.volume = Model.clamp(value, 0, 1) }) }
  function toggleAppMute(app) {
    var found = nodesOf(app)
    var mute = found.some(function(node) { return !node.audio.muted })
    found.forEach(function(node) { node.audio.muted = mute })
  }

  // A node's level and properties stay empty until something holds on to it.
  PwObjectTracker {
    objects: root.live ? [root.loud, root.sink, root.input].filter(Boolean).concat(root.sinkNodes, root.sourceNodes, root.playing) : []
  }
}

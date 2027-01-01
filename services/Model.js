.pragma library

// Plain functions behind the services, so they can be tested in Node.

function clean(text, limit) {
  return String(text === undefined || text === null ? "" : text)
    .replace(/[\u0000-\u001f\u007f-\u009f\u2028\u2029\u202a-\u202e\u2066-\u2069]+/g, " ").trim().slice(0, limit || 120)
}

function clamp(value, low, high) { return Math.max(low, Math.min(high, value)) }

// Values of a Quickshell model, a list or nothing, as an array.
function list(values) {
  var out = []
  var count = values ? Number(values.length) || 0 : 0
  for (var i = 0; i < count; i++) if (values[i]) out.push(values[i])
  return out
}

// ---- Network

// NetworkManager's own two scales disagree by a few dB, hence these steps.
function bars(strength) {
  var percent = Number(strength) * 100
  return percent >= 60 ? 4 : percent >= 50 ? 3 : percent >= 40 ? 2 : percent >= 15 ? 1 : 0
}

// One row a name: the connected or strongest one of several with the same.
function networkRows(networks, openTypes, enterpriseTypes) {
  var byName = {}
  list(networks).forEach(function(network) {
    var ssid = String(network.name || "")
    if (ssid === "") return
    var row = {
      key: "net:" + ssid, ssid: ssid, bars: bars(network.signalStrength), connected: !!network.connected,
      known: !!network.known, open: openTypes.indexOf(network.security) >= 0,
      enterprise: enterpriseTypes.indexOf(network.security) >= 0
    }
    var held = byName["$" + ssid]
    if (!held || (row.connected && !held.connected) || (row.connected === held.connected && row.bars > held.bars)) byName["$" + ssid] = row
  })
  return Object.keys(byName).map(function(key) { return byName[key] }).sort(function(a, b) {
    return (b.connected - a.connected) || (b.known - a.known) || (b.bars - a.bars) || a.ssid.localeCompare(b.ssid)
  }).slice(0, 60)
}

// ---- Bluetooth

function addressLike(text) { return /^([0-9a-f]{2}[:-]){5}[0-9a-f]{2}$/i.test(String(text).trim()) }

function deviceRows(devices) {
  var seen = {}
  return list(devices).map(function(device) {
    var address = String(device.address || "")
    var name = clean(device.name || device.deviceName, 80)
    var known = !!(device.paired || device.bonded || device.trusted)
    return {
      key: "bt:" + address, address: address, name: name || address, icon: String(device.icon || ""),
      connected: !!device.connected, known: known || !!device.connected,
      battery: device.batteryAvailable ? Math.round(clamp(Number(device.battery) || 0, 0, 1) * 100) : -1
    }
  }).filter(function(row) {
    if (!addressLike(row.address) || seen[row.address]) return false
    seen[row.address] = true
    return row.known || !addressLike(row.name)
  }).sort(function(a, b) {
    return (b.connected - a.connected) || (b.known - a.known) || a.name.localeCompare(b.name)
  }).slice(0, 60)
}

// ---- Sound

function deviceLabel(node) {
  if (!node) return ""
  var props = node.ready && node.properties ? node.properties : {}
  var label = clean(node.nickname || props["node.nick"] || node.description || node.name, 90)
  return label.replace(/^built-?in audio\s+/i, "").replace(/\s+(Output|Input)$/i, "") || label
}

function describes(node, words) {
  var props = node && node.ready && node.properties ? node.properties : {}
  return words.test([node.name, node.description, node.nickname, props["device.icon-name"], props["device.product.name"]].join(" "))
}

function sinkKind(node, port) {
  if (!node) return "speaker"
  if (port && port.headphones !== undefined ? port.headphones : describes(node, /head(phone|set)|ear(bud|phone)|airpod/i)) return "headphones"
  if (describes(node, /bluez|bluetooth/i)) return "bluetooth"
  if (describes(node, /hdmi|displayport|display/i)) return "monitor"
  return "speaker"
}

function sourceKind(node) {
  if (node && describes(node, /headset/i)) return "headphones"
  if (node && describes(node, /bluez|bluetooth/i)) return "bluetooth"
  return "microphone"
}

function availability(raw) {
  var out = {}
  String(raw || "").split("\n").forEach(function(line) {
    var parts = line.trim().split("\t")
    if (parts.length >= 2) out[parts[0]] = parts[1] !== "0"
  })
  return out
}

function appName(node) {
  var props = node && node.ready && node.properties ? node.properties : {}
  var name = clean(props["application.name"], 80)
  if (/^(audio-src|pipewire alsa.*|alsa plug-in.*)$/i.test(name)) name = clean(props["application.process.binary"], 80) || name
  return name || clean(node.description || props["media.name"] || node.name, 80)
}

// One row a program: a browser playing in three tabs is one slider.
// Streams sent to an output of their own, from what pw-metadata lists: node id
// to the output's serial. -1 is "wherever the main output goes".
function pins(text) {
  var out = {}, line = /^update: id:(\d+) key:'target\.object' value:'(\d+)'/
  String(text || "").split("\n").forEach(function(row) {
    var found = line.exec(row)
    if (found) out[found[1]] = found[2]
  })
  return out
}

function appRows(nodes) {
  var rows = [], byName = {}
  list(nodes).forEach(function(node) {
    var name = appName(node)
    if (!name) return
    var props = node.ready && node.properties ? node.properties : {}
    var row = byName["$" + name]
    if (!row) {
      row = byName["$" + name] = { key: "app:" + name, name: name, icons: [], ids: [] }
      rows.push(row)
    }
    ;[props["application.icon-name"], props["application.process.binary"], props["application.name"]].forEach(function(icon) {
      icon = clean(icon, 80)
      if (icon && row.icons.indexOf(icon) < 0) row.icons.push(icon)
    })
    row.ids.push({ id: node.id, name: String(node.name || "") })
  })
  return rows.sort(function(a, b) { return a.name.localeCompare(b.name) }).slice(0, 12)
}

// ---- Displays

// The eighth line of omarchy-monitor-state is the list of displays.
function displays(raw) {
  var found = []
  try { found = JSON.parse(String(raw || "").split("\n")[7] || "[]") } catch (e) { return null }
  if (!Array.isArray(found)) return null
  var rows = found.filter(function(d) {
    return d && d.enabled && typeof d.brightness === "number" && /^[A-Za-z0-9._-]+$/.test(String(d.name || ""))
  }).map(function(d) {
    return { key: "display:" + d.name, name: String(d.name), title: /^(eDP|LVDS|DSI)-/.test(d.name) ? "" : clean(d.model, 40) || String(d.name), level: clamp(Math.round(d.brightness), 0, 100) }
  })
  rows.forEach(function(row) {
    if (row.title && rows.some(function(other) { return other !== row && other.title === row.title })) row.twin = true
  })
  rows.forEach(function(row) { if (row.twin) { row.title += " · " + row.name; delete row.twin } })
  return rows
}

// ---- Drives

var systemMounts = /^(\/|\/(boot|home|usr|var|etc|opt|srv|efi|nix)(\/.*)?|\[SWAP\])$/

function mountsOf(device) {
  var points = Array.isArray(device.mountpoints) ? device.mountpoints : [device.mountpoint]
  return points.filter(function(point) { return typeof point === "string" && point !== "" })
}

function walk(device, visit) {
  visit(device)
  ;(Array.isArray(device.children) ? device.children : []).forEach(function(child) { if (child) walk(child, visit) })
}

// Drives that can be pulled out, from lsblk's JSON. One the system runs from
// is never among them.
function drives(raw) {
  var found = []
  try { found = JSON.parse(raw).blockdevices } catch (e) { return null }
  if (!Array.isArray(found)) return null
  var rows = []
  found.forEach(function(disk) {
    if (!disk || disk.type !== "disk" || !/^\/dev\/[A-Za-z0-9]+$/.test(String(disk.path || ""))) return
    var usb = disk.tran === "usb"
    if (!disk.rm && !usb && !(disk.tran === "mmc" && disk.hotplug)) return
    var system = false, volumes = [], mounted = [], unlocked = [], locked = ""
    walk(disk, function(part) {
      var path = String(part.path || "")
      var points = mountsOf(part)
      if (points.some(function(point) { return systemMounts.test(point) })) system = true
      if (!/^\/dev\/[A-Za-z0-9\/._-]+$/.test(path) || path.indexOf("..") >= 0) return
      if (points.length) mounted.push(path)
      if (part.fstype === "crypto_LUKS") {
        if (Array.isArray(part.children) && part.children.length) unlocked.push(path)
        else locked = locked || path
      } else if (part.fstype && !/^(swap|LVM2_member|linux_raid_member)$/.test(part.fstype)) {
        volumes.push({ path: path, label: clean(part.label, 60), mount: points[0] || "" })
      }
    })
    if (system || (!volumes.length && !locked)) return
    // The biggest thing to open is the first one that is mounted or named.
    var main = volumes.filter(function(v) { return v.mount })[0] || volumes.filter(function(v) { return v.label })[0] || volumes[0] || null
    rows.push({
      key: "drive:" + disk.path, disk: disk.path, name: (main && main.label) || clean([disk.vendor, disk.model].filter(Boolean).join(" "), 60),
      size: Number(disk.size) || 0, volume: main ? main.path : "", mount: main ? main.mount : "", locked: main ? "" : locked,
      mounted: mounted, unlocked: unlocked, usb: usb
    })
  })
  return rows.slice(0, 6)
}

// The udisksctl calls that let a drive go, in order.
function ejectSteps(row) {
  var steps = row.mounted.map(function(path) { return ["udisksctl", "unmount", "--no-user-interaction", "-b", path] })
  row.unlocked.forEach(function(path) { steps.push(["udisksctl", "lock", "--no-user-interaction", "-b", path]) })
  if (row.usb) steps.push(["udisksctl", "power-off", "--no-user-interaction", "-b", row.disk])
  return steps
}

if (typeof module !== "undefined") module.exports = {
  clean: clean, bars: bars, networkRows: networkRows, deviceRows: deviceRows, appRows: appRows, availability: availability,
  displays: displays, drives: drives, ejectSteps: ejectSteps, sinkKind: sinkKind, deviceLabel: deviceLabel
}

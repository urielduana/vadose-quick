import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The panel's pages and its keyboard. Spots are found by walking the page and
// reached by where they stand, so a page can change without telling anyone.
PanelKeyCatcher {
  id: home

  required property var store
  required property var strings
  property bool shown: false
  // "" is the first page.
  property string page: ""

  readonly property color fg: Commons.Color.popups.text
  readonly property color dim: Util.alpha(fg, 0.65)
  readonly property color cardColor: Util.alpha(fg, 0.07)
  readonly property color accent: Commons.Color.accent
  readonly property color onAccent: Util.luminance(accent) > 0.4 ? "#101010" : "#ffffff"
  readonly property color urgent: Commons.Color.urgent

  signal leaveRequested(var argv)
  signal captureRequested(string which)

  implicitHeight: page === "" ? first.implicitHeight : Math.min(Style.space(520), detail.item ? detail.item.implicitHeight : 0)

  // ---- Pages

  readonly property var pages: ({ network: "PageNetwork.qml", bluetooth: "PageBluetooth.qml", sound: "PageSound.qml", power: "PagePower.qml" })
  // Stays on while the page fades away.
  property string lastPage: ""

  function goTo(name) {
    if (!pages[name] || page === name) return
    lastPage = name
    page = name
    if (keyboardMode) { current = null; Qt.callLater(function() { home.place("back") }) }
  }
  function goBack() {
    if (page === "") return
    var from = page
    page = ""
    if (keyboardMode) { current = null; Qt.callLater(function() { home.place("more:" + from) }) }
  }
  function reset() {
    page = ""
    lastPage = ""
    current = null
    keyboardMode = false
    main.contentY = 0
    first.appsOpen = false
  }

  function openStock(id) { leaveRequested(["omarchy-shell", "shell", "summon", id, "{}"]) }
  function leave(argv) { leaveRequested(argv) }
  function capture(which) { captureRequested(which) }

  // ---- Glyphs and words

  function wifiGlyph(bars) { return ["\u{F092F}", "\u{F091F}", "\u{F0922}", "\u{F0925}", "\u{F0928}"][bars] || "\u{F092F}" }
  function soundGlyph(kind) { return { headphones: "\u{F02CB}", bluetooth: "\u{F00AF}", monitor: "\u{F0379}", microphone: "\u{F036C}" }[kind] || "\u{F04C3}" }
  function profileGlyph(name) { return { "power-saver": "\u{F032A}", performance: "\u{F04C5}" }[name] || "\u{F05D1}" }
  function deviceGlyph(icon) {
    var kinds = [[/head|audio/, "\u{F02CB}"], [/mouse/, "\u{F037D}"], [/keyboard/, "\u{F030C}"], [/gaming|joystick/, "\u{F0297}"], [/phone/, "\u{F011C}"], [/computer/, "\u{F0322}"], [/printer/, "\u{F042A}"]]
    for (var i = 0; i < kinds.length; i++) if (kinds[i][0].test(icon)) return kinds[i][1]
    return "\u{F00AF}"
  }
  readonly property string networkGlyph: networkGlyphOf(store.net)
  function networkGlyphOf(net) {
    if (net.kind === "ethernet") return "\u{F0200}"
    if (net.kind === "wifi") return net.restricted ? "\u{F092B}" : wifiGlyph(net.bars)
    return net.kind === "idle" ? "\u{F092F}" : "\u{F05AA}"
  }
  readonly property string bluetoothGlyph: !store.bt.on ? "\u{F00B2}" : store.bt.connected.length > 0 ? "\u{F00B1}" : "\u{F00AF}"
  readonly property string volumeGlyph: store.sound.muted || store.sound.volume <= 0 ? "\u{F0581}"
    : store.sound.volume < 0.34 ? "\u{F057F}" : store.sound.volume < 0.67 ? "\u{F0580}" : "\u{F057E}"
  readonly property string batteryGlyph: store.power.charging ? "\u{F0084}" : store.power.percent >= 95 ? "\u{F0079}"
    : String.fromCodePoint(0xF0079 + Math.max(1, Math.min(9, Math.round(store.power.percent / 10))))

  function bytes(size) {
    var units = ["B", "kB", "MB", "GB", "TB"], unit = 0
    while (size >= 1000 && unit < units.length - 1) { size /= 1000; unit++ }
    return Commons.I18n.formatNumber(size, size < 10 && unit > 0 ? 1 : 0) + " " + units[unit]
  }
  function uptime(seconds) {
    var minutes = Math.floor(seconds / 60), hours = Math.floor(minutes / 60), days = Math.floor(hours / 24)
    var n = Commons.I18n.formatNumber
    if (days > 0) return strings.t("footer.upDays").arg(n(days)).arg(n(hours % 24))
    if (hours > 0) return strings.t("footer.upHours").arg(n(hours)).arg(n(minutes % 60))
    return strings.t("footer.upMinutes").arg(n(minutes))
  }

  // ---- Keyboard

  property Item current: null
  property bool keyboardMode: false
  // Where the cursor was, for when a list is rebuilt under it.
  property string lastKey: ""
  property point lastSpot: Qt.point(0, 0)

  readonly property Flickable scroller: page === "" ? main : detail.item ? detail.item.scroller : null
  readonly property Item stage: page === "" ? first : detail.item

  function spots() {
    var found = []
    function look(item) {
      for (var i = 0; i < item.children.length; i++) {
        var child = item.children[i]
        if (!child.visible) continue
        if (child.navKey && child.enabled) {
          var at = child.mapToItem(home.stage, 0, 0)
          found.push({ item: child, x: at.x, y: at.y, w: child.width, h: child.height, cx: at.x + child.width / 2, cy: at.y + child.height / 2 })
        }
        look(child)
      }
    }
    if (stage) look(stage)
    // Reading order. A chevron stands on its tile, a hair to the end of it.
    return found.sort(function(a, b) { return Math.abs(a.cy - b.cy) > Style.space(8) ? a.cy - b.cy : a.x - b.x })
  }

  function select(spot) {
    if (!spot) return
    current = spot.item
    lastKey = spot.item.navKey
    lastSpot = Qt.point(spot.cx, spot.cy)
    reveal(spot.item)
  }
  function reveal(item) {
    var view = scroller
    if (!view || !view.interactive) return
    for (var up = item; up && up !== view.contentItem; up = up.parent) if (up === home) return
    var top = item.mapToItem(view.contentItem, 0, 0).y, room = Style.space(12)
    if (top - room < view.contentY) view.contentY = Math.max(0, top - room)
    else if (top + item.height + room > view.contentY + view.height) view.contentY = Math.min(view.contentHeight - view.height, top + item.height + room - view.height)
  }
  function place(key) {
    var all = spots()
    select(all.filter(function(spot) { return spot.item.navKey === key })[0] || all[0])
  }
  // The spot the cursor is on; after a rebuild the one of the same name, or
  // the nearest to where it stood.
  function held(all) {
    var here = all.filter(function(spot) { return spot.item === home.current })[0]
      || all.filter(function(spot) { return spot.item.navKey === home.lastKey })[0]
    if (here || lastKey === "") return here || null
    return all.slice().sort(function(a, b) { return away(a) - away(b) })[0] || null
  }
  function away(spot) { return Math.abs(spot.cx - lastSpot.x) + Math.abs(spot.cy - lastSpot.y) }

  function step(dx, dy) {
    var all = spots()
    var here = keyboardMode || current ? held(all) : null
    keyboardMode = true
    if (!here) { select(all[0]); return }
    if (here.item !== current) { select(here); return }
    if (dx !== 0 && here.item.slides) { here.item.adjusted(dx); return }
    var best = null, least = Infinity
    all.forEach(function(spot) {
      if (spot.item === here.item) return
      var score
      if (dy !== 0) {
        var down = (spot.cy - here.cy) * dy
        if (down < Style.space(9)) return
        var aside = Math.max(0, Math.max(spot.x - here.cx, here.cx - spot.x - spot.w))
        score = down * 3 + aside + Math.abs(spot.cx - here.cx) * 0.1
      } else {
        // A chevron lies within its tile's bounds, so the far edges compare.
        var along = dx > 0 ? (spot.x + spot.w / 2) - (here.x + Math.min(here.w / 2, here.w)) : (here.x + here.w / 2) - (spot.x + spot.w / 2)
        if (along <= 0 || Math.abs(spot.cy - here.cy) > Math.max(spot.h, here.h) / 2) return
        score = along
      }
      if (score < least) { least = score; best = spot }
    })
    select(best || here)
  }

  onMoveRequested: function(dx, dy) { step(dx, dy) }
  onTabRequested: function(direction) {
    var all = spots()
    var here = keyboardMode ? held(all) : null
    keyboardMode = true
    var index = here ? all.indexOf(here) : direction > 0 ? -1 : 0
    select(all[(index + direction + all.length) % all.length])
  }
  onActivateRequested: {
    var here = keyboardMode ? held(spots()) : null
    if (!here) return
    if (here.item !== current) select(here)
    else current.activate()
  }
  onCloseRequested: if (page !== "") goBack(); else leaveRequested(null)
  onTextKey: function(text) { if (text === "m") store.sound.toggleMute() }

  HoverHandler {
    property point last: Qt.point(-1, -1)
    onPointChanged: {
      var p = point.position
      if (Math.abs(p.x - last.x) + Math.abs(p.y - last.y) < 2) return
      // The first place it is seen at is no movement: a panel may open under it.
      var moved = last.x !== -1 || last.y !== -1
      last = Qt.point(p.x, p.y)
      if (moved) home.keyboardMode = false
    }
  }

  // ---- The two pages, one sliding a little as it takes over from the other.

  component Turning: Item {
    id: turning
    property bool front: false
    property real side: 0
    width: home.width
    height: home.height
    enabled: front
    visible: front || opacity > 0
    opacity: front ? 1 : 0
    x: front ? 0 : side * Style.space(28)
    Behavior on opacity { enabled: home.shown; NumberAnimation { duration: Style.duration(turning.front ? 180 : 110); easing.type: Easing.OutCubic } }
    Behavior on x { enabled: home.shown; NumberAnimation { duration: Style.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }
  }

  Turning {
    front: home.page === ""
    side: Commons.I18n.rightToLeft ? 1 : -1
    Flickable {
      id: main
      anchors.fill: parent
      contentWidth: width
      contentHeight: first.implicitHeight
      boundsBehavior: Flickable.StopAtBounds
      interactive: contentHeight > height + 1
      clip: interactive
      onContentHeightChanged: contentY = Math.max(0, Math.min(contentY, contentHeight - height))
      onHeightChanged: contentY = Math.max(0, Math.min(contentY, contentHeight - height))
      WheelScroll { flickable: main; enabled: main.interactive }
      PageMain { id: first; home: home; width: main.width }
    }
  }
  Turning {
    id: second
    front: home.page !== ""
    side: Commons.I18n.rightToLeft ? -1 : 1
    Loader {
      id: detail
      anchors.fill: parent
      active: home.lastPage !== "" && (home.page !== "" || second.visible)
      Component.onCompleted: load()
      function load() { if (home.lastPage !== "") setSource(home.pages[home.lastPage], { home: home }) }
    }
  }
  onLastPageChanged: detail.load()

  Rectangle {
    readonly property var view: home.scroller
    readonly property real begins: home.page === "" || !view ? 0 : view.y
    visible: !!view && view.interactive
    x: Commons.I18n.rightToLeft ? -Style.space(9) : home.width + Style.space(6)
    y: view ? begins + (view.height - height) * Math.max(0, Math.min(1, view.contentY / Math.max(1, view.contentHeight - view.height))) : 0
    width: Style.space(3)
    height: view ? Math.max(Style.space(24), view.height * view.height / Math.max(1, view.contentHeight)) : 0
    radius: width / 2
    color: home.fg
    opacity: 0.22
  }
}

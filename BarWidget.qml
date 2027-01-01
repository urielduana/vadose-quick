import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// One quiet cluster: network, Bluetooth while it is on, volume, the microphone
// while it is muted or heard, and the battery of a laptop. A click opens the
// panel, the wheel turns the volume and a middle click mutes.
BarWidget {
  id: root
  moduleName: "vadose.quick"

  readonly property var net: QuickStore.net
  readonly property var bt: QuickStore.bt
  readonly property var sound: QuickStore.sound
  readonly property var power: QuickStore.power
  readonly property var hostWindow: QsWindow.window

  function wifi(bars) { return ["\u{F092F}", "\u{F091F}", "\u{F0922}", "\u{F0925}", "\u{F0928}"][bars] || "\u{F092F}" }

  readonly property var marks: [
    { shown: true, dim: net.kind === "off" || net.kind === "none" || net.kind === "idle",
      glyph: net.kind === "ethernet" ? "\u{F0200}" : net.kind === "wifi" ? (net.restricted ? "\u{F092B}" : wifi(net.bars)) : net.kind === "idle" ? "\u{F092F}" : "\u{F05AA}" },
    { shown: bt.on, glyph: bt.connected.length > 0 ? "\u{F00B1}" : "\u{F00AF}" },
    { shown: sound.hasOutput, dim: sound.muted,
      glyph: sound.muted || sound.volume <= 0 ? "\u{F0581}" : sound.volume < 0.34 ? "\u{F057F}" : sound.volume < 0.67 ? "\u{F0580}" : "\u{F057E}" },
    { shown: sound.inputMuted || sound.inputInUse, dim: sound.inputMuted, active: sound.inputInUse, glyph: sound.inputMuted ? "\u{F036D}" : "\u{F036C}" },
    { shown: power.hasBattery, urgent: power.percent <= 15 && !power.charging,
      glyph: power.charging ? "\u{F0084}" : power.percent >= 95 ? "\u{F0079}" : String.fromCodePoint(0xF0079 + Math.max(1, Math.min(9, Math.round(power.percent / 10)))) }
  ]

  readonly property int slot: Math.round(Style.bar.iconSlot * 0.82)
  readonly property int count: marks.filter(function(mark) { return mark.shown }).length
  readonly property int length: count * slot + Style.space(6)
  implicitWidth: vertical ? barSize : length
  implicitHeight: vertical ? length : barSize

  // ---- Panel. The bar takes this widget for the panel, as it does the
  //      clock, so it carries the panel's side of that contract.

  readonly property var panel: panelLoader.item
  readonly property bool opened: panel ? panel.opened === true : false
  readonly property bool popoutSwitchClosing: panel ? panel.popoutSwitchClosing === true : false
  readonly property real openPanelIndicatorWidth: Style.space(24)
  readonly property real openPanelIndicatorHeight: Style.space(14)

  function open() { if (panel) panel.open() }
  function close() { if (panel) panel.close() }
  function toggle() { if (panel) panel.toggle() }
  function closeForPopoutSwitch() { if (panel) panel.closeForPopoutSwitch() }

  function injectPanel() {
    if (!panel) return
    panel.bar = root.bar
    panel.settings = root.settings
    panel.anchorItem = button
    panel.hostWidget = root
  }
  onBarChanged: injectPanel()
  onSettingsChanged: injectPanel()

  Loader {
    id: panelLoader
    source: Qt.resolvedUrl("QuickPanel.qml")
    visible: false
    onLoaded: root.injectPanel()
  }

  // The widget a key press is meant for: the open one, or the one on the
  // screen in use.
  function summoned() {
    var widgets = bar ? bar.moduleWidgets(moduleName) : []
    for (var i = 0; i < widgets.length; i++) if (widgets[i].opened) return widgets[i]
    var focused = Hyprland.focusedMonitor
    for (var j = 0; focused && j < widgets.length; j++) {
      var window = widgets[j].hostWindow
      if (window && window.screen && window.screen.name === focused.name) return widgets[j]
    }
    return root
  }

  ShellIpc {
    target: "vadose.quick"
    function toggle(): void { root.summoned().toggle() }
    function open(): void { root.summoned().open() }
    function close(): void { root.summoned().close() }
  }

  // ---- Input

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // The bar draws its tooltips itself, so names lose what could be markup.
  function plain(text) { return String(text).replace(/[<>&]/g, " ") }
  readonly property string tooltip: {
    var lines = []
    lines.push(net.kind === "wifi" ? strings.t("tip.wifi").arg(plain(net.ssid)) : strings.t({ ethernet: "tip.ethernet", off: "tip.wifiOff" }[net.kind] || "tip.offline"))
    if (bt.on && bt.connected.length > 0) lines.push(strings.t("tip.bluetooth").arg(plain(bt.connectedName)))
    if (sound.hasOutput) lines.push(sound.muted ? strings.t("tip.muted") : strings.t("tip.volume").arg(Commons.I18n.formatNumber(Math.round(sound.volume * 100))))
    if (sound.inputMuted) lines.push(strings.t("tip.micMuted"))
    else if (sound.inputInUse) lines.push(strings.t("tip.micInUse"))
    if (power.hasBattery) lines.push(strings.t("footer.battery").arg(Commons.I18n.formatNumber(power.percent)))
    return lines.join("\n")
  }

  property real turned: 0

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    fixedWidth: root.implicitWidth
    fixedHeight: root.implicitHeight
    tooltipText: root.opened ? "" : root.tooltip
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.toggle()
      else if (mouseButton === Qt.MiddleButton) root.sound.toggleMute()
    }
    onWheelMoved: function(delta) {
      var turn = Util.wheelSteps(root.turned, delta)
      root.turned = turn.remainder
      if (turn.steps === 0 || !root.sound.hasOutput) return
      root.sound.changeVolume(turn.steps * 0.05)
      if (!root.opened) QuickStore.showVolume()
    }

    Grid {
      anchors.centerIn: parent
      columns: root.vertical ? 1 : root.marks.length
      scale: button.pressScale
      Repeater {
        model: root.marks.length
        delegate: Item {
          id: mark
          required property int index
          readonly property var info: root.marks[index]
          visible: info.shown
          width: root.vertical ? root.barSize : root.slot
          height: root.vertical ? root.slot : root.barSize
          OpticalGlyph {
            anchors.centerIn: parent
            width: Style.bar.iconCanvas
            height: Style.bar.iconCanvas
            text: mark.info.glyph
            fontFamily: button.fontFamily
            fontSize: Style.bar.iconFont
            paintedSize: Style.bar.iconSize
            color: mark.info.urgent ? button.activeColor : mark.info.active ? Commons.Color.accent : button.foreground
            opacity: mark.info.dim ? 0.55 : 1
          }
        }
      }
    }
  }
}

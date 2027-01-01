import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons

// The first page: four large tiles, the levels, the small tiles, drives while
// there are any, and the way out.
Column {
  id: root
  required property var home
  readonly property var store: home.store
  readonly property var strings: home.strings
  readonly property real gap: Style.space(8)
  // The programs' own levels, folded away until asked for.
  property bool appsOpen: false
  // The program whose list of outputs is open.
  property string routed: ""
  Binding { target: root.store.sound; property: "routing"; value: root.visible && root.routed !== "" && root.appsOpen }

  spacing: Style.space(10)

  Grid {
    width: parent.width
    columns: 2
    spacing: root.gap
    readonly property real cell: (width - root.gap) / 2

    QsTile {
      readonly property var net: root.store.net
      home: root.home
      width: parent.cell
      name: "network"
      glyph: root.home.networkGlyph
      title: root.strings.t(net.kind === "ethernet" ? "ethernet.title" : net.kind === "none" ? "network.title" : "wifi.title")
      detail: net.switching ? root.strings.t(net.radioAsked ? "state.turningOn" : "state.turningOff")
        : net.kind === "none" ? root.strings.t("network.none")
        : net.kind === "off" ? root.strings.t("state.off")
        : net.kind === "idle" ? root.strings.t("state.notConnected")
        : net.restricted ? root.strings.t("network.restricted")
        : net.kind === "wifi" ? net.ssid : root.strings.t("state.connected")
      on: net.kind === "ethernet" || net.kind === "wifi" || net.kind === "idle"
      waiting: net.switching
      // Over a cable there is nothing to switch here, so the tile opens.
      onClicked: if (net.kind === "ethernet" || net.kind === "none" || net.radioBlocked) root.home.goTo("network"); else net.setRadio(!net.radioOn)
      onOpened: root.home.goTo("network")
    }
    QsTile {
      readonly property var bt: root.store.bt
      home: root.home
      width: parent.cell
      name: "bluetooth"
      glyph: root.home.bluetoothGlyph
      title: root.strings.t("bluetooth.title")
      detail: bt.switching ? root.strings.t(bt.asked ? "state.turningOn" : "state.turningOff")
        : !bt.available ? root.strings.t("bluetooth.none")
        : !bt.on ? root.strings.t("state.off")
        : bt.connected.length > 1 ? root.strings.tn("bluetooth.devices", bt.connected.length).arg(Commons.I18n.formatNumber(bt.connected.length))
        : bt.connected.length === 1 ? bt.connectedName : root.strings.t("state.on")
      on: bt.on
      waiting: bt.switching
      usable: bt.available
      onClicked: bt.setOn(!bt.on)
      onOpened: root.home.goTo("bluetooth")
    }
    QsTile {
      readonly property var sound: root.store.sound
      home: root.home
      width: parent.cell
      name: "sound"
      glyph: root.home.soundGlyph(sound.outputKind)
      title: root.strings.t("sound.output")
      detail: sound.hasOutput ? sound.outputLabel : root.strings.t("sound.noOutput")
      onClicked: root.home.goTo("sound")
      onOpened: root.home.goTo("sound")
    }
    QsTile {
      readonly property var power: root.store.power
      home: root.home
      width: parent.cell
      name: "power"
      glyph: root.home.profileGlyph(power.profile)
      title: root.strings.t("power.title")
      detail: power.profiles.length === 0 ? root.strings.t("power.none") : root.strings.t("power." + power.profile)
      on: power.profiles.length > 0 && power.profile !== "balanced"
      usable: power.profiles.length > 0
      onClicked: power.cycle()
      onOpened: root.home.goTo("power")
    }
  }

  Rectangle {
    width: parent.width
    // Not by its own height: hidden rows count for nothing while it is hidden.
    visible: root.store.sound.hasOutput || root.store.light.rows.length > 0
    implicitHeight: levels.implicitHeight + Style.space(16)
    radius: Style.space(14)
    color: root.home.cardColor

    Column {
      id: levels
      readonly property var sound: root.store.sound
      readonly property real tail: sound.apps.length > 0 ? Style.space(26) : 0
      x: Style.space(8)
      y: Style.space(8)
      width: parent.width - Style.space(16)
      spacing: Style.space(6)

      Item {
        width: parent.width
        visible: levels.sound.hasOutput
        implicitHeight: volume.implicitHeight
        QsLevel {
          id: volume
          home: root.home
          name: "volume"
          width: parent.width
          tail: levels.tail
          glyph: root.home.volumeGlyph
          muted: levels.sound.muted
          value: levels.sound.volume
          onMoved: function(value) { levels.sound.setVolume(value) }
          onMuteClicked: levels.sound.toggleMute()
        }
        QsIconButton {
          home: root.home
          navKey: "apps"
          visible: levels.tail > 0
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          size: Style.space(26)
          glyph: "\u{F0140}"
          glyphRotation: root.appsOpen ? 180 : 0
          tint: root.appsOpen ? root.home.fg : root.home.dim
          onClicked: root.appsOpen = !root.appsOpen
        }
      }

      Repeater {
        model: root.appsOpen ? levels.sound.apps : []
        delegate: Column {
          id: app
          required property var modelData
          readonly property var outputs: levels.sound.outputs
          readonly property var route: { levels.sound.pins; return levels.sound.routeOf(modelData) }
          readonly property bool open: root.routed === modelData.key && outputs.length > 1
          width: levels.width
          spacing: Style.space(4)

          Item {
            width: parent.width
            implicitHeight: level.implicitHeight
            QsLevel {
              id: level
              readonly property var nodes: levels.sound.nodesOf(app.modelData)
              // The program's own entry has the better name and icon.
              readonly property var entry: {
                for (var i = 0; i < app.modelData.icons.length; i++) {
                  var found = DesktopEntries.heuristicLookup(app.modelData.icons[i])
                  if (found) return found
                }
                return null
              }
              home: root.home
              name: app.modelData.key
              width: parent.width
              tail: levels.tail
              caption: entry && entry.name ? entry.name : app.modelData.name
              glyph: "\u{F0614}"
              picture: {
                var names = (entry && entry.icon ? [entry.icon] : []).concat(app.modelData.icons)
                for (var i = 0; i < names.length; i++) {
                  var path = Quickshell.iconPath(names[i], true)
                  if (path) return path
                }
                return ""
              }
              muted: nodes.length > 0 && nodes.every(function(node) { return node.audio && node.audio.muted })
              value: nodes.length > 0 && nodes[0].audio ? nodes[0].audio.volume : 0
              onMoved: function(value) { levels.sound.setAppVolume(app.modelData, value) }
              onMuteClicked: levels.sound.toggleAppMute(app.modelData)
            }
            // Where it plays: in the accent when it has an output of its own.
            QsIconButton {
              home: root.home
              navKey: "route:" + app.modelData.key
              visible: app.outputs.length > 1
              anchors.right: parent.right
              anchors.bottom: parent.bottom
              size: Style.space(26)
              glyph: root.home.soundGlyph(app.route ? app.route.kind : levels.sound.outputKind)
              tint: app.route ? root.home.accent : app.open ? root.home.fg : root.home.dim
              onClicked: root.routed = app.open ? "" : app.modelData.key
            }
          }

          Rectangle {
            visible: app.open
            width: parent.width
            implicitHeight: choices.implicitHeight + Style.space(8)
            radius: Style.space(10)
            color: Util.alpha(root.home.fg, 0.05)
            Column {
              id: choices
              x: Style.space(4)
              y: Style.space(4)
              width: parent.width - Style.space(8)
              Repeater {
                model: app.open ? [null].concat(app.outputs) : []
                delegate: QsRow {
                  required property var modelData
                  readonly property bool chosen: modelData ? !!app.route && app.route.id === modelData.id : !app.route
                  home: root.home
                  implicitHeight: Style.space(34)
                  navKey: "route:" + app.modelData.key + ":" + (modelData ? modelData.key : "main")
                  glyph: modelData ? root.home.soundGlyph(modelData.kind) : "\u{F04E1}"
                  title: modelData ? modelData.label : root.strings.t("sound.follow")
                  on: chosen
                  mark: chosen ? "\u{F012C}" : ""
                  onClicked: levels.sound.route(app.modelData, modelData)
                }
              }
            }
          }
        }
      }

      Repeater {
        model: root.store.light.rows
        delegate: QsLevel {
          required property var modelData
          home: root.home
          name: modelData.key
          width: levels.width
          tail: levels.tail
          mutes: false
          glyph: "\u{F05A8}"
          // One display needs no name; of two, each says which it is.
          caption: root.store.light.rows.length > 1 ? modelData.title || root.strings.t("light.builtIn") : ""
          value: (root.store.light.levels[modelData.name] || 0) / 100
          onMoved: function(value) { root.store.light.set(modelData.name, value * 100) }
        }
      }
    }
  }

  Grid {
    id: small
    width: parent.width
    columns: 4
    spacing: root.gap
    readonly property real cell: (width - root.gap * 3) / 4
    readonly property var toggles: root.store.toggles
    readonly property var sound: root.store.sound

    QsSmallTile {
      home: root.home; width: small.cell; name: "dnd"; visible: small.toggles.dndKnown
      glyph: "\u{F009B}"; label: root.strings.t("small.dnd"); on: small.toggles.dnd
      onClicked: small.toggles.toggleDnd()
    }
    QsSmallTile {
      home: root.home; width: small.cell; name: "night"; visible: small.toggles.has.hyprsunset
      glyph: "\u{F0594}"; label: root.strings.t("small.night"); on: small.toggles.night
      onClicked: small.toggles.toggleNight()
    }
    QsSmallTile {
      home: root.home; width: small.cell; name: "awake"
      glyph: small.toggles.awake ? "\u{F0176}" : "\u{F06CA}"; label: root.strings.t("small.awake"); on: small.toggles.awake
      onClicked: small.toggles.toggleAwake()
    }
    QsSmallTile {
      home: root.home; width: small.cell; name: "mic"; visible: small.sound.hasInput
      glyph: small.sound.inputMuted ? "\u{F036D}" : "\u{F036C}"; label: root.strings.t("small.mic"); on: small.sound.inputMuted
      onClicked: small.sound.toggleInputMute()
    }
    QsSmallTile {
      home: root.home; width: small.cell; name: "screenshot"; visible: small.toggles.has.omasnap
      glyph: "\u{F0E51}"; label: root.strings.t("small.screenshot")
      onClicked: root.home.capture("screenshot")
    }
    QsSmallTile {
      home: root.home; width: small.cell; name: "color"; visible: small.toggles.has.hyprpicker
      glyph: "\u{F020A}"; label: root.strings.t("small.color")
      onClicked: root.home.capture("color")
    }
    QsSmallTile {
      home: root.home; width: small.cell; name: "record"; visible: small.toggles.has.recorder
      glyph: small.toggles.recording ? "\u{F0667}" : "\u{F0EC3}"; on: small.toggles.recording
      label: root.strings.t(small.toggles.recording ? "small.stop" : "small.record")
      onClicked: root.home.capture("record")
    }
    QsSmallTile {
      home: root.home; width: small.cell; name: "text"; visible: small.toggles.has.tesseract
      glyph: "\u{F113D}"; label: root.strings.t("small.text")
      onClicked: root.home.capture("text")
    }
  }

  QsCard {
    home: root.home
    visible: root.store.drives.rows.length > 0
    Repeater {
      model: root.store.drives.rows
      delegate: Item {
        id: drive
        required property var modelData
        readonly property var drives: root.store.drives
        readonly property string busy: drives.busy[modelData.disk] || ""
        readonly property string problem: drives.problems[modelData.disk] || ""
        // A card that was let go but is still in its slot.
        readonly property bool loose: !modelData.usb && modelData.mounted.length === 0
        width: parent.width
        implicitHeight: Style.space(44)
        QsRow {
          home: root.home
          anchors.fill: parent
          anchors.rightMargin: eject.visible ? Style.space(36) : 0
          navKey: drive.modelData.key
          glyph: drive.modelData.usb ? "\u{F129E}" : "\u{F0479}"
          title: drive.modelData.name || root.strings.t("drive.unnamed")
          bad: drive.problem !== ""
          waiting: drive.busy !== ""
          detail: drive.busy ? root.strings.t(drive.busy === "eject" ? "drive.ejecting" : "drive.opening")
            : drive.problem ? root.strings.t("drive.problem." + drive.problem)
            : drive.modelData.locked ? root.strings.t("drive.locked") : root.home.bytes(drive.modelData.size)
          hint: root.strings.t(drive.modelData.locked ? "action.unlock" : "action.open")
          onClicked: drive.drives.open(drive.modelData)
        }
        QsIconButton {
          id: eject
          home: root.home
          navKey: "eject:" + drive.modelData.disk
          visible: !drive.loose
          enabled: drive.busy === ""
          anchors.right: parent.right
          anchors.rightMargin: Style.space(4)
          anchors.verticalCenter: parent.verticalCenter
          glyph: "\u{F01EA}"
          onClicked: drive.drives.eject(drive.modelData)
        }
      }
    }
  }

  Item {
    width: parent.width
    implicitHeight: Style.space(30)
    readonly property var power: root.store.power

    Text {
      id: footGlyph
      anchors.left: parent.left
      anchors.leftMargin: Style.space(6)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: parent.power.hasBattery ? root.home.batteryGlyph : "\u{F0150}"
      color: root.home.dim
      font.family: Style.font.family
      font.pixelSize: Style.font.icon
    }
    QsText {
      anchors.left: footGlyph.right
      anchors.leftMargin: Style.space(7)
      anchors.right: ways.left
      anchors.rightMargin: Style.space(8)
      anchors.verticalCenter: parent.verticalCenter
      text: parent.power.hasBattery
        ? root.strings.t(parent.power.charging ? "footer.charging" : "footer.battery").arg(Commons.I18n.formatNumber(parent.power.percent))
        : root.home.uptime(parent.power.uptime)
      color: root.home.dim
      font.pixelSize: Style.font.bodySmall
    }
    Row {
      id: ways
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(4)
      QsIconButton { home: root.home; navKey: "lock"; size: Style.space(30); glyph: "\u{F0341}"; onClicked: root.home.leave(["omarchy-system-lock"]) }
      QsIconButton { home: root.home; navKey: "setup"; size: Style.space(30); glyph: "\u{F08BB}"; onClicked: root.home.leave(["omarchy-menu", "summon", "setup"]) }
      QsIconButton { home: root.home; navKey: "system"; size: Style.space(30); glyph: "\u{F0425}"; onClicked: root.home.leave(["omarchy-menu", "summon", "system"]) }
    }
  }
}

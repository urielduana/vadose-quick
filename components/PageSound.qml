import QtQuick
import qs.Commons

QsPage {
  id: root
  readonly property var sound: home.store.sound
  title: home.strings.t("sound.title")
  stock: "omarchy.audio"

  component Devices: Repeater {
    id: devices
    property bool isOutput: true
    delegate: QsRow {
      required property var modelData
      home: root.home
      navKey: modelData.key
      glyph: root.home.soundGlyph(modelData.kind)
      title: modelData.label
      on: modelData.current
      mark: modelData.current ? "\u{F012C}" : ""
      hint: modelData.current ? "" : root.home.strings.t("action.use")
      onClicked: if (!modelData.current) root.sound.choose(modelData, devices.isOutput)
    }
  }

  QsCard {
    home: root.home
    heading: root.home.strings.t("sound.outputs")
    QsLevel {
      home: root.home
      name: "output"
      width: parent.width
      inset: Style.space(5)
      implicitHeight: Style.space(38)
      visible: root.sound.hasOutput
      glyph: root.home.volumeGlyph
      muted: root.sound.muted
      value: root.sound.volume
      onMoved: function(value) { root.sound.setVolume(value) }
      onMuteClicked: root.sound.toggleMute()
    }
    QsNote { home: root.home; visible: root.sound.outputs.length === 0; text: root.home.strings.t("sound.noOutput") }
    Devices { model: root.sound.outputs }
  }
  QsCard {
    home: root.home
    heading: root.home.strings.t("sound.inputs")
    QsLevel {
      home: root.home
      name: "input"
      width: parent.width
      inset: Style.space(5)
      implicitHeight: Style.space(38)
      visible: root.sound.hasInput
      glyph: root.sound.inputMuted ? "\u{F036D}" : "\u{F036C}"
      muted: root.sound.inputMuted
      value: root.sound.inputVolume
      onMoved: function(value) { root.sound.setInputVolume(value) }
      onMuteClicked: root.sound.toggleInputMute()
    }
    QsNote { home: root.home; visible: root.sound.inputs.length === 0; text: root.home.strings.t("sound.noInput") }
    Devices { model: root.sound.inputs; isOutput: false }
  }
}

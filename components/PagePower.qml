import QtQuick
import qs.Commons

QsPage {
  id: root
  readonly property var power: home.store.power
  title: home.strings.t("power.title")
  // Omarchy's own power panel only opens on machines with a battery.
  stock: power.hasBattery ? "omarchy.power" : ""

  QsCard {
    home: root.home
    QsNote { home: root.home; visible: root.power.profiles.length === 0; text: root.home.strings.t("power.none") }
    Repeater {
      model: root.power.profiles
      delegate: QsRow {
        required property string modelData
        home: root.home
        navKey: "profile:" + modelData
        glyph: root.home.profileGlyph(modelData)
        title: root.home.strings.t("power." + modelData)
        detail: root.home.strings.t("power." + modelData + ".note")
        on: root.power.profile === modelData
        mark: on ? "\u{F012C}" : ""
        hint: on ? "" : root.home.strings.t("action.use")
        onClicked: root.power.set(modelData)
      }
    }
  }
}

import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "components"

// The panel. The bar widget loads this and gives it `bar`, `anchorItem`,
// `hostWidget` and `settings`; its content is built on first open. It tells the
// store which page is looked at, and that nobody looks once it is closed.
Panel {
  id: root
  moduleName: "vadose.quick"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null

  function open() {
    if (root.opened) return
    var content = panel.ensureContent()
    if (content) content.reset()
    root.controller.show()
  }
  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  readonly property string identity: String(root)
  readonly property string page: !root.opened ? "" : panel.loadedContent && panel.loadedContent.page || "first"
  onPageChanged: QuickStore.want(identity, page)
  Component.onDestruction: QuickStore.want(identity, "")

  // Shown by the bar while a panel of another plugin has its place.
  readonly property bool othersOpen: !!bar && !!bar.activePopout && bar.activePopout.foreign === true
  onOthersOpenChanged: QuickStore.othersOpen = othersOpen

  Connections {
    target: QuickStore.drives
    enabled: root.opened
    function onOpened() { root.close() }
  }

  Commons.Translations { id: texts; directory: Qt.resolvedUrl("i18n") }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(380))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: QsContent {
      store: QuickStore
      strings: texts
      shown: root.opened
      onLeaveRequested: function(argv) {
        root.close()
        if (argv) QuickStore.start(argv)
      }
      onCaptureRequested: function(which) {
        root.close()
        QuickStore.toggles.capture(which)
      }
    }
  }
}

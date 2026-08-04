import QtQuick
import Quickshell

Scope {
    id: root
    required property Component sourceComponent
    property bool hasOpened: false
    property string pendingMethod: ""
    readonly property var item: overlayLoader.item
    readonly property bool opened: item ? item.opened : false

    function invoke(methodName) {
        pendingMethod = methodName
        overlayLoader.active = true
        dispatchPending()
    }
    function dispatchPending() {
        if (!overlayLoader.item || pendingMethod === "") return
        const methodName = pendingMethod
        pendingMethod = ""
        Qt.callLater(() => {
            if (overlayLoader.item && typeof overlayLoader.item[methodName] === "function")
                overlayLoader.item[methodName]()
        })
    }
    function open() { invoke("open") }
    function close() {
        if (overlayLoader.item) overlayLoader.item.close()
    }
    function toggle() {
        if (overlayLoader.item && overlayLoader.item.opened) close()
        else open()
    }

    LazyLoader {
        id: overlayLoader
        active: false
        component: root.sourceComponent
        onItemChanged: root.dispatchPending()
    }

    Connections {
        target: overlayLoader.item
        ignoreUnknownSignals: true
        function onOpenedChanged() {
            if (!overlayLoader.item) return
            if (overlayLoader.item.opened) root.hasOpened = true
            else if (root.hasOpened) {
                root.hasOpened = false
                Qt.callLater(() => overlayLoader.active = false)
            }
        }
    }
}

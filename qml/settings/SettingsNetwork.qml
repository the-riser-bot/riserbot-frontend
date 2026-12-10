import QtQuick
import RiserBot

// Settings > Network: current link, scan list, connect and forget (plan.md F9).
SettingsDetail {
    id: root
    title: qsTr("Network")
    icon: "wifi"

    readonly property bool offline: Settings.backendState === "offline"
    readonly property bool locked: offline || Network.scanning || Network.busy
    property string forgettingSsid: ""    // the busy row is being forgotten, not connected

    // result codes of ipc.schema.json network.result
    function errorText(code) {
        switch (code) {
        case "ok":          return ""
        case "auth_failed": return qsTr("Wrong password")
        case "not_found":   return qsTr("Network not found")
        case "dhcp_failed": return qsTr("Could not get an IP address")
        case "timeout":     return qsTr("Timed out")
        case "busy":        return qsTr("Another operation is in progress")
        case "unavailable": return qsTr("Wi-Fi is not available")
        default:            return qsTr("Operation failed")
        }
    }
    function rowSummary(net) {
        if (Network.busy && Network.busySsid === net.ssid && net.ssid !== forgettingSsid)
            return qsTr("Connecting…")
        if (Network.errorCode !== "" && Network.errorSsid === net.ssid)
            return errorText(Network.errorCode)
        if (net.security === "unsupported")
            return qsTr("Not supported")
        if (net.active)
            return qsTr("Connected")
        return net.saved ? qsTr("Saved") : ""
    }
    function askPassword(ssid) {
        root.wifiDialog.open(ssid, function (password) {
            root.forgettingSsid = ""
            Network.connectTo(ssid, password)
        })
    }
    function activate(net) {
        if (net.active || net.security === "unsupported")
            return
        if (net.saved || net.security === "open") {
            root.forgettingSsid = ""
            Network.connectTo(net.ssid)
        } else {
            askPassword(net.ssid)
        }
    }
    function confirmForget(net) {
        root.dialog.ask(qsTr("Forget %1?").arg(net.ssid),
                        net.active ? qsTr("RiserBot disconnects from this network immediately.")
                                   : qsTr("The saved password is removed."),
                        qsTr("Forget"), function () {
                            root.forgettingSsid = net.ssid
                            Network.forget(net.ssid)
                        })
    }
    function rescan() {
        if (!root.offline)
            Network.scan()
    }

    Component.onCompleted: rescan()

    // Objects that are not rows must not land in the rows column
    readonly property list<QtObject> watchers: [
        Connections {
            target: Network
            function onAuthFailed(ssid) { root.askPassword(ssid) }
        },
        Connections {
            target: Settings
            // Later: the signal arrives while the backend message is being applied, when commands are dropped
            function onBackendStateChanged() { Qt.callLater(root.rescan) }
        }
    ]

    SettingItem {
        width: parent.width
        icon: Network.wired ? "lan" : "wifi-" + Network.level
        title: qsTr("Current connection")
        valueText: Network.wired ? qsTr("Ethernet (LAN)")
                 : Network.connected ? Network.ssid + " · " + Network.signal + "%" : qsTr("Not connected")
        info: true
    }
    SettingItem {
        width: parent.width
        icon: "globe"
        title: qsTr("IP address")
        valueText: Network.ip || "—"
        info: true
    }

    Item {
        width: parent.width
        height: 44

        SettingHeader { anchors.verticalCenter: parent.verticalCenter; text: qsTr("Available networks") }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Network.scanning ? qsTr("Scanning…")
                    : Network.errorCode !== "" && Network.errorSsid === "" ? root.errorText(Network.errorCode) : ""
                color: Network.scanning ? Theme.inkSurfaceVariant : Theme.error
                font.pixelSize: Theme.bodyM
            }
            IconButton {
                icon: "restart"
                enabled: !root.locked
                opacity: enabled ? 1 : Theme.stateDisabled
                onClicked: root.rescan()
            }
        }
    }

    Repeater {
        model: Network.networks

        SettingItem {
            id: row
            required property var modelData
            width: parent ? parent.width : 0
            icon: "wifi-" + (modelData.signal >= 67 ? 3 : modelData.signal >= 34 ? 2 : 1)
            title: modelData.ssid
            summary: root.rowSummary(modelData)
            summaryColor: Network.errorCode !== "" && Network.errorSsid === modelData.ssid ? Theme.error
                                                                                          : Theme.inkSurfaceVariant
            clickable: !modelData.active && modelData.security !== "unsupported"
            enabled: !root.locked
            onClicked: root.activate(modelData)

            Icon {
                visible: row.modelData.security === "psk" && !row.modelData.saved
                anchors.verticalCenter: parent.verticalCenter
                name: "lock"
                size: 20
                color: Theme.inkSurfaceVariant
            }
            RbButton {
                visible: row.modelData.saved
                kind: "text"
                text: qsTr("Forget")
                onClicked: root.confirmForget(row.modelData)
            }
        }
    }
}

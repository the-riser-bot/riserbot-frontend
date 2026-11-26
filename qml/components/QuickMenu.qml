import QtQuick
import QtQuick.Layouts
import RiserBot

// PC power menu (power on, shut down, restart, sleep, log out, lock), opened from the power
// tile (PowerTile) on the home, PC and Apps pages. A centred M3 dialog over a dimmed scrim; rows are 52 px with a leading icon.
Item {
    id: root

    required property var dialog

    visible: opacity > 0
    opacity: 0
    Behavior on opacity { NumberAnimation { duration: Theme.durShort } }

    function open() { opacity = 1 }
    function close() { opacity = 0 }

    // Ask first unless the user turned the confirmation off (Settings > PC)
    function guarded(title, message, confirmText, action) {
        if (Settings.values["pc.confirmPower"])
            root.dialog.ask(title, message, confirmText, action)
        else
            action()
    }

    function run(id) {
        close()
        switch (id) {
        case "wake":     Pc.wake(); break
        case "lock":     Pc.lock(); break
        case "shutdown": guarded(qsTr("Shut down PC?"), qsTr("Unsaved work on the PC may be lost."),
                                 qsTr("Shut down"), function () { Pc.shutdown() }); break
        case "reboot":   guarded(qsTr("Restart PC?"), qsTr("Unsaved work on the PC may be lost."),
                                 qsTr("Restart"), function () { Pc.reboot() }); break
        case "sleep":    guarded(qsTr("Put PC to sleep?"),
                                 qsTr("The PC will go to sleep. You can wake it with Power on."),
                                 qsTr("Sleep"), function () { Pc.sleep() }); break
        case "logout":   guarded(qsTr("Log out of PC?"), qsTr("Unsaved work on the PC may be lost."),
                                 qsTr("Log out"), function () { Pc.logout() }); break
        }
    }

    DialogSurface {
        anchors.fill: parent
        surfaceWidth: 320
        onDismissed: root.close()

        Repeater {
            model: [
                { id: "wake",     icon: "wake",    label: qsTr("Power on") },
                { id: "shutdown", icon: "power",   label: qsTr("Shut down"), danger: true },
                { id: "reboot",   icon: "restart", label: qsTr("Restart") },
                { id: "sleep",    icon: "moon",    label: qsTr("Sleep") },
                { id: "logout",   icon: "logout",  label: qsTr("Log out") },
                { id: "lock",     icon: "lock",    label: qsTr("Lock") }
            ]

            Item {
                id: row
                required property var modelData
                readonly property bool usable: modelData.id === "wake" ? (!Pc.online && !Pc.waking) : Pc.online

                Layout.fillWidth: true
                Layout.preferredHeight: 52
                opacity: usable ? 1 : Theme.stateDisabled

                Rectangle {   // state layer
                    anchors.fill: parent
                    radius: Theme.shapeMd
                    color: Theme.inkSurface
                    opacity: ma.pressed ? Theme.statePressed : 0
                }
                Icon {
                    id: ic
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    name: row.modelData.icon
                    size: 24
                    color: row.modelData.danger ? Theme.error : Theme.inkSurfaceVariant
                }
                Text {
                    anchors.left: ic.right
                    anchors.leftMargin: 16
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.label
                    color: row.modelData.danger ? Theme.error : Theme.inkSurface
                    font.pixelSize: Theme.bodyL
                    elide: Text.ElideRight
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    enabled: row.usable
                    onClicked: root.run(row.modelData.id)
                }
            }
        }
    }
}

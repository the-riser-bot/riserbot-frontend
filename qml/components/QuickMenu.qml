import QtQuick
import RiserBot

// Dropdown from the top-bar menu button: power on, shut down, restart, log out, lock.
// M3 menu: 48 px rows, leading icon, state layer on press.
Item {
    id: root

    required property var dialog
    readonly property bool opened: opacity > 0.5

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
        case "logout":   guarded(qsTr("Log out of PC?"), qsTr("Unsaved work on the PC may be lost."),
                                 qsTr("Log out"), function () { Pc.logout() }); break
        }
    }

    // click outside closes
    MouseArea { anchors.fill: parent; onClicked: root.close() }

    Rectangle {
        x: 10
        y: Theme.statusBarH + 4
        width: 252
        height: col.implicitHeight + 16
        radius: Theme.shapeMd
        color: Theme.surfaceContainerHigh
        border.width: 1
        border.color: Theme.outlineVariant

        MouseArea { anchors.fill: parent }   // keep taps on the menu from closing it

        Column {
            id: col
            x: 0
            y: 8
            width: parent.width

            Repeater {
                model: [
                    { id: "wake",     icon: "wake",    label: qsTr("Power on") },
                    { id: "shutdown", icon: "power",   label: qsTr("Shut down"), danger: true },
                    { id: "reboot",   icon: "restart", label: qsTr("Restart") },
                    { id: "logout",   icon: "logout",  label: qsTr("Log out") },
                    { id: "lock",     icon: "lock",    label: qsTr("Lock") }
                ]

                Item {
                    id: row
                    required property var modelData
                    readonly property bool usable: modelData.id === "wake" ? (!Pc.online && !Pc.waking) : Pc.online

                    width: col.width
                    height: 48
                    opacity: usable ? 1 : Theme.stateDisabled

                    Rectangle {   // state layer
                        anchors.fill: parent
                        color: Theme.inkSurface
                        opacity: ma.pressed ? Theme.statePressed : 0
                    }
                    Icon {
                        id: ic
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        name: row.modelData.icon
                        size: 22
                        color: row.modelData.danger ? Theme.error : Theme.inkSurfaceVariant
                    }
                    Text {
                        anchors.left: ic.right
                        anchors.leftMargin: 14
                        anchors.right: parent.right
                        anchors.rightMargin: 16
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
}

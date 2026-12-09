import QtQuick
import QtQuick.Layouts
import RiserBot

Item {
    id: root

    signal openQuickMenu()

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: Theme.insetTop
        anchors.bottomMargin: Theme.insetBottom
        spacing: Theme.gap

        // ---- status (3) over PC info (2) ----
        ColumnLayout {
            id: leftCol
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 2
            spacing: Theme.gap

            Card {
                Layout.fillWidth: true
                Layout.preferredHeight: (leftCol.height - Theme.gap) * 3 / 5
                title: qsTr("Status")
                fillColor: "transparent"
                titleColor: Pc.online ? Theme.primary : Theme.inkSurfaceVariant

                headerContent: [
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Pc.waking ? qsTr("Waking…") : Pc.online ? qsTr("Online") : qsTr("Offline")
                        color: Pc.online ? Theme.primary : Theme.inkSurfaceVariant
                        font.pixelSize: Theme.labelM
                    }
                ]

                PcDial {
                    anchors.fill: parent
                    visible: Pc.online
                    detailed: true
                }

                Text {
                    visible: !Pc.online
                    anchors.centerIn: parent
                    text: Pc.waking ? qsTr("Waking up the PC…") : qsTr("PC is off")
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.bodyL
                }
            }

            PcInfoCard {
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
        }

        // ---- controls ----
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: 3
            title: qsTr("Controls")

            ColumnLayout {
                anchors.fill: parent
                spacing: 2

                PcLevelSliders { Layout.fillWidth: true }

                // macros and the power tile fill the space under the sliders, two per row
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: 6
                    columns: 2
                    rowSpacing: 0
                    columnSpacing: 0

                    Repeater {
                        model: Pc.macros
                        TileButton {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: 1
                            enabled: Pc.online
                            // mute is a toggle: label and icon show the action the press will do
                            icon: modelData.id === "mute" ? (Pc.muted ? "volume" : "mute")
                                : modelData.id === "lock" ? "lock" : "camera"
                            // built-in macros are translated here by id; unknown ones show the agent's name
                            label: modelData.id === "mute" ? (Pc.muted ? qsTr("Unmute") : qsTr("Mute"))
                                 : modelData.id === "screenshot" ? qsTr("Screenshot")
                                 : modelData.id === "lock" ? qsTr("Lock")
                                 : modelData.name
                            onClicked: Pc.runMacro(modelData.id)
                        }
                    }

                    PowerTile {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 1
                        onClicked: root.openQuickMenu()
                    }
                }
            }
        }
    }
}

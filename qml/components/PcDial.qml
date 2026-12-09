import QtQuick
import QtQuick.Layouts
import RiserBot

// PC status as a four-part dial (shared by the home card and the PC page): CPU top left, RAM top right,
// GPU bottom left, network speeds bottom right, with the CPU temperature in the middle circle.
// `detailed` adds a detail line under each value (GPU temperature, memory in use) and larger digits.
Item {
    id: root

    property bool detailed: false

    // One quarter of the dial: label and usage percentage on a tinted block (orange from 86%).
    component Quarter: Rectangle {
        id: quarter

        property string label: ""
        property real value: 0            // 0..100
        property string subText: ""
        property bool large: false
        property color tint: Theme.primaryContainer
        readonly property bool hot: value >= 86

        radius: Theme.shapeSm
        color: hot ? Qt.alpha(Theme.orange, 0.3) : tint

        Column {
            anchors.centerIn: parent
            width: parent.width - 36          // keeps clear of the centre circle
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: quarter.label
                color: quarter.hot ? Theme.orange : Theme.inkSurfaceVariant
                font.pixelSize: Theme.labelM
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Math.round(quarter.value) + "%"
                color: quarter.hot ? Theme.orange : Theme.inkSurface
                font.pixelSize: quarter.large ? Theme.headlineS + 4 : Theme.titleL
            }
            Text {
                visible: quarter.large            // the line is always reserved, so values in a row line up
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: quarter.subText !== "" ? quarter.subText : " "
                color: Theme.inkSurfaceVariant
                font.pixelSize: Theme.labelM
                elide: Text.ElideRight
            }
        }
    }

    // Four equal cells (explicit sizes, so a taller text in one cell cannot make its row taller).
    readonly property real cellW: (width - 3) / 2
    readonly property real cellH: (height - 3) / 2

    Grid {
        anchors.fill: parent
        columns: 2
        spacing: 3

        Quarter {
            width: root.cellW; height: root.cellH
            label: qsTr("CPU"); value: Pc.cpu; tint: Theme.primaryContainer; large: root.detailed
            subText: root.detailed && Pc.cpuMHz > 0 ? qsTr("%1 MHz").arg(Pc.cpuMHz) : ""
        }
        Quarter {
            width: root.cellW; height: root.cellH
            label: qsTr("RAM"); value: Pc.ram; tint: Theme.secondaryContainer; large: root.detailed
            subText: root.detailed ? qsTr("%1 GB").arg(Pc.ramUsedGB.toFixed(1)) : ""
        }
        Quarter {
            width: root.cellW; height: root.cellH
            label: qsTr("GPU"); value: Pc.gpu; tint: Qt.alpha(Theme.tertiary, 0.3); large: root.detailed
            subText: root.detailed ? (Pc.gpuTemp < 0 ? "--" : qsTr("%1°C").arg(Pc.gpuTemp)) : ""
        }
        Rectangle {   // network: download and upload speed
            width: root.cellW
            height: root.cellH
            radius: Theme.shapeSm
            color: Theme.surfaceContainerHigh

            Column {
                anchors.centerIn: parent
                spacing: root.detailed ? 8 : 2

                Text {
                    visible: root.detailed          // the home card shows the speeds without a title
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("LAN")
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.labelM
                }

                Repeater {
                    model: [
                        { icon: "arrow-down", tint: Theme.primary, speed: Pc.netDownMBs },
                        { icon: "arrow-up", tint: Theme.tertiary, speed: Pc.netUpMBs }
                    ]

                    Row {
                        required property var modelData
                        spacing: 4

                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: parent.modelData.icon
                            size: root.detailed ? 18 : 14
                            color: parent.modelData.tint
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: qsTr("%1 MB/s").arg(parent.modelData.speed.toFixed(1))
                            color: Theme.inkSurface
                            font.pixelSize: root.detailed ? Theme.bodyL : Theme.labelL
                        }
                    }
                }
            }
        }
    }
    Rectangle {   // centre: CPU temperature
        anchors.centerIn: parent
        width: root.detailed ? 54 : 46
        height: width
        radius: width / 2
        color: Theme.cardFill
        border.width: 2
        border.color: Theme.primary

        Text {
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: (Pc.cpuTemp < 0) ? "--" : qsTr("%1°C").arg(Pc.cpuTemp)
            color: Theme.inkSurface
            font.pixelSize: root.detailed ? Theme.bodyL : Theme.bodyM
        }
    }
}

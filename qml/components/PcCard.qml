import QtQuick
import QtQuick.Layouts
import RiserBot

// Home card, top right: three pages (calendar, PC status, PC controls). Swipe up/down inside the
// card to change page (loops); the dots on its right edge show and jump. Tapping the card opens
// the calendar screen or the PC page, depending on the page shown.
Card {
    id: root

    signal openCalendar()
    signal openPc()
    property alias startPage: pager.currentIndex

    readonly property int pageCalendar: 0
    readonly property bool showsPc: pager.currentIndex !== pageCalendar

    title: [qsTr("Calendar"), qsTr("PC status"), qsTr("PC controls")][pager.currentIndex] || ""
    titleColor: showsPc && Pc.online ? Theme.primary : Theme.inkSurfaceVariant
    clickable: true
    onClicked: showsPc ? openPc() : openCalendar()
    held: pager.pressed

    headerContent: [
        Text {
            visible: root.showsPc
            anchors.verticalCenter: parent.verticalCenter
            text: Pc.waking ? qsTr("Waking…") : Pc.online ? qsTr("Online") : qsTr("Offline")
            color: Pc.online ? Theme.primary : Theme.inkSurfaceVariant
            font.pixelSize: Theme.labelM
        }
    ]

    LoopPages {
        id: pager
        anchors.fill: parent
        anchors.rightMargin: 8
        tappable: true
        onTapped: root.clicked()

        // LoopPages sets each page's geometry and visibility, so pages are plain wrappers.
        Item {
            CalendarGlance { anchors.fill: parent }
        }
        Item {
            ColumnLayout {
                anchors.fill: parent
                visible: Pc.online
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 4

                    SpeedGauge {
                        Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                        label: qsTr("CPU")
                        value: Pc.cpu
                        subText: qsTr("%1°C").arg(Pc.cpuTemp)
                    }
                    SpeedGauge {
                        Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                        label: qsTr("GPU")
                        value: Pc.gpu
                        subText: qsTr("%1°C").arg(Pc.gpuTemp)
                        color: Theme.tertiary
                    }
                    SpeedGauge {
                        Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
                        label: qsTr("RAM")
                        value: Pc.ram
                        subText: Pc.ramText
                    }
                }
                NetSpeed { Layout.fillWidth: true }
            }
            PcOffline { anchors.centerIn: parent; visible: !Pc.online }
        }
        Item {
            PcLevelSliders {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: Pc.online
            }
            PcOffline { anchors.centerIn: parent; visible: !Pc.online }
        }
    }

    PageDots {
        anchors.right: parent.right
        anchors.rightMargin: -Theme.pad + 2     // in the card's right margin
        anchors.verticalCenter: parent.verticalCenter
        width: 12
        count: pager.count
        currentIndex: pager.currentIndex
        onActivated: index => pager.go(index)
    }
}

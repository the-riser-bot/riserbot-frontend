import QtQuick
import QtQuick.Layouts
import RiserBot

// Calendar reminder as a popup layer over whatever page is showing.
// Appears when the next event starts within `calendar.remind` minutes.
Item {
    id: root

    // Provided by Main.qml: jump to the Calendar page
    signal openCalendar()

    readonly property var ev: Calendar.nextEvent(Clock.now)
    readonly property int remindMin: Settings.values["calendar.remind"]
    property real dismissedStart: -1

    readonly property real untilMs: ev.valid === true ? ev.startMs - Clock.now : -1
    readonly property bool due: remindMin > 0 && untilMs > 0 && untilMs <= remindMin * 60000
                                && dismissedStart !== ev.startMs

    function countdown() {
        const mins = Math.max(1, Math.ceil(untilMs / 60000))
        return qsTr("in %1 min").arg(mins)
    }

    visible: opacity > 0
    opacity: due ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 140 } }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.7
        MouseArea { anchors.fill: parent }      // modal: swallow touches
    }

    Card {
        id: card
        width: 470
        height: col.implicitHeight + 38 + 26
        anchors.centerIn: parent
        title: qsTr("Calendar reminder")
        scale: root.due ? 1 : 0.94
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        RowLayout {
            id: col
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 6
            spacing: 16

            Box {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                fillColor: Theme.accent

                Icon { anchors.centerIn: parent; name: "bell"; size: 34; color: Theme.accentInk }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: root.ev.valid === true ? root.ev.title : ""
                    color: Theme.text
                    font.pixelSize: Theme.fontLg - 2
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: root.ev.valid !== true ? ""
                        : root.ev.allDay ? qsTr("All day")
                        : LocaleManager.timeText(root.ev.startMs) + " – " + LocaleManager.timeText(root.ev.endMs)
                    color: Theme.textDim
                    font.pixelSize: Theme.fontMd - 2
                }
                Row {
                    spacing: 8
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "clock"; size: 20; color: Theme.accent }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.due ? root.countdown() : ""
                        color: Theme.accent
                        font.pixelSize: Theme.fontMd + 1
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 10
                    spacing: 8

                    RbButton {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        text: qsTr("Dismiss")
                        onClicked: root.dismissedStart = root.ev.startMs
                    }
                    RbButton {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        kind: "primary"
                        icon: "calendar"
                        text: qsTr("Open calendar")
                        onClicked: {
                            root.dismissedStart = root.ev.startMs
                            root.openCalendar()
                        }
                    }
                }
            }
        }
    }
}

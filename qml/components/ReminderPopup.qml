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
    Behavior on opacity { NumberAnimation { duration: Theme.durMedium } }

    DialogSurface {
        anchors.fill: parent
        surfaceWidth: 470
        title: qsTr("Calendar reminder")
        dismissable: false                      // modal: only the buttons close it
        surfaceScale: root.due ? 1 : 0.94
        Behavior on surfaceScale { NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.easeStandard } }

        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            Rectangle {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                radius: Theme.shapeLg
                color: Theme.primaryContainer

                Icon { anchors.centerIn: parent; name: "bell"; size: 34; color: Theme.inkPrimaryContainer }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: root.ev.valid === true ? root.ev.title : ""
                    color: Theme.inkSurface
                    font.pixelSize: Theme.titleL
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: root.ev.valid !== true ? ""
                        : root.ev.allDay ? qsTr("All day")
                        : LocaleManager.timeText(root.ev.startMs) + " – " + LocaleManager.timeText(root.ev.endMs)
                    color: Theme.inkSurfaceVariant
                    font.pixelSize: Theme.bodyM
                }
                Row {
                    spacing: 8
                    Icon { anchors.verticalCenter: parent.verticalCenter; name: "clock"; size: 20; color: Theme.primary }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.due ? root.countdown() : ""
                        color: Theme.primary
                        font.pixelSize: Theme.bodyL
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 8
            spacing: 8

            Item { Layout.fillWidth: true }
            RbButton {
                kind: "text"
                text: qsTr("Dismiss")
                onClicked: root.dismissedStart = root.ev.startMs
            }
            RbButton {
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

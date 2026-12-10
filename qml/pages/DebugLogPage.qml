import QtQuick
import QtQuick.Layouts
import RiserBot

// Debug log: every Qt message of this run (qDebug / qInfo / qWarning, QML console.log) and every JSON line
// exchanged with riserbotd (→ sent, ← received), newest at the bottom. The title bar filters (All / IPC / Other)
// and clears. Follows the newest line until the user scrolls up.
Item {
    id: root

    // App-screen contract (see ScreenStack)
    property int topInset: Theme.gap
    readonly property string screenTitle: qsTr("Debug log")
    readonly property string screenIcon: "note"
    readonly property Component screenActions: Row {
        spacing: 4

        Repeater {
            model: [
                { label: qsTr("All"), value: DebugLog.All },
                { label: "IPC", value: DebugLog.Ipc },
                { label: qsTr("Other"), value: DebugLog.Other }
            ]
            RbButton {
                required property var modelData
                height: 32
                text: modelData.label
                kind: DebugLog.filter === modelData.value ? "primary" : "text"
                onClicked: DebugLog.filter = modelData.value
            }
        }
        RbButton {
            height: 32
            text: qsTr("Clear")
            kind: "text"
            onClicked: DebugLog.clear()
        }
    }

    function levelColor(level) {
        switch (level) {
        case DebugLog.Error:   return Theme.error
        case DebugLog.Warning: return Theme.orange
        case DebugLog.Info:    return Theme.primary
        default:               return Theme.inkSurfaceVariant
        }
    }

    Card {
        anchors.fill: parent
        anchors.margins: Theme.gap
        anchors.topMargin: root.topInset
        anchors.bottomMargin: Theme.insetBottom
        title: qsTr("%1 lines").arg(list.count)

        ListView {
            id: list
            anchors.fill: parent
            clip: true
            model: DebugLog.view
            boundsBehavior: Flickable.StopAtBounds
            // Stay on the newest line, unless the user has scrolled away from the end
            property bool follow: true
            onCountChanged: if (follow) Qt.callLater(positionViewAtEnd)
            onMovementEnded: follow = atYEnd
            onFlickEnded: follow = atYEnd
            Connections {
                target: DebugLog
                function onFilterChanged() {   // another filter: start at its newest line
                    list.follow = true
                    Qt.callLater(list.positionViewAtEnd)
                }
            }

            delegate: Item {
                id: row
                required property int level
                required property string time
                required property string text     // the message; this Item has no `text` of its own
                width: ListView.view.width
                height: label.implicitHeight + 2

                Text {
                    id: label
                    width: parent.width
                    y: 1
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    color: root.levelColor(row.level)
                    font.pixelSize: Theme.labelM
                    font.family: "monospace"
                    text: row.time + "  " + row.text
                }
            }
        }
    }
}

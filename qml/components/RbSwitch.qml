import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import RiserBot

// M3 switch (52x32 track, 16 -> 24 px thumb). `checked` is owned by the caller: a click only
// emits toggled(); if the caller does not change `checked`, the switch snaps back.
Item {
    id: root

    property bool checked: false
    signal toggled(bool checked)

    implicitWidth: 64
    implicitHeight: Theme.touchMin
    opacity: enabled ? 1 : Theme.stateDisabled

    Switch {
        id: sw
        anchors.centerIn: parent
        enabled: root.enabled
        padding: 0
        implicitWidth: 52
        implicitHeight: 32
        checked: root.checked
        Material.elevation: 0

        // Qt flips `checked` itself on click, which breaks the binding: re-bind after reporting.
        onToggled: {
            root.toggled(checked)
            checked = Qt.binding(() => root.checked)
        }

        contentItem: Item {}
        indicator: Item {
            x: 0
            y: 0
            width: sw.width
            height: sw.height

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: sw.checked ? Theme.primary : Theme.surfaceContainerHighest
                border.width: sw.checked ? 0 : 2
                border.color: Theme.outline
                Behavior on color { ColorAnimation { duration: Theme.durShort } }
            }
            Rectangle {
                readonly property real d: sw.pressed ? 28 : (sw.checked ? 24 : 16)
                width: d
                height: d
                radius: d / 2
                anchors.verticalCenter: parent.verticalCenter
                x: sw.checked ? parent.width - width - 4 : (parent.height - 16) / 2 + (16 - width) / 2
                color: sw.checked ? Theme.inkPrimary : Theme.outline
                Behavior on x { NumberAnimation { duration: Theme.durShort } }
                Behavior on width { NumberAnimation { duration: Theme.durShort } }
                Behavior on height { NumberAnimation { duration: Theme.durShort } }
            }
        }
    }
}

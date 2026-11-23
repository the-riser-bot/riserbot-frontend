import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import RiserBot

// M3 button. Root stays an Item (Button.icon is a grouped property and would clash with `icon`).
// kind: primary (filled) | secondary (tonal, default) | warn (filled, orange) | danger (filled, error)
//       | text (no container, for dialogs). The Material Button supplies press / focus behaviour;
// the container is drawn here from Theme roles (no elevation layer, cheap on the Pi).
Item {
    id: root

    property string text: ""
    property string icon: ""
    property string kind: "secondary"
    signal clicked()

    readonly property color fillColor: kind === "primary" ? Theme.primary
                                     : kind === "danger" ? Theme.error
                                     : kind === "warn" ? Theme.warn
                                     : kind === "text" ? "transparent"
                                     : Theme.secondaryContainer
    readonly property color fg: kind === "primary" ? Theme.inkPrimary
                              : kind === "danger" ? Theme.inkError
                              : kind === "warn" ? Theme.inkWarn
                              : kind === "text" ? Theme.primary
                              : Theme.inkSecondaryContainer

    implicitWidth: Math.max(content.implicitWidth + 40, 72)
    implicitHeight: Theme.touchMin
    opacity: enabled ? 1 : Theme.stateDisabled

    Button {
        id: btn
        anchors.fill: parent
        enabled: root.enabled
        padding: 0
        topInset: 0
        bottomInset: 0
        Material.elevation: 0
        onClicked: root.clicked()

        background: Rectangle {
            radius: Math.min(height / 2, Theme.shapeXl)
            color: root.fillColor
            Rectangle {   // state layer
                anchors.fill: parent
                radius: parent.radius
                color: root.fg
                opacity: btn.pressed ? Theme.statePressed : 0
            }
        }

        contentItem: Item {
            Row {
                id: content
                anchors.centerIn: parent
                spacing: 8

                Icon {
                    visible: root.icon !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    name: root.icon
                    size: 18
                    color: root.fg
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, root.width - 30 - (root.icon !== "" ? 26 : 0))
                    text: root.text
                    color: root.fg
                    font.pixelSize: Theme.labelL + 1
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
            }
        }
    }
}

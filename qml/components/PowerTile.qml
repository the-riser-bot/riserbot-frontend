import QtQuick
import RiserBot

// Launcher-style tile that opens the PC power menu (QuickMenu). It stays enabled while the PC
// is off, because the menu is also how the PC is powered on.
TileButton {
    icon: "power"
    label: qsTr("Power")
}

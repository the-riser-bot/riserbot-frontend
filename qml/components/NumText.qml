import QtQuick
import RiserBot

// Text in the number face (Monobloco). The font sits low in its line box, so it is
// lifted with bottom padding to look vertically centred.
Text {
    font.family: Theme.numFont
    bottomPadding: Math.round(font.pixelSize * 0.16)
}

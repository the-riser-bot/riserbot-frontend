import QtQuick
import RiserBot

// Weather condition code -> monochrome SVG
Icon {
    id: root

    property string code: "cloudy"

    readonly property var names: ({
        clear: "sun", partly: "partly", cloudy: "cloud",
        rain: "rain", storm: "storm", snow: "snow", fog: "fog"
    })

    name: names[code] !== undefined ? names[code] : "cloud"
}

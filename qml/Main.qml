import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import RiserBot

Window {
    id: win

    // Set from the command line (see main.cpp)
    property int startPage: 0
    property int startSection: -1
    property int startDialog: 0           // dev: 1 = picker, 2 = confirm, 3 = quick menu
    property bool fullscreen: false

    readonly property real designW: 800
    readonly property real designH: 480
    readonly property int settingsIndex: 6

    // Open a page; for Settings optionally jump straight into a category.
    function goTo(page, section) {
        pages.currentIndex = page
        if (page === settingsIndex && section >= 0) {
            settingsPage.reset()
            settingsPage.openSection(section)
        }
    }

    // Real panel size 800x480; the 800x480 stage inside maps 1:1 (other sizes scale to fit)
    width: 800
    height: 480
    minimumWidth: 400
    minimumHeight: 240
    visible: true
    visibility: fullscreen ? Window.FullScreen : Window.Windowed
    color: Theme.bg
    title: "RiserBot"

    // Everything lives on an 800x480 stage that is scaled to fit and centred.
    Item {
        id: stage
        width: win.designW
        height: win.designH
        anchors.centerIn: parent
        scale: Math.min(win.width / win.designW, win.height / win.designH)
        clip: true

        Rectangle {
            anchors.fill: parent
            color: Theme.bg
        }
        BackgroundCollage { anchors.fill: parent }

        // ---- top bar: quick menu | clock | PC light ----
        Item {
            id: topBar
            height: Theme.topBarH
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top

            Stripes {
                anchors.right: parent.right
                anchors.top: parent.top
                width: 300
                height: parent.height - 2
                color: Theme.accent
                opacity: 0.07
                step: 10
            }

            // quick action menu button (left)
            Item {
                id: menuBtn
                width: 58
                height: 36
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                scale: menuMa.pressed ? 0.94 : 1

                Box {
                    anchors.fill: parent
                    fillColor: quickMenu.opened ? Theme.accent : Theme.panelHi
                    strokeColor: Theme.line
                    strokeWidth: quickMenu.opened ? 0 : 2
                }
                Icon {
                    anchors.centerIn: parent
                    name: "menu"
                    size: 22
                    color: quickMenu.opened ? Theme.accentInk : Theme.accent
                }
                MouseArea {
                    id: menuMa
                    anchors.fill: parent
                    onClicked: quickMenu.opened ? quickMenu.close() : quickMenu.open()
                }
            }

            // clock, dead centre
            NumText {
                id: clockText
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                text: LocaleManager.timeText(Clock.now)
                color: Theme.text
                font.pixelSize: 32
            }
            Box {
                anchors.left: clockText.right
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: dateText.implicitWidth + 24
                height: 24
                fillColor: Theme.panelHi
                strokeColor: Theme.line
                strokeWidth: 2

                Text {
                    id: dateText
                    anchors.centerIn: parent
                    text: { LocaleManager.locale; return LocaleManager.dateText(Clock.now) }
                    color: Theme.text
                    font.pixelSize: Theme.fontSm
                }
            }

            // Status chip: Wi-Fi + PC in one frame. Lit (accent) = PC online,
            // blinking monitor = waking, dark = PC off.
            Item {
                id: statusChip
                readonly property bool lit: Pc.online

                width: 92
                height: 36
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter

                Box {
                    // glow
                    anchors.centerIn: parent
                    width: parent.width + 10
                    height: parent.height + 8
                    fillColor: Theme.accent
                    opacity: statusChip.lit ? 0.22 : 0
                }
                Box {
                    anchors.fill: parent
                    fillColor: statusChip.lit ? Theme.accent : Theme.panelHi
                    strokeColor: Theme.line
                    strokeWidth: statusChip.lit ? 0 : 2
                }

                // both icons share one centre line
                Item {
                    id: wifiBox
                    width: parent.width / 2
                    height: parent.height
                    anchors.left: parent.left

                    Icon {
                        anchors.centerIn: parent
                        name: Network.wired ? "lan" : "wifi-" + Network.level
                        size: 24
                        color: statusChip.lit ? Theme.accentInk
                             : Network.wired ? Theme.accent
                             : Network.level === 0 ? Theme.textDim
                             : Network.level === 1 ? Theme.orange : Theme.accent
                        opacity: statusChip.lit && Network.level === 0 ? 0.5 : 1
                    }
                    MouseArea { anchors.fill: parent; onClicked: win.goTo(win.settingsIndex, 5) }   // Settings > System
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: 18
                    color: statusChip.lit ? Theme.accentInk : Theme.line
                    opacity: 0.35
                }
                Item {
                    id: pcBox
                    width: parent.width / 2
                    height: parent.height
                    anchors.right: parent.right

                    Icon {
                        id: pcIcon
                        anchors.centerIn: parent
                        name: "monitor"
                        size: 24
                        color: statusChip.lit ? Theme.accentInk : Theme.textDim

                        SequentialAnimation on opacity {
                            running: Pc.waking
                            loops: Animation.Infinite
                            onRunningChanged: if (!running) pcIcon.opacity = 1
                            NumberAnimation { to: 0.25; duration: 450 }
                            NumberAnimation { to: 1; duration: 450 }
                        }
                    }
                    MouseArea { anchors.fill: parent; onClicked: win.goTo(2, -1) }   // PC page
                }
            }

            // underline: short accent slab + grey rule
            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 2; color: Theme.line }
            Rectangle { anchors.left: parent.left; anchors.bottom: parent.bottom; width: 96; height: 2; color: Theme.accent }
        }

        // ---- pages ----
        // Swipe is off: horizontal drags conflict with the sliders.
        SwipeView {
            id: pages
            interactive: false
            currentIndex: win.startPage
            anchors.top: topBar.bottom
            anchors.bottom: nav.top
            anchors.left: parent.left
            anchors.right: parent.right
            clip: true

            onCurrentIndexChanged: if (currentIndex !== win.settingsIndex) settingsPage.reset()

            HomePage { onNavigate: (page, section) => win.goTo(page, section) }
            WeatherPage {}
            PcPage { dialog: confirm }
            AppsPage {}
            CalendarPage {}
            ModulesPage {}
            SettingsPage {
                id: settingsPage
                dialog: confirm
                picker: picker
                startSection: win.startSection
            }
        }

        // ---- bottom tabs ----
        Item {
            id: nav
            height: Theme.navH
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom

            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; height: 2; color: Theme.line }
            Rectangle { anchors.right: parent.right; anchors.top: parent.top; width: 96; height: 2; color: Theme.accent }

            Row {
                id: tabRow
                anchors.fill: parent
                anchors.margins: 8
                anchors.topMargin: 10
                spacing: 6

                readonly property real tabW: (width - 6 * spacing) / 7

                Repeater {
                    model: ["home", "partly", "monitor", "apps", "calendar", "module", "gear"]

                    NavTab {
                        required property string modelData
                        required property int index
                        width: tabRow.tabW
                        height: tabRow.height
                        icon: modelData
                        active: pages.currentIndex === index
                        onClicked: pages.currentIndex = index
                    }
                }
            }
        }

        // ---- overlays ----
        ReminderPopup {
            anchors.fill: parent
            z: 90
            onOpenCalendar: win.goTo(4, -1)
        }
        QuickMenu {
            id: quickMenu
            anchors.fill: parent
            dialog: confirm
            z: 95
        }
        PickerDialog {
            id: picker
            anchors.fill: parent
            z: 100
        }
        ConfirmDialog {
            id: confirm
            anchors.fill: parent
            z: 110
        }
    }

    Component.onCompleted: {
        if (startDialog === 1)
            picker.pick(qsTr("Update interval"), [5, 15, 30, 60].map(v => ({ label: v + " " + qsTr("min"), value: v })), 15, function () {})
        else if (startDialog === 2)
            confirm.ask(qsTr("Shut down PC?"), qsTr("Unsaved work on the PC may be lost."), qsTr("Shut down"), function () {})
        else if (startDialog === 3)
            quickMenu.open()
    }

    // ---- dev shortcuts (mock backend only) ----
    Shortcut { sequence: "F11"; onActivated: win.visibility = win.visibility === Window.FullScreen ? Window.Windowed : Window.FullScreen }
    Shortcut { sequence: "Escape"; onActivated: win.visibility = Window.Windowed }
    Shortcut { sequence: "Ctrl+L"; onActivated: LocaleManager.locale = LocaleManager.locale === "en" ? "zh_TW" : "en" }
    Shortcut { sequence: "Ctrl+O"; onActivated: Dev.toggleOnline() }
    Shortcut { sequence: "Ctrl+N"; onActivated: Dev.toggleNetwork() }
    Shortcut { sequence: "Ctrl+M"; onActivated: Dev.toggleModule() }
    Shortcut { sequence: "Ctrl+E"; onActivated: Dev.toggleWired() }
}

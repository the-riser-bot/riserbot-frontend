import QtQuick
import QtTest
import "../qml/components"

// 頂端下滑面板：只有從上緣往下滑才打開；點擊與左右滑照常傳給底下的元件。
Item {
    id: stage
    width: 400
    height: 400

    property int clicks: 0

    MouseArea { width: 80; height: 40; onClicked: stage.clicks++ }   // 像返回箭頭：在手勢區裡

    PullDownSheet {
        id: sheet
        anchors.fill: parent
        Rectangle { width: parent.width; implicitHeight: 150 }
    }

    TestCase {
        name: "PullDownSheet"
        when: windowShown

        function init() {
            sheet.gestureEnabled = true
            sheet.close()
            wait(350)
            stage.clicks = 0
        }
        function test_dragDownFromTopOpens() {
            mouseDrag(stage, 200, 5, 0, 120)
            tryCompare(sheet, "opened", true)
        }
        function test_shortDragDoesNotOpen() {
            mouseDrag(stage, 200, 5, 0, 25)
            wait(350)
            compare(sheet.opened, false)
        }
        function test_dragFromMiddleDoesNotOpen() {
            mouseDrag(stage, 200, 150, 0, 120)
            wait(350)
            compare(sheet.opened, false)
        }
        function test_horizontalDragDoesNotOpen() {
            mouseDrag(stage, 100, 5, 200, 0)
            wait(350)
            compare(sheet.opened, false)
        }
        function test_tapInEdgeReachesButtonBelow() {
            mouseClick(stage, 40, 10)
            compare(stage.clicks, 1)
            compare(sheet.opened, false)
        }
        function test_disabledGestureDoesNotOpen() {
            sheet.gestureEnabled = false
            mouseDrag(stage, 200, 5, 0, 120)
            wait(350)
            compare(sheet.opened, false)
        }
        function test_tapOutsideCloses() {
            sheet.open()
            wait(350)
            mouseClick(stage, 200, 350)
            compare(sheet.opened, false)
        }
        function test_dragUpCloses() {
            sheet.open()
            wait(350)
            mouseDrag(stage, 200, 130, 0, -100)
            tryCompare(sheet, "opened", false)
        }
        function test_tapInsidePanelKeepsItOpen() {
            sheet.open()
            wait(350)
            mouseClick(stage, 200, 75)
            compare(sheet.opened, true)
        }
    }
}

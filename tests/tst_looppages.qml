import QtQuick
import QtTest
import "../qml/components"

// A pager inside a pager (home card inside the home pages): a horizontal drag moves only the pager it
// starts on, a tap is reported by the inner pager, and page buttons keep their own clicks.
Item {
    id: stage
    width: 400
    height: 400

    property int taps: 0
    property int buttonClicks: 0

    LoopPages {
        id: outer
        anchors.fill: parent

        Item {
            LoopPages {
                id: inner
                width: 400
                height: 200
                tappable: true
                onTapped: stage.taps++
                Item { MouseArea { width: 80; height: 200; onClicked: stage.buttonClicks++ } }
                Item {}
                Item {}
            }
        }
        Item {}
        Item {}
    }

    TestCase {
        name: "NestedLoopPages"
        when: windowShown

        function init() {
            wait(350)          // let the previous snap animation finish
            outer.pos = 0
            inner.pos = 0
            stage.taps = 0
            stage.buttonClicks = 0
        }
        function test_dragOnInnerMovesInnerOnly() {
            mouseDrag(stage, 300, 100, -240, 0)
            tryCompare(inner, "currentIndex", 1)
            wait(350)
            compare(outer.pos, 0)
            compare(stage.taps, 0)
        }
        function test_innerLoopsBackwards() {
            mouseDrag(stage, 100, 100, 240, 0)
            tryCompare(inner, "currentIndex", 2)
            wait(350)
            compare(outer.pos, 0)
        }
        function test_dragStartingOnAButtonStillPages() {
            mouseDrag(stage, 70, 100, -240, 0)
            wait(350)
            compare(stage.buttonClicks, 0)
            compare(outer.pos, 0)
        }
        function test_dragOutsideInnerMovesOuter() {
            mouseDrag(stage, 300, 380, -240, 0)
            tryCompare(outer, "currentIndex", 1)
            compare(inner.pos, 0)
        }
        function test_tapIsReportedByInner() {
            mouseClick(stage, 200, 150)
            compare(stage.taps, 1)
            compare(inner.pos, 0)
        }
        function test_buttonKeepsItsClick() {
            mouseClick(stage, 40, 40)
            compare(stage.buttonClicks, 1)
            compare(stage.taps, 0)
        }
    }
}

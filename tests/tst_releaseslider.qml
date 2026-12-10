import QtQuick
import QtTest
import "../qml/components"

// 送給電腦的拉桿：放開才送一次；拖曳中電腦回報的舊值不能把拉桿拉回去。
Item {
    id: stage
    width: 300
    height: 60

    property int sends: 0
    property int sent: -1

    ReleaseSlider {
        id: slider
        width: 300
        height: 40
        from: 0
        to: 100
        level: 50
        onCommitted: (v) => { stage.sends++; stage.sent = v }
    }

    TestCase {
        name: "ReleaseSlider"
        when: windowShown

        function init() {
            slider.level = 50
            stage.sends = 0
            stage.sent = -1
        }
        function test_sendsOnceOnRelease() {
            mousePress(slider, 150, 20)
            mouseMove(slider, 200, 20)
            mouseMove(slider, 250, 20)
            compare(stage.sends, 0)
            mouseRelease(slider, 250, 20)
            compare(stage.sends, 1)
            verify(stage.sent > 70)
        }
        function test_tapSendsOnce() {
            mouseClick(slider, 60, 20)
            compare(stage.sends, 1)
            verify(stage.sent < 35)
        }
        function test_reportedLevelDoesNotMoveItWhileDragging() {
            mousePress(slider, 150, 20)
            mouseMove(slider, 250, 20)
            slider.level = 10
            verify(slider.visualPosition > 0.7)
            mouseRelease(slider, 250, 20)
            verify(stage.sent > 70)
        }
        function test_followsReportedLevelWhenIdle() {
            slider.level = 80
            compare(slider.value, 80)
            slider.level = 20
            compare(slider.value, 20)
            compare(stage.sends, 0)
        }
        function test_followsReportedLevelAgainAfterRelease() {
            mouseClick(slider, 250, 20)
            slider.level = 30
            compare(slider.value, 30)
        }
    }
}

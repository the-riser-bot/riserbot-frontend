import QtQuick
import QtTest
import "../qml/ClockMath.js" as ClockMath

// Hand angles (degrees clockwise from 12 o'clock) and two-digit padding for the home clock.
TestCase {
    name: "ClockMath"

    function test_minuteAngle() {
        compare(ClockMath.minuteAngle(0), 0)
        compare(ClockMath.minuteAngle(15), 90)
        compare(ClockMath.minuteAngle(30), 180)
        compare(ClockMath.minuteAngle(59), 354)
    }
    function test_hourAngle() {
        compare(ClockMath.hourAngle(3, 0), 90)
        compare(ClockMath.hourAngle(0, 0), 0)
        compare(ClockMath.hourAngle(12, 0), 0)        // noon and midnight both point straight up
        compare(ClockMath.hourAngle(6, 30), 195)
        compare(ClockMath.hourAngle(23, 59), 11 * 30 + 29.5)
    }
    function test_pad2() {
        compare(ClockMath.pad2(5), "05")
        compare(ClockMath.pad2(12), "12")
        compare(ClockMath.pad2(0), "00")
    }
}

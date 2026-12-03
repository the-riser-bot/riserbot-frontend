import QtQuick
import QtTest
import "../qml/ClockMath.js" as ClockMath

// Hand angles (degrees clockwise from 12 o'clock) and two-digit padding for the home clock.
TestCase {
    name: "ClockMath"

    function test_pad2() {
        compare(ClockMath.pad2(5), "05")
        compare(ClockMath.pad2(12), "12")
        compare(ClockMath.pad2(0), "00")
    }
}

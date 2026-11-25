.pragma library

// Home clock maths: hand angles in degrees clockwise from 12 o'clock.

function minuteAngle(minute) {
    return minute * 6
}

// The hour hand also creeps with the minutes; 12 o'clock and 0 o'clock are the same position.
function hourAngle(hour, minute) {
    return (hour % 12) * 30 + minute * 0.5
}

function pad2(n) {
    return n < 10 ? "0" + n : "" + n
}

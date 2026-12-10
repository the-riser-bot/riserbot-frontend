import QtQuick
import QtQuick.Controls

// A Slider that reports the new value once, when the finger lifts.
//
//   level (what the device reports) ──> value, only while nobody is touching the slider
//   drag / tap: value follows the finger, the new value is remembered
//     |
//     v  released
//   committed(value)
Slider {
    id: control

    property real level: 0               // bind this, not `value`
    property int _pending: -1            // moved to, not yet reported

    signal committed(int value)

    onMoved: _pending = Math.round(value)
    onPressedChanged: {
        if (pressed || _pending < 0)
            return
        const v = _pending
        _pending = -1
        control.committed(v)
    }

    Binding {
        target: control
        property: "value"
        value: control.level
        when: !control.pressed
        restoreMode: Binding.RestoreNone
    }
}

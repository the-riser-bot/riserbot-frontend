import QtQuick
import QtTest
import "../qml/KeyboardLayout.js" as Keys

// 螢幕鍵盤的按鍵資料：三個分層要打得出全部可列印 ASCII；Shift 只作用一個字。
TestCase {
    name: "KeyboardLayout"

    function keysOf(layer) {
        let out = []
        for (const row of Keys.rows(layer))
            out = out.concat(row)
        return out
    }
    function find(layer, kind) {
        return keysOf(layer).filter(k => k.kind === kind)[0]
    }

    function test_coversPrintableAscii() {
        const seen = {}
        for (let layer = 0; layer < 3; ++layer) {
            for (const key of keysOf(layer)) {
                for (const shifted of [false, true]) {
                    const r = Keys.press(layer, shifted, key)
                    if (r.text !== "")
                        seen[r.text] = true
                }
            }
        }
        for (let c = 0x20; c <= 0x7E; ++c)
            verify(seen[String.fromCharCode(c)], "missing " + String.fromCharCode(c))
        compare(Object.keys(seen).length, 0x7E - 0x20 + 1)
    }
    function test_shiftAppliesToOneLetter() {
        const shift = find(0, "shift")
        let r = Keys.press(0, false, shift)
        compare(r.shifted, true)
        compare(r.text, "")
        const q = keysOf(0)[0]
        r = Keys.press(0, true, q)
        compare(r.text, "Q")
        compare(r.shifted, false)
        compare(Keys.press(0, false, q).text, "q")
        compare(Keys.press(0, true, shift).shifted, false)   // 再按一次取消
    }
    function test_layerKeysReachEveryLayer() {
        const toSymbols = find(0, "layer")
        compare(Keys.press(0, true, toSymbols).layer, 1)
        compare(Keys.press(0, true, toSymbols).shifted, false)
        const targets1 = keysOf(1).filter(k => k.kind === "layer").map(k => k.target).sort()
        compare(targets1, [0, 2])
        const targets2 = keysOf(2).filter(k => k.kind === "layer").map(k => k.target).sort()
        compare(targets2, [0, 1])
    }
    function test_backspace() {
        for (let layer = 0; layer < 3; ++layer)
            compare(Keys.press(layer, false, find(layer, "backspace")).backspace, true)
    }
}

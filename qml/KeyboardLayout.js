.pragma library
// 螢幕鍵盤的按鍵資料與按下後的結果（純函式，給 OnScreenKeyboard.qml 與測試用）。
// 分層：0 字母、1 數字與常用符號、2 其他符號。
// 按鍵：{ kind: "char" | "space" | "shift" | "backspace" | "layer", text, label, target }

function chars(s) {
    return s.split("").map(function (c) { return { kind: "char", text: c, label: c } })
}
function layerKey(target) {
    return { kind: "layer", text: "", label: target === 0 ? "ABC" : target === 1 ? "?123" : "#+=", target: target }
}

var shift = { kind: "shift", text: "", label: "" }
var backspace = { kind: "backspace", text: "", label: "⌫" }
var space = { kind: "space", text: " ", label: "" }

var layers = [
    [chars("qwertyuiop"), chars("asdfghjkl"), [shift].concat(chars("zxcvbnm"), [backspace]),
     [layerKey(1), space].concat(chars("."))],
    [chars("1234567890"), chars("-/:;()$&@\""), [layerKey(2)].concat(chars(".,?!'"), [backspace]),
     [layerKey(0), space].concat(chars("."))],
    [chars("[]{}#%^*+="), chars("_\\|~<>`"), [layerKey(1)].concat(chars(".,?!'"), [backspace]),
     [layerKey(0), space].concat(chars("."))]
]

function rows(layer) {
    return layers[layer]
}

// 按下一個鍵：回傳要輸入的文字、是否退格，以及鍵盤的新分層與 Shift 狀態。
function press(layer, shifted, key) {
    var r = { text: "", backspace: false, layer: layer, shifted: shifted }
    if (key.kind === "shift") {
        r.shifted = !shifted
    } else if (key.kind === "layer") {
        r.layer = key.target
        r.shifted = false
    } else if (key.kind === "backspace") {
        r.backspace = true
    } else {
        r.text = shifted && layer === 0 ? key.text.toUpperCase() : key.text
        if (key.kind === "char")
            r.shifted = false
    }
    return r
}

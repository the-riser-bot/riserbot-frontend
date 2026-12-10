# Token 設定與下拉快速面板 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在 Pi 觸控 UI 上能手動改桌面端連線 token，並從頂端下滑叫出「網路狀態＋亮度＋深色模式＋進設定」的快速面板。

**Architecture:** 只改前端。Token 走 `SettingsViewModel` 的新方法，送 `config.set` 但不落地；輸入框沿用 `WifiPasswordDialog.qml`。下拉面板分兩層：純手勢元件 `PullDownSheet.qml`（只依賴 QtQuick，可單元測試）和內容元件 `QuickPanel.qml`。

**Tech Stack:** Qt 6.8 QML、C++17、Qt Test、Qt Quick Test、CMake。

**Spec:** [2026-12-10-token-and-quick-panel-design.md](../specs/2026-12-10-token-and-quick-panel-design.md)

## Global Constraints

- 不改後端、不改 `external/contracts/`、`external/ui-common/`。
- Token 格式：8–63 個可列印 ASCII（`!`–`~`），不含空白。
- Token 不寫進 `QSettings`、不放進 `Settings.values`、任何 log 都顯示 `***`。
- 亮度用 `system.brightness`，滑桿下限 5。
- 新字串以英文寫在 `qsTr()`；`i18n/riserbot_zh_TW.ts` 由貢獻者翻譯（Task 4），agent 不改。
- QML 顏色只用 `Theme.*`（`scripts/check.sh -l` 會擋寫死的顏色）。
- 新的原始檔開頭要有流程圖註解（coding-style）。
- 每個 Task 一個 commit，訊息以 `frontend: ` 開頭。

建置與測試指令（以下各 Task 共用）：

```bash
scripts/dev.sh -n                                    # 建置
ctest --test-dir build/linux --output-on-failure     # C++ 測試
QT_QPA_PLATFORM=offscreen /home/minexo79/Qt/6.8.3/gcc_64/bin/qmltestrunner -input tests   # QML 測試
```

## Review Focus

1. 後端離線時存 token：不能送出，也不能顯示「已設定」（Task 1 測試）。
2. Token 含空白、太短、太長、非 ASCII：不能送出（Task 1 測試）。
3. 在頂端點返回箭頭或按鈕：照常觸發，面板不打開（Task 3 測試）。
4. 在頂端左右滑：不打開面板（Task 3 測試）。
5. 面板開著時左右滑：底下的頁面不能跟著換頁（Task 3 接線與手動檢查）。

---

### Task 1: Token 的 ViewModel 與防外洩

**Files:**
- Modify: `src/SettingsViewModel.h`, `src/SettingsViewModel.cpp`
- Modify: `src/RiserbotClient.cpp`（`redacted()`）
- Modify: `src/MockBackend.cpp`（`onCommand()`）
- Test: `tests/tst_riserbotclient.cpp`

**Interfaces:**
- Produces（QML 以 `Settings.` 呼叫）：
  - `Q_INVOKABLE bool validAgentToken(const QString &token) const;`
  - `Q_INVOKABLE bool setAgentToken(const QString &token);`：格式不符或 `backendState() == "offline"` 時回 false 且什麼都不做；否則發 `commandRequested("config.set", {{"agent.token", token}})`，把 `values["agent.tokenSet"]` 設為 true，回 true。

- [ ] **Step 1: 寫失敗的測試**

在 `tests/tst_riserbotclient.cpp` 加 `#include <QSettings>` 和 `#include "SettingsViewModel.h"`；`initTestCase()` 加上 `QCoreApplication::setOrganizationName(QStringLiteral("RiserBotTest"));`。新增 slots：

```cpp
    void validatesAgentToken()
    {
        auto *s = SettingsViewModel::instance();
        QVERIFY(s->validAgentToken(QStringLiteral("abcd1234")));
        QVERIFY(s->validAgentToken(QString(63, QLatin1Char('~'))));
        QVERIFY(!s->validAgentToken(QString()));
        QVERIFY(!s->validAgentToken(QStringLiteral("abc1234")));            // 7
        QVERIFY(!s->validAgentToken(QString(64, QLatin1Char('a'))));
        QVERIFY(!s->validAgentToken(QStringLiteral("abcd 1234")));          // space
        QVERIFY(!s->validAgentToken(QStringLiteral("abcd1234é")));     // non-ASCII
    }

    void sendsAgentTokenWithoutStoringOrLoggingIt()
    {
        auto *s = SettingsViewModel::instance();
        s->setBackendState(QStringLiteral("online"));
        handshake();
        QCoreApplication::processEvents();
        DebugLog::instance()->clear();
        DebugLog::instance()->setFilter(DebugLog::Ipc);

        QVERIFY(s->setAgentToken(QStringLiteral("s3cret-token")));
        const QByteArray line = readLine();
        QVERIFY(line.contains("\"config.set\""));
        QVERIFY(line.contains("s3cret-token"));          // the backend gets the real value
        QTRY_COMPARE(shownLines().size(), 1);
        QVERIFY(!shownLines().first().contains(QStringLiteral("s3cret")));
        QCOMPARE(s->values().value("agent.tokenSet").toBool(), true);
        QVERIFY(!s->values().contains("agent.token"));
        QVERIFY(!QSettings().contains("agent.token"));

        // the backend's snapshot wins over the local flag
        sendLine(R"({"type":"config.snapshot","values":{"agent.tokenSet":false}})");
        QTRY_COMPARE(s->values().value("agent.tokenSet").toBool(), false);
    }

    void refusesAgentTokenWhenInvalidOrOffline()
    {
        auto *s = SettingsViewModel::instance();
        s->apply({{"agent.tokenSet", false}});
        QSignalSpy sent(s, &SettingsViewModel::commandRequested);

        s->setBackendState(QStringLiteral("online"));
        QVERIFY(!s->setAgentToken(QStringLiteral("short")));
        s->setBackendState(QStringLiteral("offline"));
        QVERIFY(!s->setAgentToken(QStringLiteral("s3cret-token")));

        QCOMPARE(sent.count(), 0);
        QCOMPARE(s->values().value("agent.tokenSet").toBool(), false);
    }
```

- [ ] **Step 2: 確認測試失敗**

Run: `scripts/dev.sh -n`（需開 `RISERBOT_BUILD_TESTS`，`build/linux` 已開）
Expected: 編譯失敗，`validAgentToken` 不是 `SettingsViewModel` 的成員。

- [ ] **Step 3: 實作兩個方法**（簽名見 Interfaces），更新 `SettingsViewModel.h` 的類別註解說明 token 只寫不讀。

- [ ] **Step 4: 遮蔽 log**

`RiserbotClient.cpp` 的 `redacted()`：鍵 `agent.token` 與 `password` 同樣換成 `***`。
`MockBackend.cpp` 的 `onCommand()`：在最後的 `qInfo` 之前加一個分支，`config.set` 且 `args` 含 `agent.token` 時只印 `[mock] command config.set agent.token ***`。

- [ ] **Step 5: 確認測試通過**

Run: `scripts/dev.sh -n && ctest --test-dir build/linux --output-on-failure`
Expected: `100% tests passed`

- [ ] **Step 6: Commit**

```bash
git add docs/superpowers src/SettingsViewModel.h src/SettingsViewModel.cpp src/RiserbotClient.cpp src/MockBackend.cpp tests/tst_riserbotclient.cpp
git commit -m "frontend: send the desktop agent token without storing or logging it"
```

---

### Task 2: 設定 → PC 的 token 輸入

**Files:**
- Modify: `qml/components/WifiPasswordDialog.qml`
- Modify: `qml/settings/SettingsPc.qml`

**Interfaces:**
- Consumes: `Settings.validAgentToken(string)`、`Settings.setAgentToken(string)`、`Settings.values["agent.tokenSet"]`；`SettingsDetail.wifiDialog`（已存在）。
- Produces: `WifiPasswordDialog.ask(title, hint, confirmText, validate, onSubmit)`，`validate(text) -> bool`、`onSubmit(text)`。原本的 `open(ssid, onConnect)` 保留，改成呼叫 `ask`。

- [ ] **Step 1: 讓輸入框可指定內容**

加上 `ask()`；標題、提示、確認鈕文字、驗證函式改成屬性，`ssid` 屬性移除。`open()` 傳入原本的值：`qsTr("Password for %1").arg(ssid)`、`qsTr("8 to 63 characters")`、`qsTr("Connect")`、`function (t) { return Network.validPassword(t) }`。提示文字加 `wrapMode: Text.WordWrap`（token 的提示較長）。更新檔頭註解。

- [ ] **Step 2: 在 `SettingsPc.qml` 最下面加區塊**

`SettingHeader`：`qsTr("Desktop connection")`。一個 `SettingItem`：

| 屬性 | 值 |
|---|---|
| `icon` | `"server"` |
| `title` | `qsTr("Connection token")` |
| `summary` | `qsTr("The PC app must use the same token")` |
| `valueText` | `Settings.values["agent.tokenSet"] ? qsTr("Set") : qsTr("Not set")` |
| `enabled` | `Settings.backendState !== "offline"` |

`onClicked` 呼叫 `root.wifiDialog.ask`：標題 `qsTr("New connection token")`、提示 `qsTr("8 to 63 characters, no spaces. The PC app disconnects until it uses the new token.")`、確認鈕 `qsTr("Save")`、驗證 `Settings.validAgentToken`（用 function 包起來）、送出 `Settings.setAgentToken`。

- [ ] **Step 3: 驗證**

Run:
```bash
scripts/dev.sh -n
scripts/shot.sh -l en -o build/token_row.png -- --screen settings --section 3
scripts/shot.sh -l en -o build/wifi_pw.png -- --screen settings --section 0 --dialog 4
```
Expected: 兩次都 exit 0 且沒有 QML 警告；第一張（捲到下方前至少版面正常）、第二張的 Wi-Fi 密碼框和改之前一樣。
再用 `scripts/dev.sh` 開視窗：輸入 7 個字時「Save」不能按；輸入 8 個字儲存後該列顯示「Set」；「其他 → 除錯記錄」看不到輸入的字。

- [ ] **Step 4: Commit**

```bash
git add qml/components/WifiPasswordDialog.qml qml/settings/SettingsPc.qml
git commit -m "frontend: set the desktop connection token in Settings > PC"
```

---

### Task 3: 頂端下拉快速面板

**Files:**
- Create: `qml/components/PullDownSheet.qml`, `qml/components/QuickPanel.qml`
- Create: `tests/tst_pulldown.qml`
- Modify: `CMakeLists.txt`（`QML_FILES` 加兩個新檔）
- Modify: `qml/Main.qml`, `src/main.cpp`（`--dialog` 說明）, `scripts/check.sh`

**Interfaces:**
- Produces `PullDownSheet`（只 `import QtQuick`）：
  - `property bool opened: false`、`function open()`、`function close()`
  - `property bool gestureEnabled: true`
  - `property int edgeHeight: 24`（頂端手勢區高度）、`property int openThreshold: 40`（下滑超過才打開）
  - `property color scrimColor`、`default property alias content`（面板高度跟著內容的 `implicitHeight`）
- Produces `QuickPanel`（根元件是 `PullDownSheet`）：`signal openSettings()`。

- [ ] **Step 1: 寫失敗的測試** `tests/tst_pulldown.qml`

```qml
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
```

- [ ] **Step 2: 確認測試失敗**

Run: `QT_QPA_PLATFORM=offscreen /home/minexo79/Qt/6.8.3/gcc_64/bin/qmltestrunner -input tests/tst_pulldown.qml`
Expected: FAIL，`PullDownSheet is not a type`。

- [ ] **Step 3: 實作 `PullDownSheet.qml`**

手勢用 `DragHandler`（`target: null`、`xAxis.enabled: false`）掛在高 `edgeHeight` 的透明 `Item` 上，不要用 `MouseArea`，點擊才會傳到下面。打開時顯示全畫面 scrim（點了就 `close()`），面板由上方滑入（`Behavior on y`），面板本身要擋住點擊並支援上滑關閉。關閉且動畫結束後 scrim 與面板 `visible: false`。

- [ ] **Step 4: 確認測試通過**

Run: 同 Step 2。Expected: `0 failed`。

- [ ] **Step 5: 實作 `QuickPanel.qml`**

底色 `Theme.surfaceContainerHigh`、下方圓角 `Theme.shapeXl`、`scrimColor: Theme.scrim`。內容由上到下：

1. 一列：圖示 `Network.wired ? "lan" : "wifi-" + Network.level`；文字 `Network.wired ? qsTr("Ethernet (LAN)") : Network.connected ? Network.ssid : qsTr("Not connected")`（`textFormat: Text.PlainText`，過長 elide）；最右 `IconButton`（`icon: "gear"`），點了 `close()` 再發 `openSettings()`。
2. `SliderItem`：`icon: "sun"`、`title: qsTr("Backlight")`、`from: 5`、`value: Settings.values["system.brightness"]`、`onMoved: (v) => Settings.set("system.brightness", v)`。
3. `SettingItem`：`icon: "moon"`、`title: qsTr("Dark mode")`、`isSwitch: true`、`checked: Theme.dark`、`onToggled: (on) => Settings.set("appearance.mode", on ? "dark" : "light")`。（`SettingItem` 在 `qml/settings/`，同一個 QML 模組，直接用。）
4. 底部一條小把手（寬 32、高 4、`Theme.outline`）。

- [ ] **Step 6: 接到 `Main.qml`**

- `QuickPanel { id: quickPanel; anchors.fill: parent; z: 85 }`
- `gestureEnabled`：`picker`、`confirm`、`quickMenu`、`wifiPassword` 都沒顯示時才為 true。
- `onOpenSettings: screens.open("settings", {})`
- `LoopPages` 的 `swipeEnabled: !screens.active && !quickPanel.opened`
- `startDialog === 5` 時 `quickPanel.open()`；同步更新 `startDialog` 註解和 `main.cpp` 的 `--dialog` 說明（加 `5 quick panel`）。
- `check.sh` 第 3 段的 `for mode in dark light` 裡加：`shot "quickpanel-$mode" --page 0 --dialog 5 --theme "$mode"`。

- [ ] **Step 7: 驗證**

Run: `scripts/dev.sh -n && scripts/check.sh -l`
Expected: `ok: N run(s)`。打開 `build/shots/quickpanel-light.png` 和 `quickpanel-dark.png` 看版面。
再用 `scripts/dev.sh` 開視窗手動檢查：主頁與設定頁都能下拉；面板開著時左右滑不換頁；拖亮度滑桿，「設定 → 系統 → 背光」數值一致；撥深色模式開關，整個畫面立刻換色，「設定 → 外觀」顯示同一個模式；按齒輪進設定。

- [ ] **Step 8: Commit**

```bash
git add qml/components/PullDownSheet.qml qml/components/QuickPanel.qml tests/tst_pulldown.qml CMakeLists.txt qml/Main.qml src/main.cpp scripts/check.sh
git commit -m "frontend: pull down from the top for network status, backlight and settings"
```

---

### Task 5: 快速面板改成 Android 快速設定版面（在 Task 3 之後、Task 4 之前做）

**Files:**
- Modify: `qml/components/QuickPanel.qml`, `qml/Main.qml`, `qml/components/ScreenStack.qml`
- Create: `qml/components/QuickTile.qml`, `qml/components/PillSlider.qml`
- Modify: `CMakeLists.txt`（`QML_FILES` 加兩個新檔）

**Interfaces:**
- Consumes: `PullDownSheet`（不改）。
- `QuickTile`：`property string icon`、`property string label`、`property bool active`、`signal clicked()`。64px 圓形，`active` 時底色 `Theme.primary`、圖示 `Theme.inkPrimary`，否則 `Theme.secondaryContainer` / `Theme.inkSecondaryContainer`；下方一行置中文字，過長 elide。
- `PillSlider`：以 `QtQuick.Controls` 的 `Slider` 為基礎，`property string icon`；高 52px 的膠囊形軌道，已填部分 `Theme.primary`、其餘 `Theme.secondaryContainer`，圖示在軌道內左側且在已填與未填底色上都看得清楚，沒有突出的圓形把手。停用時 `opacity: Theme.stateDisabled`。
- `QuickPanel` signals：`openHome()`、`openSettings(int section)`（-1 = 不指定分類）、`openPowerMenu()`。發出前都先 `close()`。

版面（由上到下，左右邊距 24）：

```
時間(大) 日期                       [home] [gear]      IconButton，icon "home" / "gear"
  (網路)    (深色模式)    (夜間調暗)    (電腦電源)       四個 QuickTile 平均分配
[ PillSlider 亮度 ............................ ] [方按鈕 52x52]
[ PillSlider 電腦音量 ......................... ]  (佔位 52 寬，讓兩條對齊)
                       把手
```

| 元件 | icon | 文字 | active | 動作 |
|---|---|---|---|---|
| 網路 | `Network.wired ? "lan" : "wifi-" + Network.level` | `Network.wired ? qsTr("Ethernet (LAN)") : Network.connected ? Network.ssid : qsTr("Not connected")` | `Network.connected` | `openSettings(0)` |
| 深色模式 | `"moon"` | `qsTr("Dark mode")` | `Theme.dark` | `Settings.set("appearance.mode", Theme.dark ? "light" : "dark")` |
| 夜間調暗 | `external/ui-common/scripts/icons.json` 裡挑一個和 moon 不同的（例如 clock） | `qsTr("Night dim")` | `Settings.values["system.nightDim"]` | 反轉 `system.nightDim` |
| 電腦電源 | `"power"` | `qsTr("PC power")` | false | `openPowerMenu()` |
| 亮度滑桿 | `"sun"` | — | — | `from: 5`，`Settings.set("system.brightness", v)` |
| 亮度旁方按鈕 | 同夜間調暗 | — | `system.nightDim` | 反轉 `system.nightDim` |
| 音量滑桿 | `Pc.muted ? "mute" : "volume"` | — | `enabled: Pc.online` | `Pc.setVolume(v)` |

時間與日期用現有的 `Clock` singleton（看 `qml/Clock.qml` 和 `ClockWeatherCard.qml` 怎麼用），日期要跟著 UI 語言。

`Main.qml`：`onOpenHome` 關掉 App 畫面（`screens.shown = false`）並 `win.goTo(win.pageHome)`；`onOpenSettings: section => screens.open("settings", { section: section })`；`onOpenPowerMenu: quickMenu.open()`。

`ScreenStack.open()`：畫面已經載入時 `onLoaded` 不會再跑，所以 section >= 0 且目前已是 settings 時要直接呼叫 `loader.item.openSection(section)`。

- [ ] **Step 1:** 實作兩個新元件與面板版面。
- [ ] **Step 2:** `scripts/dev.sh -n && scripts/check.sh -l`，Expected: `ok: N run(s)`；看 `build/shots/quickpanel-light.png`、`quickpanel-dark.png`，沒有重疊或被切掉。
- [ ] **Step 3:** `QT_QPA_PLATFORM=offscreen /home/minexo79/Qt/6.8.3/gcc_64/bin/qmltestrunner -input tests`，Expected: `0 failed`。
- [ ] **Step 4:** Commit：`frontend: lay out the quick panel like Android quick settings`

---

### Task 4: 交給貢獻者（agent 不做）

完成 Task 1–3 後，把下面的做法給貢獻者，並在被要求時 review。

- [ ] **翻譯**：`cmake --build build/linux --target update_translations`，在 `i18n/riserbot_zh_TW.ts` 填掉標成 `unfinished` 的字串，用 `scripts/shot.sh -- --screen settings --section 3` 確認。
- [ ] **實機檢查**：下滑手勢手感、亮度滑桿真的改變背光、在 Pi 設 token 後電腦端能連上。
- [ ] **文件**：在 riserbot repo 的 `docs/frontend-plan.md` 記這兩個功能；`docs/history.md` 記驗證環境（PC mock / Pi 實機），未實機驗證的要標明。

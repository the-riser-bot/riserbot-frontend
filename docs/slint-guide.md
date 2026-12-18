# Slint 前端開發指南（slint-prototype 分支）

`slint/` 是用 C++17 與 Slint 1.18 寫的 RiserBot UI，不依賴 Qt，與 `../` 的 Qt 版各自獨立編譯。
後端目前是 `MockBackend`（PC mock）。**尚未在 CM4 上驗證。**

## 移植進度

| 項目 | 狀態 |
|---|---|
| Home（時鐘＋天氣、下一個行程、Pomodoro、快速啟動） | 完成（PC mock） |
| 天氣頁、行事曆頁、快速啟動頁 | 完成（PC mock） |
| PC 頁（狀態、資訊、音量／麥克風／亮度、巨集）與左右滑動換頁 | 完成（PC mock） |
| 設定：天氣、行事曆、PC、外觀（主題與強調色即時生效）、關於 | 完成（PC mock） |
| Pomodoro 設定（時長、輪數、自動接續會影響 mock 狀態機） | 完成（PC mock） |
| 設定：網路、系統、授權；Wi‑Fi 密碼對話框、螢幕鍵盤 | 未移植 |
| Quick panel（下拉）、Quick menu（電源）、PowerTile、提醒彈窗 | 未移植 |
| Modules 頁、Others 頁、Debug log 頁 | 未移植 |
| socket client（riserbotd，NDJSON）、設定持久化 | 未實作（只有 `IBackend` 介面與 mock） |
| 翻譯（`.po`）、中文字型 | 先保留，最後處理；`@tr()` 字串目前顯示英文 |
| 時鐘字型選項、虛線 `TrackTimer` | 未做 |

「設定已儲存但尚未生效」：`weather.interval`、`calendar.*`、`pomodoro.sound`、`pc.confirmPower` 目前只存在 mock，沒有實際效果。

## MVVM 對應

| 層 | 位置 | 負責 |
|---|---|---|
| View | `slint/ui/**/*.slint` | 畫面。只讀 `viewmodels.slint` 的 `in` 屬性，操作只觸發 callback |
| ViewModel | `slint/src/*ViewModel.{h,cpp}` | 把後端快照整理成畫面要的值（文字、0..1 進度、圖示字元），並把 callback 轉成後端指令 |
| Model | `slint/src/Backend.h`、`MockBackend.*` | `IBackend`：`command()` 下指令，listener 收快照。Pi 上由 socket client 實作 |

資料流：`View callback → ViewModel → IBackend.command()`；`IBackend listener → ViewModel → View 屬性`。
命名：Slint 的 global 叫 `XxxVM`，C++ 類別叫 `XxxViewModel`（同名會與產生的標頭衝突）。

純 View 狀態不經過 C++：`ui/nav.slint`（目前頁、開啟的畫面、滑桿拖曳中）、`ui/picker.slint`（選項對話框）。

共用資源來自 `external/ui-common`（不要複製回本 repo）：
`node slint/scripts/gen-theme.js` 產生 `ui/generated/palette.slint`、`icons.slint` 與 `src/generated/icons.h`。
ui-common 更新後重跑一次並提交產生的檔案。

## 建置與測試（Windows, MSVC）

需要 Slint C++ 預編譯包（本機放在 `C:/Tools/slint-sdk`）、CMake、Ninja。

```powershell
powershell -File slint/build.ps1            # 設定並編譯（SDK 路徑可用 -Sdk 指定）
slint\build\tst_mockbackend.exe             # 後端狀態機（不含 Slint）
slint\build\ui_check.exe                    # 點擊測試，不開視窗、不動滑鼠
slint\build\riserbot-slint.exe              # 執行
slint\build\riserbot-slint.exe --screen settings --snapshot out.png
```

- `ui_check` 用 Slint testing backend 送合成點擊，檢查 ViewModel 與狀態。測試用的座標是 800×480 視窗座標。
  它用的是 SDK 內部測試輔助（`private_api::testing`），因為穩定版 `slint::testing` 需要特別編譯的 Slint；SDK 升級後若編不過要檢查這裡。
- 截圖：`--snapshot <png>` 把視窗放在螢幕外，700 ms 後存檔並結束。`--screen home|weather|calendar|apps|pc|settings|pomodoro` 選畫面。
  testing backend 沒有 renderer，不能截圖。
- Linux / Pi 用對應平台的預編譯包（`Slint-cpp-1.18.1-Linux-*.tar.gz`，含 KMS 與 libinput 後端），`CMAKE_PREFIX_PATH` 指到解壓目錄；
  MSVC 的 `/utf-8` 已在 `CMakeLists.txt` 設定（C++ 字串一律 UTF-8）。

## 新增或修改 UI

1. **改外觀**：只改 `.slint`。顏色、間距用 `Theme`（Material 3 角色，名稱與 Qt 版相同：`ink-surface`、`surface-container` …），不要寫死色碼。
2. **圖示**：`Icons.xxx`（`generated/icons.slint`）配 `Icon` 元件；後端傳來的圖示名稱在 C++ 用 `rb::iconGlyph(name)` 轉成字元。
3. **新元件**：放 `ui/components/xxx.slint`，用 `export component`；先看 `Card`、`SettingItem`、`PillSlider`、`TileButton`、`RbButton`、`ProgressRing` 有沒有可重用。
4. **新頁面**：放 `ui/pages/xxx.slint`；滑動頁在 `ui/app.slint` 的 `SwipeGestureHandler` 裡加並調整 `page-count`；全螢幕頁在 `nav.slint` 的 `Screen` 加一項，並在 `app.slint` 的 `AppScreen` 裡加 `if Nav.screen == ...`。
5. **新字串**：一律 `@tr("...")`，不要在 C++ 組合要翻譯的文字（C++ 只送數字、代碼與已格式化的數值）。
6. **Slint 注意事項**
   - 由 C++ 建立的 struct 要用 `Xxx r{};`，Slint 的 struct 不會自動歸零（bool、float 會是垃圾值）。
   - 版面（`VerticalLayout` 等）裡的子元素不要用 `x`、`y`、`height: parent.height` 這類互相依賴的寫法，會造成 binding loop；用 padding、stretch。
   - 想讓子元素吃到點擊，同時又要滑動手勢：把子元素放在 `SwipeGestureHandler` 裡面，不要蓋在上面。

## 新增一項功能（含後端）

以「Weather」為例，依序做：

1. **協定**：欄位與指令先改 riserbot-contracts 的 schema（見 AGENTS.md），不要在這裡自創。
2. **Model**：在 `Backend.h` 加 `WeatherSnapshot` 與 `setWeatherListener()`；指令沿用 `command("weather.xxx", args)`。
3. **Mock**：在 `MockBackend` 實作並在設定 listener 時發佈，PC 上不用 Pi 就能看到。
4. **viewmodels.slint**：加 `export global WeatherVM { in property ...; callback ...; }`，並在 `app.slint` 的 `export { ... } from "viewmodels.slint"` 加上它。
5. **ViewModel**：新增 `WeatherViewModel.{h,cpp}`（檔案開頭要有流程圖註解），格式化後寫入 `ui.global<WeatherVM>()`，callback 轉成 `backend.command(...)`；
   在 `CMakeLists.txt` 的 `rb_ui` 加入來源，在 `main.cpp` 與 `tests/ui_check.cpp` 的 `Fixture` 建立實例。
6. **View**：寫 `.slint` 畫面，綁定 `WeatherVM`。
7. **測試**：狀態機邏輯加到 `tests/tst_mockbackend.cpp`；畫面操作加到 `tests/ui_check.cpp`。

## 新增一項設定

1. 在 `MockBackend.cpp` 的 `defaultSettings()` 加預設值（鍵名用點號，與 `config.json` 一致，例如 `"pomodoro.focus"`）。
2. 在 `viewmodels.slint` 的 `SettingsVM` 加一個屬性（`pomodoro.autoNext` → `pomodoro-auto-next`）。
3. 在 `SettingsViewModel::apply()` 把它推進屬性。
4. 在 `ui/pages/settings.slint` 加一個 `SettingItem`：
   開關用 `is-switch` 加 `SettingsVM.set-bool("key", on)`；
   選項用 `Picker.ask(標題, "key", 目前值, [選項])`，選中後會呼叫 `SettingsVM.set-choice(key, 值)`，ViewModel 依鍵的型別轉換；
   唯讀資訊用 `info: true`。
5. 若設定會影響後端行為，在 mock（之後在 riserbotd）處理 `settings.set`；若影響其他 ViewModel（如單位），讓它用 `backend.addSettingsListener()`。

## 修改後端

- 狀態機與指令名稱在 `MockBackend.cpp`，`tst_mockbackend.cpp` 是規格。改行為時先改測試。
- 之後的 socket client（NDJSON，與 `riserbotd` 通訊）要實作同一個 `IBackend`，ViewModel 與 View 不需更動。

## 已知限制

- 只在 PC（Windows MSVC，PC mock）驗證過。**尚未在 CM4 驗證**：KMS 後端為實驗性，觸控、中文字型、動畫與滑動手勢流暢度都要實機確認。
- 滑動換頁（`SwipeGestureHandler`）只用合成事件驗證過；觸控螢幕上的手感、與滑桿拖曳的衝突（已用 `Nav.locked` 避開）要實機確認。
- `ProgressRing` 是實線；Qt 版 `TrackTimer` 的虛線效果未做（待確認 Slint `Path` 的 dash 支援）。
- 字型與資源目前以「絕對路徑」嵌入（Slint 預設）；部署到 Pi 前要改成相對路徑或內嵌資源。
- 授權：嵌入式使用 Slint 需整個產品以 GPLv3 開源。

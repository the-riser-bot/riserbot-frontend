# 前端開發指南（C++ + Slint）

RiserBot 的觸控 UI，用 C++17 與 Slint 1.18 寫（原本的 Qt/QML 版已移除，歷史在 git 裡）。
後端目前是 `MockBackend`（PC mock）。**尚未在 CM4 上驗證。**

## 移植進度

| 項目 | 狀態 |
|---|---|
| Home（時鐘＋天氣、下一個行程、Pomodoro、快速啟動） | 完成（PC mock） |
| 天氣頁、行事曆頁、快速啟動頁 | 完成（PC mock） |
| PC 頁（狀態、資訊、音量／麥克風／亮度、巨集）與左右滑動換頁 | 完成（PC mock） |
| 設定：天氣、行事曆、PC、外觀（主題與強調色即時生效）、關於 | 完成（PC mock） |
| Pomodoro 設定（時長、輪數、自動接續會影響 mock 狀態機） | 完成（PC mock） |
| 設定：網路（掃描、連線、忘記）、系統（背光、夜間調暗、語言、重設）、授權；Wi‑Fi 密碼對話框與螢幕鍵盤 | 完成（PC mock） |
| Quick panel（從頂端下滑）、電源選單與確認對話框、各頁的 Power 磚、行事曆提醒彈窗、離線橫幅 | 完成（PC mock） |
| Modules 頁（含韌體更新）、Others 頁、Debug log 頁 | 完成（PC mock） |
| socket client（riserbotd，NDJSON）`SocketBackend`、mock 設定持久化 | 完成，但只對「測試內的假 riserbotd」驗證過（Windows AF_UNIX）；沒接過真的 riserbotd，沒在 Pi 上跑 |
| 翻譯（`.po`）、中文字型 | 先保留，最後處理；`@tr()` 字串目前顯示英文 |
| 時鐘字型選項（5 種）、倒數環的漸層（同 Qt `TrackTimer` 的顏色漸變） | 完成（PC mock；漸層環只確認能編譯，沒看過畫面） |

「設定已儲存但尚未生效」：`weather.interval`、`calendar.sound`、`pomodoro.sound`、`system.brightness`（背光不會真的變）、`system.nightDim`／`nightFrom`／`nightTo`（只有 `appearance.mode = auto` 會讀夜間時段）、`locale`（翻譯未移植）目前只存在 mock，沒有實際效果。`calendar.remind` 與 `pc.confirmPower` 已生效。

## MVVM 對應

| 層 | 位置 | 負責 |
|---|---|---|
| View | `src/view/**/*.slint` | 畫面。只讀 `viewmodels.slint` 的 `in` 屬性，操作只觸發 callback |
| ViewModel | `src/viewmodel/*ViewModel.{h,cpp}`、`viewmodels.slint` | 把後端快照整理成畫面要的值（文字、0..1 進度、圖示字元），並把 callback 轉成後端指令 |
| Model | `src/model/`：`Backend.h`、`MockBackend.*`、`Json.*`、`UnixSocket.*`、`DebugLog.*` | `IBackend`：`command()` 下指令，listener 收快照。Pi 上由 socket client 實作。不依賴 Slint 與 Qt |
| 工具 | `src/util/`、`src/main.cpp` | `TimeFormat`（時間文字）；`main.cpp` 把 Model、ViewModel、View 接起來 |

資料流：`View callback → ViewModel → IBackend.command()`；`IBackend listener → ViewModel → View 屬性`。
命名：Slint 的 global 叫 `XxxVM`，C++ 類別叫 `XxxViewModel`（同名會與產生的標頭衝突）。

純 View 狀態不經過 C++：`src/view/nav.slint`（目前頁、開啟的畫面、Quick panel、設定分類、滑桿拖曳中）、`src/view/picker.slint`（選項對話框）、`src/view/dialogs.slint`（`Confirm`、`TextEntry` 的開關狀態）。
輸入的文字（Wi‑Fi 密碼）由 `TextEntryViewModel` 保管，View 不直接編輯字串。

共用資源來自 `external/ui-common`（不要複製回本 repo）：
`node scripts/gen-theme.js` 產生 `src/view/generated/palette.slint`、`icons.slint`（`keyboard.slint` 改為手動維護）與 `src/viewmodel/generated/icons.h`。
ui-common 更新後重跑一次並提交產生的檔案。

## Theme tokens（Material 3）

`src/view/theme.slint` 的 `Theme` 除了顏色角色，還有 M3 的形狀、字型、狀態層與動態 token。元件請引用 token，不要寫死數值。

| 類別 | Token | 用法 |
|---|---|---|
| 形狀 | `shape-xs/sm/md/lg/xl/full`（4/8/12/16/28px/全圓） | `border-radius`。Card 用 `md`，Tile 與 Quick panel 磚用 `lg`，Chip 用 `sm`，對話框用 `xl` |
| 字型 | `label-small/medium/large-size`、`body-medium/large-size`、`title-medium/large-size`、`headline-small-size`；`weight-medium`（500） | 按鈕與小標題用 `label-large-size` + `weight-medium` |
| 狀態層 | `state-pressed`（0.10）、`state-disabled`（0.38） | 按下一律用 `state-pressed`，不要自己寫 0.12 |
| 動態 | `motion-fast/medium/slow`（150/300/500ms）、`easing-standard` | `animate x { duration: Theme.motion-medium; easing: Theme.easing-standard; }` |
| 錯誤色 | `error`、`on-error`、`error-container`、`ink-error-container` | 實心 danger 按鈕文字用 `on-error` |

改動重點：Card 與 TileButton 不再有 hairline 邊框；`RbButton` 新增 `outlined`，`flat` + `danger` 是 error 色文字按鈕（確認對話框用它）；`PillSlider` 有端點 handle 與間隙；`RbSwitch` 按下時 thumb 放大；對話框有淡入加縮放的進場動畫；scrim 改為 32%；返回鈕與頁面圓點的觸控格是 48px 寬。

沒有改（待決）：標題列高度（52px）與標題旁圖示、`ProgressRing` 的漸層。返回圖示仍是 chevron-left（`arrow_back` 不在 ui-common 的圖示清單裡，需要先到 ui-common 新增）。
驗證環境：PC mock 與截圖，**沒有在實機驗證**。

## 建置與測試（Windows, MSVC）

需要 Slint C++ 預編譯包（本機放在 `C:/Tools/slint-sdk`）、CMake、Ninja。

```powershell
powershell -File scripts/build.ps1                # 設定並編譯到 build/windows（SDK 路徑可用 -Sdk 指定）
build\windows\tst_mockbackend.exe             # 後端狀態機（不含 Slint）
build\windows\ui_check.exe                    # 點擊測試，不開視窗、不動滑鼠
build\windows\riserbot-frontend.exe           # 執行
build\windows\riserbot-frontend.exe --screen settings --snapshot out.png
```

Linux：`scripts/dev.sh`（建置並執行，`-n` 只建置）、`scripts/shot.sh <png> [參數]`（截圖）、`scripts/check.sh`（ctest + 全部畫面截圖）。
沒有預編譯包時 CMake 會自動從原始碼編 Slint（要 Rust）；有的話 `export SLINT_DIR=<解壓目錄>`。部署：`scripts/deploy.sh`（Pi 上建置，linuxkms 後端，**尚未在實機驗證**）。

- `ui_check` 用 Slint testing backend 送合成點擊，檢查 ViewModel 與狀態。測試用的座標是 800×480 視窗座標。
  它用的是 SDK 內部測試輔助（`private_api::testing`），因為穩定版 `slint::testing` 需要特別編譯的 Slint；SDK 升級後若編不過要檢查這裡。
- 截圖：`--snapshot <png>` 把視窗放在螢幕外，700 ms 後存檔並結束。`--screen weather|calendar|settings|pomodoro|debuglog`（全螢幕）或 `apps|pc|modules|others`（頁面）選畫面，`--section 0..7` 選設定分類，`--quick` 開 Quick panel，`--dialog power|confirm|password` 開對話框。
  testing backend 沒有 renderer，不能截圖。
- Linux / Pi 用對應平台的預編譯包（`Slint-cpp-1.18.1-Linux-*.tar.gz`，含 KMS 與 libinput 後端），`CMAKE_PREFIX_PATH` 指到解壓目錄；
  MSVC 的 `/utf-8` 已在 `CMakeLists.txt` 設定（C++ 字串一律 UTF-8）。

## 新增或修改 UI

1. **改外觀**：只改 `.slint`。顏色、間距用 `Theme`（Material 3 角色，名稱與 Qt 版相同：`ink-surface`、`surface-container` …），不要寫死色碼。
2. **圖示**：`Icons.xxx`（`generated/icons.slint`）配 `Icon` 元件；後端傳來的圖示名稱在 C++ 用 `rb::iconGlyph(name)` 轉成字元。
3. **新元件**：放 `src/view/components/xxx.slint`，用 `export component`；先看 `Card`、`SettingItem`、`PillSlider`、`TileButton`、`RbButton`、`ProgressRing` 有沒有可重用。
4. **新頁面**：放 `src/view/pages/xxx.slint`；滑動頁在 `src/view/app.slint` 的 `SwipeGestureHandler` 裡加並調整 `page-count`（目前 5 頁：Home、PC、Apps、Modules、Others）；全螢幕頁在 `nav.slint` 的 `Screen` 加一項，並在 `app.slint` 的 `AppScreen` 裡加 `if Nav.screen == ...`。
5. **新字串**：一律 `@tr("...")`，不要在 C++ 組合要翻譯的文字（C++ 只送數字、代碼與已格式化的數值）。
6. **Slint 注意事項**
   - 由 C++ 建立的 struct 要用 `Xxx r{};`，Slint 的 struct 不會自動歸零（bool、float 會是垃圾值）。
   - 版面（`VerticalLayout` 等）裡的子元素不要用 `x`、`y`、`height: parent.height` 這類互相依賴的寫法，會造成 binding loop；用 padding、stretch。
   - 想讓子元素吃到點擊，同時又要滑動手勢：把子元素放在 `SwipeGestureHandler` 裡面，不要蓋在上面。Quick panel 的下滑也是這樣做（外層 `SwipeGestureHandler`，只接受從頂端 48 px 起的向下滑）。
   - Slint 字串沒有 substring：要編輯的文字放在 ViewModel（見 `TextEntryViewModel`）。
   - 對話框／選單用全螢幕疊層元件（`DialogSurface`）加一個 global 保存狀態；全部掛在 `app.slint` 最後，後面的蓋在前面的上面。

## 新增一項功能（含後端）

以「Weather」為例，依序做：

1. **協定**：欄位與指令先改 riserbot-contracts 的 schema（見 AGENTS.md），不要在這裡自創。
2. **Model**：在 `src/model/Backend.h` 加 `WeatherSnapshot` 與 `setWeatherListener()`；指令沿用 `command("weather.xxx", args)`。
3. **Mock**：在 `MockBackend` 實作並在設定 listener 時發佈，PC 上不用 Pi 就能看到。
4. **viewmodels.slint**：加 `export global WeatherVM { in property ...; callback ...; }`，並在 `src/view/app.slint` 的 `export { ... } from "../viewmodel/viewmodels.slint"` 加上它。
5. **ViewModel**：新增 `WeatherViewModel.{h,cpp}`（檔案開頭要有流程圖註解），格式化後寫入 `ui.global<WeatherVM>()`，callback 轉成 `backend.command(...)`；
   在 `CMakeLists.txt` 的 `rb_ui` 加入來源，在 `src/main.cpp` 與 `test/ui_check.cpp` 的 `Fixture` 建立實例。
6. **View**：寫 `.slint` 畫面，綁定 `WeatherVM`。
7. **測試**：狀態機邏輯加到 `test/tst_mockbackend.cpp`；畫面操作加到 `test/ui_check.cpp`。

## 新增一項設定

1. 在 `MockBackend.cpp` 的 `defaultSettings()` 加預設值（鍵名用點號，與 `config.json` 一致，例如 `"pomodoro.focus"`）。
2. 在 `viewmodels.slint` 的 `SettingsVM` 加一個屬性（`pomodoro.autoNext` → `pomodoro-auto-next`）。
3. 在 `SettingsViewModel::apply()` 把它推進屬性。
4. 在 `src/view/pages/settings.slint` 加一個 `SettingItem`：
   開關用 `is-switch` 加 `SettingsVM.set-bool("key", on)`；
   選項用 `Picker.ask(標題, "key", 目前值, [選項])`，選中後會呼叫 `SettingsVM.set-choice(key, 值)`，ViewModel 依鍵的型別轉換；
   唯讀資訊用 `info: true`。
5. 若設定會影響後端行為，在 mock（之後在 riserbotd）處理 `settings.set`；若影響其他 ViewModel（如單位），讓它用 `backend.addSettingsListener()`。

## 修改後端

- 狀態機與指令名稱在 `MockBackend.cpp`，`tst_mockbackend.cpp` 是規格。改行為時先改測試。
- `MockBackend` 的行為摘要：Pomodoro 狀態機；網路掃描 2 秒、密碼 `wrongpass` 或空白（未儲存的加密網路）回 `auth_failed`；模組韌體更新 5 秒；PC 電源指令（關機、重開、睡眠）讓 PC 離線 6 秒。
- `SocketBackend`（`src/model/SocketBackend.*`）實作同一個 `IBackend`：`riserbot-frontend --backend socket[=路徑]`（預設 `/run/riserbot/frontend.sock`），由 `main.cpp` 的 50 ms 計時器呼叫 `poll()`，沒有執行緒。協定細節見檔頭註解；測試是 `test/tst_socketbackend.cpp`。指令名稱要與 `external/contracts` 一致（例如 `pc.shutdown`，不是 `pc.power`）。
- `network.status` 不帶 IP：socket 模式由 `util/LocalIp` 讀本機網卡（Pi 用 `getifaddrs`，Windows 用主機名查詢），與 Qt 版相同；`pc.history` Qt 版也只存不用，所以沒搬。
- 數字型設定（`weather.lat/lon`）用 `SettingValue::Type::Double`；Connection token 是唯寫：送 `settings.set agent.token`（socket 會變成 `config.set`，記錄檔遮蔽），只收回 `agent.tokenSet` 旗標。
- mock 設定存檔：預設 `%APPDATA%/riserbot-frontend/settings.json`（Linux `~/.config/riserbot-frontend/`），`--settings <檔案>` 指定；socket 模式的設定由 riserbotd 保管。

## 已知限制

- 與 Qt 版逐頁對照過版面（Home / PC / Apps / Modules / Others / Weather / Calendar / Pomodoro 設定 / 設定各分類 / 快速面板 / 電源選單 / 確認對話框，皆為 PC mock、800x480 離屏截圖）。
- Licences 全文由 `LicenseViewModel` 從檔案讀取（`licenses/`、`fonts/licenses/`、`external/ui-common/fonts/licenses/`，路徑以編譯時的 `RB_REPO_DIR` 為根）；部署到 Pi 要把這些檔案一起放上去並改根目錄。
- 頁面換頁用連續的 `pos`（走最短方向），第 5 頁到第 1 頁會接著滑動；只在 PC 驗證公式，動畫手感未實機驗證。
- 在 layout 裡的元件若要「撐滿」必須明確給 stretch 與 preferred size；PillSlider 預設固定 40 px，快速面板用 `fill: true`。

- Debug log 一行一筆、過長會截斷（沒有換行）；永遠跟著最新一行（不會停在使用者捲動的位置）。
- Quick panel 的下滑手勢與 Debug log 的鍵盤退格都只用合成事件/headless 驗證，觸控與實機手感未驗證。

- 只在 PC（Windows MSVC，PC mock）驗證過。**尚未在 CM4 驗證**：KMS 後端為實驗性，觸控、中文字型、動畫與滑動手勢流暢度都要實機確認。
- 滑動換頁（`SwipeGestureHandler`）只用合成事件驗證過；觸控螢幕上的手感、與滑桿拖曳的衝突（已用 `Nav.locked` 避開）要實機確認。
- `ProgressRing` 是圓環加漸層（`@conic-gradient`）；Qt 版 `Card` 的 `progress` 外框沒有任何卡片在用，所以沒做。
- 時鐘字型的數字高度與垂直偏移（`digitShift`）以 Qt 的 `QFontMetricsF` 量好寫成常數（`theme.slint` 的 `clock-digit-h/shift`）；換字型檔要重量。
- 字型與資源目前以「絕對路徑」嵌入（Slint 預設）；部署到 Pi 前要改成相對路徑或內嵌資源。
- 授權：嵌入式使用 Slint 需整個產品以 GPLv3 開源。

## 翻譯（zh_TW）

- 來源是 `i18n/riserbot_zh_TW.ts`（沿用 Qt 版的翻譯檔，Qt 版已移除，之後新字串寫在 gen-i18n.js 的 `EXTRA`）。`node scripts/gen-i18n.js`（在 repo 根目錄執行）掃描 `.slint` 的 `@tr("…")` 與 C++ 的 `rb::tr/trf("…")`，用英文原文對照 .ts（`%1` 換成 `{}`），產生 `i18n/zh_TW/LC_MESSAGES/rb_ui.po`（編進 `.slint` 的 `@tr`）與 `src/util/generated/zh_TW.inc`（C++ 的 `rb::tr`）。Qt 版沒有的字串寫在 gen-i18n.js 的 `EXTRA`，沒有翻譯的會在輸出列出 `MISSING`。
- 新增字串：Slint 用 `@tr("…")`，ViewModel 用 `rb::tr("…")`（要代入用 `rb::trf("… {}", 值)`，第一個參數必須是字串字面值），再跑一次 gen-i18n。ViewModel 的文字要在語言改變時重畫：`rb::onLocaleChanged(...)`。
- 語言跟 `locale` 設定走（`SettingsViewModel` 呼叫 `rb::setLocale`，`main.cpp` 再 `slint::select_bundled_translation`）。日期、星期的 zh_TW 格式在 `util/TimeFormat.cpp`。`--lang zh_TW` 讓 mock 直接用中文（會寫進設定檔）。
- 預編 SDK 沒開 gettext 與 experimental，所以沒有執行期翻譯器，只用編譯期內嵌的 .po。
- 螢幕縮放：UI 以 800×480 邏輯像素設計。Pi（`SLINT_BACKEND=linuxkms`）啟動時 `util/ScreenScale` 讀 `/sys/class/drm/card*-*/` 已連線輸出的第一個（偏好）模式，設 `SLINT_SCALE_FACTOR = min(寬/800, 高/480)`（限 0.5–4，接近 1 就不縮放），所有 px 一起放大；長寬比不是 5:3 時多出的空間由彈性版面吃掉。已設 `SLINT_SCALE_FACTOR` 時尊重它；PC 視窗與截圖不縮放。**未在實機驗證**（只有倍率計算有單元測試 `tst_screenscale`）。
- 中文字型：沒有內嵌。Windows 用系統字型遞補；Pi 要有 WenQuanYi Micro Hei（riserbot-os 的 wqy-microhei 套件）。

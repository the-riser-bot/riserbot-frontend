# Slint 前端開發指南（slint-prototype 分支）

`slint/` 是用 C++17 與 Slint 1.18 寫的 RiserBot UI 原型，不依賴 Qt，與 `../` 的 Qt 版各自獨立編譯。
目前只有 Home 頁：時鐘卡與 Pomodoro 卡，後端是 `MockBackend`。

## MVVM 對應

| 層 | 位置 | 負責 |
|---|---|---|
| View | `slint/ui/**/*.slint` | 畫面。只讀 `viewmodels.slint` 的 `in` 屬性，使用者操作只觸發 callback |
| ViewModel | `slint/src/*ViewModel.{h,cpp}` | 把後端狀態整理成畫面要的值（文字、0..1 進度），並把 callback 轉成後端指令 |
| Model | `slint/src/Backend.h`、`MockBackend.*` | `IBackend`：`command()` 下指令，listener 收狀態。Pi 上由 socket client 實作 |

資料流：`View callback → ViewModel → IBackend.command()`；`IBackend listener → ViewModel → View 屬性`。
命名：Slint 的 global 叫 `XxxVM`，C++ 類別叫 `XxxViewModel`（同名會與產生的標頭衝突）。

## 建置與執行（Windows, MSVC）

需要 Slint C++ 預編譯包（本機放在 `C:/Tools/slint-sdk`）、CMake、Ninja。在「x64 Native Tools」命令列：

```
cmake -S slint -B slint/build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=C:/Tools/slint-sdk
cmake --build slint/build
slint\build\tst_mockbackend.exe
slint\build\riserbot-slint.exe            :: --exit-after 3000 會自動結束
```

Linux / Pi 用對應平台的預編譯包（`Slint-cpp-1.18.1-Linux-*.tar.gz`，含 KMS 與 libinput 後端），把 `CMAKE_PREFIX_PATH` 指到解壓目錄。

## 新增或修改 UI

1. **改外觀**：只改 `.slint`，不需動 C++。顏色、間距用 `Theme`（`ui/theme.slint`），不要寫死。
2. **新元件**：放 `ui/components/xxx.slint`，用 `export component`；先看 `Card`、`RbButton`、`ProgressRing` 有沒有能重用。
3. **新頁面**：放 `ui/pages/xxx.slint`，再在 `ui/app.slint` 的 `MainWindow` 裡加進去。
4. **新字串**：一律 `@tr("...")`，不要在 C++ 組合要翻譯的文字。
5. **畫面需要新資料**：先走下一節，再在 `viewmodels.slint` 加屬性。

## 新增一項功能（含後端）

以「Weather」為例，依序做：

1. **協定**：欄位與指令先改 riserbot-contracts 的 schema（見 AGENTS.md），不要在這裡自創。
2. **Model**：在 `Backend.h` 加 `WeatherSnapshot` 與 `setWeatherListener()`；若有指令，沿用 `command("weather.xxx")`。
3. **Mock**：在 `MockBackend` 實作並 publish，這樣 PC 上不用 Pi 就能看到。
4. **viewmodels.slint**：新增 `export global WeatherVM { in property ...; callback ...; }`，並在 `app.slint` 的 `export { ... } from` 加上它。
5. **ViewModel**：新增 `WeatherViewModel.{h,cpp}`（檔案開頭要有流程圖註解），格式化後寫入 `ui.global<WeatherVM>()`，callback 轉成 `backend.command(...)`；在 `CMakeLists.txt` 的 `riserbot-slint` 加入來源，在 `main.cpp` 建立實例。
6. **View**：寫 `.slint` 畫面，綁定 `WeatherVM`。
7. **測試**：Model 邏輯加到 `tests/tst_*.cpp`（不依賴 Slint，用 `ctest` 跑）。

## 修改後端

- 狀態機與指令名稱在 `MockBackend.cpp`，`tst_mockbackend.cpp` 是規格。改行為時先改測試。
- 之後的 socket client（NDJSON，與 `riserbotd` 通訊）要實作同一個 `IBackend`，ViewModel 與 View 不需更動。

## 已知限制（原型）

- 只在 PC（Windows MSVC，PC mock）驗證過。**尚未在 CM4 驗證**：KMS 後端為實驗性，觸控、中文字型、動畫流暢度都要實機確認。
- `ProgressRing` 是實線；Qt 版 `TrackTimer` 的虛線效果未做（待確認 Slint `Path` 的 dash 支援）。
- 色彩是暫時值，之後應由 riserbot-ui-common 產生。
- 翻譯檔（`.po`）尚未建立；`@tr` 字串目前顯示英文原文。
- 授權：Slint 嵌入式使用需整個產品以 GPLv3 開源。

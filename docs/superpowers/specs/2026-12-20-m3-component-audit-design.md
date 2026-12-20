# Material 3 元件比對與改進（設計文件）

日期：2026-12-20　參考：https://m3.material.io/　範圍：`src/view/` 共用元件、對話框、Quick panel Chip、`theme.slint`
未涵蓋：各頁面（Home、Weather、Settings…）與導覽列，之後另做一輪。

## 目的與限制

- 目的：讓 800×480 觸控 UI 更貼近 M3 規格（形狀、字型、狀態層、動態、觸控尺寸）。
- 不改：調色盤、圖示、字型檔（來自 `external/ui-common`，不得複製回本 repo；顏色角色缺口需到 ui-common 處理）。
- 不做：頁面版面重排、新功能。
- 驗證：PC mock，`scripts/shot.sh` 截圖與 `ctest`（`ui_check`）。**尚未在實機驗證。**
- 執行方式：使用者指示全部由 agent 實作（AGENTS.md「just do it」），完成後先交截圖給使用者確認。

## 作法（已選）

先建立 token（形狀、字型、動態、狀態層），再讓元件引用 token，最後處理個別元件細節。
替代方案：逐元件各自改（會繼續散落寫死的數值，不採用）。

## 共用 token（`theme.slint`）

| # | 現況 | M3 規格 | 級 |
|---|---|---|---|
| T1 | 圓角寫死：16px×13、8px×6、12px×4；僅一個 `radius: 8px` | 形狀階層 4/8/12/16/28/full | A |
| T2 | 字級寫死（14px×11，另有 11/12/13/22/24），無字重 | 字級階層；按鈕與標題 500 字重 | A |
| T3 | 動畫 100~250ms，easing 預設/ease-out，只有 1 處 `animate background` | cubic-bezier(0.2,0,0,1)，200~500ms | B |
| T4 | 沒有 `on-error`、`error-container` | 錯誤色成對使用（若 Palette 沒有，需到 ui-common） | A |
| T5 | 按下狀態層不一：多數 0.10，SettingItem/OSK 0.12，TileButton 無 | 一律 10% | A |

T2 前置：確認 Google Sans Flex 在 Slint 能否調字重。

## 元件

| 元件 | 差距 | 級 |
|---|---|---|
| Card | 圓角 8px（應 12px）；填色卡片多了 hairline 邊框（M3 沒有） | A |
| RbButton | danger 文字色用 `surface`，應為 on-error；無 outlined 變體；文字 15px 無字重（應 14px/500）；停用用整體 opacity 0.38（M3：容器 12%、內容 38%） | A/B |
| TileButton | 有 hairline 邊框；按下只換底色，無狀態層 | A |
| PillSlider | 缺端點 handle（4px 直條）與填充/空白間隙，拖曳時看不到把手 | B |
| RbSwitch | off 的 track 用 surface-container-high（應 highest）；只動畫 x，無顏色/大小過渡；按下 thumb 不放大到 28px | B |
| SettingItem | 按下 12%（應 10%，見 T5）；其餘符合 | A |
| SettingHeader | 14px primary 無字重（應 label-large 500） | B |
| DialogSurface | scrim 黑 60%（應 32%）；無進場動畫；內文到按鈕間距 16px（應 24px） | A/B |
| ConfirmDialog | 確認鈕為實心 error 填色；M3 動作為文字按鈕 | B |
| AppScreen | 返回鈕寬 40px（< 48px）；chevron-left 應為 arrow_back；返回鈕無按下回饋 | A |
| AppScreen（待決） | 標題列 52px（M3 64px，因螢幕 480px 建議保留）；標題旁 primary 圖示非 M3 | B |
| PageDots | 觸控格 28px 寬（< 48px）；動畫 100ms 偏短 | B |
| ProgressRing（待決） | 漸層是專案選擇（M3 單色）；M3 指示線與軌道間有間隙 | B |
| Quick panel Chip | 圓角 16px（應 8px）；邊框 outline-variant（應 outline） | A |
| OnScreenKeyboard | M3 無規格，不比對 | — |

「待決」兩項保持現狀，除非使用者另行指示。

## 實作順序

1. Token（T1、T2、T3、T5；T4 視 Palette 而定）。
2. 元件改引用 token，並修 A 級項目。
3. B 級項目（PillSlider handle、Switch 動畫、Dialog 進場動畫、PageDots 觸控格）。
4. 每個階段後截圖（`scripts/shot.sh`），並跑 `ctest`；全部完成後交使用者確認。

## 成功標準

- 圓角、字級、動畫時間不再有寫死數值（OSK 與時鐘字型除外）。
- 所有可點元素觸控目標 ≥ 48px。
- 既有 `ui_check` 點擊測試通過；既有功能與版面不變。
- 文件同步：`docs/ui-guide.md` 補 token 說明；記錄驗證環境為 PC mock。

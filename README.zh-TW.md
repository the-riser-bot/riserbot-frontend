# riserbot-frontend

[English](README.md) | 繁體中文

[RiserBot](https://github.com/the-riser-bot/riserbot)（以 Raspberry Pi CM4 做成的螢幕增高架桌面助理）的觸控介面。C++17 與 [Slint](https://slint.dev)（MVVM）：`.slint` View、C++ ViewModel、含 mock 與 socket 後端的 Model 層。以 800×480 設計。

透過本機 Unix socket（`/run/riserbot/frontend.sock`，NDJSON）與後端 [riserbot-backend](https://github.com/the-riser-bot/riserbot-backend) 溝通。在 PC 上用內建 mock 後端執行，不需要 Pi。

## 取得程式碼

```bash
git clone --recursive https://github.com/the-riser-bot/riserbot-frontend.git
```

忘了 `--recursive`：`git submodule update --init`。`external/contracts` 是通訊協定 schema，`external/ui-common` 是與桌面端共用的色盤、圖示與字型。

## 在 PC 建置與執行

需要 CMake 3.21+、Ninja 與 Slint C++ SDK 1.18（預編譯包；沒有的話 CMake 會從原始碼編 Slint，需要 Rust）。

Linux：
```bash
export SLINT_DIR=/path/to/slint-sdk    # 選用：解壓後的預編譯包
scripts/dev.sh                         # 建置並執行
scripts/dev.sh -- --lang zh_TW         # -- 後面交給 app
scripts/dev.sh -n                      # 只建置
```

Windows（PowerShell、MSVC；SDK 預設 `C:/Tools/slint-sdk`）：
```powershell
powershell -File scripts/build.ps1 -Sdk C:/Tools/slint-sdk
.\build\windows\riserbot-frontend.exe --lang zh_TW
```

常用參數：`--screen`、`--section`、`--quick`、`--dialog`、`--lang en|zh_TW|zh_CN`、`--backend socket[=path]`、`--snapshot <png>`（離屏截圖）、`--settings <json>`。

## 測試

```bash
ctest --test-dir build/linux --output-on-failure   # 單元測試與無視窗 UI 檢查
scripts/shot.sh build/a.png --screen weather       # 單張截圖
scripts/check.sh                                   # 測試 + 兩種語言所有畫面截圖
```

UI 檢查用 Slint testing backend（合成點擊，不開視窗，不動真實滑鼠鍵盤）。

## 部署到 Pi

先用 [riserbot-device](https://github.com/the-riser-bot/riserbot-device) 的 `setup-pi.sh` 設定 Pi，然後：
```bash
PI_HOST=riserbot.local PI_USER=pi scripts/deploy.sh --run    # 同步原始碼、在 Pi 上建置並執行（linuxkms）
scripts/deploy.sh --debug                                    # 用 gdbserver 啟動
```
尚未在實機驗證。

## 目錄

`src/view`（.slint 畫面）、`src/viewmodel`（C++ ViewModel）、`src/model`（IBackend、mock、socket）、`src/util`、`test`、`i18n`、`fonts` / `licenses` / `images`、`scripts`。開發指南：[前端指南](https://the-riser-bot.github.io/riserbot-doc/zh_TW/dev/frontend/)。計畫、UI 設計、程式風格、更新日誌在[文件網站](https://the-riser-bot.github.io/riserbot-doc/zh_TW/)；貢獻規則見 [AGENTS.md](AGENTS.md)。

## 授權

使用 Slint 的 GPL-3.0，本專案因此以相同條款開源。第三方字型與圖示授權見「設定 → 授權」與 `licenses/`、`fonts/licenses/`。

# riserbot-frontend

[English](README.md) | 繁體中文

[RiserBot](https://github.com/the-riser-bot/riserbot)（以 Raspberry Pi CM4 做成的螢幕增高架桌面助理）的觸控介面。Qt 6 Quick：QML View + C++ ViewModel（MVVM），以 800×480 設計並依面板縮放，在 Pi 上用 eglfs 執行。

透過本機 Unix socket（`/run/riserbot/frontend.sock`，NDJSON）和後端 [riserbot-backend](https://github.com/the-riser-bot/riserbot-backend) 溝通。在 PC 上用內建的 mock 後端執行，不需要 Pi。

## 取得原始碼

```bash
git clone --recursive https://github.com/the-riser-bot/riserbot-frontend.git
```

clone 時沒加 `--recursive`：執行 `git submodule update --init`。

| Submodule | Repo | 用途 |
|---|---|---|
| `external/contracts` | [riserbot-contracts](https://github.com/the-riser-bot/riserbot-contracts) | 協定的 JSON schema（只供參考，不參與編譯） |
| `external/ui-common` | [riserbot-ui-common](https://github.com/the-riser-bot/riserbot-ui-common) | 配色、圖示、內文與圖示字型、`Singleton.h`（與桌面端共用） |

## 在 PC 上建置與執行

需要 Qt 6.5+（以 6.8.3 驗證）、CMake 3.21+、Ninja。

Linux：
```bash
export CMAKE_PREFIX_PATH=/path/to/Qt/6.8.3/gcc_64   # Qt 不在系統路徑時才需要
scripts/dev.sh                    # 建置並執行
scripts/dev.sh -- --lang en       # -- 之後的參數交給程式
scripts/dev.sh -n                 # 只建置
```

Windows（PowerShell，Qt MinGW kit；路徑依你的安裝位置調整）：
```powershell
$qt = "C:\Compiler\Qt\6.8.3\mingw_64"
$env:PATH = "$qt\bin;C:\Compiler\Qt\Tools\mingw1310_64\bin;C:\Compiler\Qt\Tools\Ninja;C:\Compiler\Qt\Tools\CMake_64\bin;$env:PATH"
cmake -S . -B build/mingw -G Ninja "-DCMAKE_PREFIX_PATH=$qt" -DRISERBOT_BUILD_TESTS=ON
cmake --build build/mingw
.\build\mingw\riserbot-frontend.exe --lang en
```

`--help` 列出開發用參數（`--page`、`--screen`、`--theme`、`--accent`、`--offline`、`--screenshot` 等）。

## 測試

```bash
ctest --test-dir build/linux --output-on-failure   # C++ 測試（dev.sh 會開啟）
scripts/shot.sh -p 1 -l en -o build/pc_en.png      # 單一頁面截圖
scripts/check.sh                                   # 截圖矩陣、QML 警告、QML 單元測試
scripts/check.sh -l                                # 另外檢查寫死的色碼
```

## 沒有 Pi 時測試 socket 後端

`scripts/dev.sh` 也會建置 `fake-riserbotd`。一個終端機執行它，另一個執行 UI：
```bash
build/linux/fake-riserbotd --name /tmp/riserbot-test.sock
scripts/dev.sh -- --backend socket=/tmp/riserbot-test.sock
```

## 部署到 Pi

先用 [riserbot-backend](https://github.com/the-riser-bot/riserbot-backend) 的 `scripts/setup-pi.sh` 設定 Pi 一次，然後：
```bash
PI_HOST=riserbot.local PI_USER=pi scripts/deploy.sh --run    # 傳原始碼、在 Pi 上建置並執行
scripts/deploy.sh --debug                                    # 用 gdbserver 啟動
scripts/sync-sysroot.sh && scripts/deploy.sh --cross --run   # 改在 PC 交叉編譯
```

## 目錄

| 目錄 | 內容 |
|---|---|
| `src/` | C++ ViewModel、mock 後端、socket client、`main.cpp` |
| `qml/` | 畫面：`theme/`、`components/`、`pages/`、`settings/` |
| `fonts/`、`licenses/` | 首頁時鐘字型與授權全文（內文與圖示字型在 `external/ui-common`） |
| `i18n/` | `riserbot_zh_TW.ts`（原始字串是英文） |
| `scripts/` | 建置、截圖、檢查、部署腳本 |
| `tests/`、`tools/` | 單元測試；`fake-riserbotd` |

要改配色或新增圖示，改 [riserbot-ui-common](https://github.com/the-riser-bot/riserbot-ui-common)，再回來更新 submodule：
```bash
git submodule update --remote external/ui-common
git add external/ui-common
```

## 文件

規劃、UI 設計、coding style 與歷史紀錄在 [riserbot](https://github.com/the-riser-bot/riserbot) repo 的 `docs/`（`plan.md`、`frontend-plan.md`、`coding-style.md`、`history.md`）。貢獻規則見 [AGENTS.md](AGENTS.md)。

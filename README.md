# riserbot-frontend

[English](README.md) | [繁體中文](README.zh-TW.md)

The touch UI of [RiserBot](https://github.com/the-riser-bot/riserbot), a monitor-riser desktop assistant built around a Raspberry Pi CM4. C++17 and [Slint](https://slint.dev) (MVVM): `.slint` views, C++ ViewModels, a model layer with a mock and a socket backend. Designed at 800×480.

It talks to the backend, [riserbot-backend](https://github.com/the-riser-bot/riserbot-backend), over a local Unix socket (`/run/riserbot/frontend.sock`, NDJSON). On a PC it runs with a built-in mock backend, so no Pi is needed.

## Get the code

```bash
git clone --recursive https://github.com/the-riser-bot/riserbot-frontend.git
```

Already cloned without `--recursive`? Run `git submodule update --init`.

| Submodule | Repo | Used for |
|---|---|---|
| `external/contracts` | [riserbot-contracts](https://github.com/the-riser-bot/riserbot-contracts) | JSON schemas of the protocol (reference only, not compiled) |
| `external/ui-common` | [riserbot-ui-common](https://github.com/the-riser-bot/riserbot-ui-common) | Colour palette, icons, UI and icon fonts (shared with the desktop app) |

## Build and run on a PC

Needs CMake 3.21+, Ninja and the Slint C++ SDK 1.18 (prebuilt package; without one CMake builds Slint from source, which needs Rust).

Linux:
```bash
export SLINT_DIR=/path/to/slint-sdk    # optional: the unpacked prebuilt SDK
scripts/dev.sh                         # build and run
scripts/dev.sh -- --lang zh_TW         # arguments after -- go to the app
scripts/dev.sh -n                      # build only
```

Windows (PowerShell, MSVC; the SDK path defaults to `C:/Tools/slint-sdk`):
```powershell
powershell -File scripts/build.ps1 -Sdk C:/Tools/slint-sdk
.\build\windows\riserbot-frontend.exe --lang en
```

Useful options: `--screen weather|calendar|settings|pomodoro|debuglog|pc|apps|modules|others`, `--section 0..7`, `--quick`, `--dialog power|confirm|password`, `--lang en|zh_TW|zh_CN`, `--backend socket[=path]`, `--snapshot <png>` (off-screen screenshot), `--settings <json>`.

## Test

```bash
ctest --test-dir build/linux --output-on-failure   # unit tests and the headless UI check
scripts/shot.sh build/a.png --screen weather       # one screenshot
scripts/check.sh                                   # tests + screenshots of every screen in both languages
```

The UI check uses Slint's testing backend (synthetic clicks, no window, no real mouse or keyboard).

## Deploy to the Pi

Set up the Pi once with `setup-pi.sh` from [riserbot-device](https://github.com/the-riser-bot/riserbot-device), then:
```bash
PI_HOST=riserbot.local PI_USER=pi scripts/deploy.sh --run    # copy the sources, build on the Pi, run (linuxkms)
scripts/deploy.sh --debug                                    # start under gdbserver
scripts/deploy.sh --cross --run                              # cross-compile on the PC (needs g++-aarch64-linux-gnu and the arm64 Slint SDK from riserbot/scripts/setup-dev.sh --sdk-arch arm64), copy only the binary
```
Not yet verified on real hardware.

## Directories

| Directory | Contents |
|---|---|
| `src/view/` | Views (`.slint`): `theme`, `components/`, `pages/`, `generated/` |
| `src/viewmodel/` | C++ ViewModels and `viewmodels.slint` (the globals the views read) |
| `src/model/` | `IBackend`, mock backend, socket backend, JSON, debug log (no Slint) |
| `src/util/`, `src/main.cpp` | Time, IP and translation helpers; wiring |
| `test/` | Unit tests and the headless UI check |
| `i18n/` | `riserbot_zh_TW.ts` and `zh_CN.json` (translation sources) and the generated `.po` |
| `fonts/`, `licenses/`, `images/` | Clock fonts, licence texts, logo (UI and icon fonts are in `external/ui-common`) |
| `scripts/` | Build, run, screenshot, check, deploy, code generators |

Developer guide (adding a page, a setting, a backend call): [docs/ui-guide.md](docs/ui-guide.md).

To change colours or add an icon, edit [riserbot-ui-common](https://github.com/the-riser-bot/riserbot-ui-common), update the submodule, then run `node scripts/gen-theme.js`.

## Licence

Slint is used under GPL-3.0; the product is therefore open source under the same terms. Third-party fonts and icons: see Settings → Licences and `licenses/`, `fonts/licenses/`.

## Documentation

The plan, UI design, coding style and history are in the [riserbot](https://github.com/the-riser-bot/riserbot) repo, folder `docs/` (`plan.md`, `frontend-plan.md`, `coding-style.md`, `history.md`). Contributor rules: [AGENTS.md](AGENTS.md).

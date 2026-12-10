# riserbot-frontend

[English](README.md) | [繁體中文](README.zh-TW.md)

The touch UI of [RiserBot](https://github.com/the-riser-bot/riserbot), a monitor-riser desktop assistant built around a Raspberry Pi CM4. Qt 6 Quick: QML views + C++ ViewModels (MVVM), designed at 800×480 and scaled to the panel, eglfs on the Pi.

It talks to the backend, [riserbot-backend](https://github.com/the-riser-bot/riserbot-backend), over a local Unix socket (`/run/riserbot/frontend.sock`, NDJSON). On a PC it runs with a built-in mock backend, so no Pi is needed.

## Get the code

```bash
git clone --recursive https://github.com/the-riser-bot/riserbot-frontend.git
```

Already cloned without `--recursive`? Run `git submodule update --init`.

| Submodule | Repo | Used for |
|---|---|---|
| `external/contracts` | [riserbot-contracts](https://github.com/the-riser-bot/riserbot-contracts) | JSON schemas of the protocol (reference only, not compiled) |
| `external/ui-common` | [riserbot-ui-common](https://github.com/the-riser-bot/riserbot-ui-common) | Colour palette, icons, UI and icon fonts, `Singleton.h` (shared with the desktop app) |

## Build and run on a PC

Needs Qt 6.5+ (verified with 6.8.3), CMake 3.21+ and Ninja.

Linux:
```bash
export CMAKE_PREFIX_PATH=/path/to/Qt/6.8.3/gcc_64   # only if Qt is not in the system path
scripts/dev.sh                    # build and run
scripts/dev.sh -- --lang en       # arguments after -- go to the app
scripts/dev.sh -n                 # build only
```

Windows (PowerShell, Qt MinGW kit; adjust the paths to your installation):
```powershell
$qt = "C:\Compiler\Qt\6.8.3\mingw_64"
$env:PATH = "$qt\bin;C:\Compiler\Qt\Tools\mingw1310_64\bin;C:\Compiler\Qt\Tools\Ninja;C:\Compiler\Qt\Tools\CMake_64\bin;$env:PATH"
cmake -S . -B build/mingw -G Ninja "-DCMAKE_PREFIX_PATH=$qt" -DRISERBOT_BUILD_TESTS=ON
cmake --build build/mingw
.\build\mingw\riserbot-frontend.exe --lang en
```

`--help` lists the development options (`--page`, `--screen`, `--theme`, `--accent`, `--offline`, `--screenshot`, ...).

## Test

```bash
ctest --test-dir build/linux --output-on-failure   # C++ tests (dev.sh turns them on)
scripts/shot.sh -p 1 -l en -o build/pc_en.png      # screenshot of one page
scripts/check.sh                                   # screenshot matrix, QML warnings, QML unit tests
scripts/check.sh -l                                # also lint for hard-coded colours
```

## Try the socket backend without a Pi

`scripts/dev.sh` also builds `fake-riserbotd`. Run it in one terminal and the UI in another:
```bash
build/linux/fake-riserbotd --name /tmp/riserbot-test.sock
scripts/dev.sh -- --backend socket=/tmp/riserbot-test.sock
```

## Deploy to the Pi

Set up the Pi once with `scripts/setup-pi.sh` from [riserbot-backend](https://github.com/the-riser-bot/riserbot-backend), then:
```bash
PI_HOST=riserbot.local PI_USER=pi scripts/deploy.sh --run    # copy the sources, build on the Pi, run
scripts/deploy.sh --debug                                    # start under gdbserver
scripts/sync-sysroot.sh && scripts/deploy.sh --cross --run   # cross-compile on the PC instead
```

## Directories

| Directory | Contents |
|---|---|
| `src/` | C++ ViewModels, mock backend, socket client, `main.cpp` |
| `qml/` | Views: `theme/`, `components/`, `pages/`, `settings/` |
| `fonts/`, `licenses/` | Home clock fonts and licence texts (UI and icon fonts are in `external/ui-common`) |
| `i18n/` | `riserbot_zh_TW.ts` (English is the source text) |
| `scripts/` | Build, screenshot, check and deploy scripts |
| `tests/`, `tools/` | Unit tests; `fake-riserbotd` |

To change colours or add an icon, edit [riserbot-ui-common](https://github.com/the-riser-bot/riserbot-ui-common), then update the submodule here:
```bash
git submodule update --remote external/ui-common
git add external/ui-common
```

## Documentation

The plan, UI design, coding style and history are in the [riserbot](https://github.com/the-riser-bot/riserbot) repo, folder `docs/` (`plan.md`, `frontend-plan.md`, `coding-style.md`, `history.md`). Contributor rules: [AGENTS.md](AGENTS.md).

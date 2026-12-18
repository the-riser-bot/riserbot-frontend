# AGENTS.md

riserbot-frontend: the Pi touch UI of RiserBot. C++17 + Slint (MVVM): `.slint` views, C++ ViewModels, a mock and a socket backend; it talks to `riserbotd` (riserbot-backend) over a local socket, and runs on a PC with a mock backend.
These rules apply to every contributor, human or AI.

## Read first

- How to build, test and deploy: [README.md](README.md)
- Project docs, in the [riserbot](https://github.com/the-riser-bot/riserbot) repo under `docs/`:
  `plan.md` §2–6 (architecture and specs), `frontend-plan.md` (this UI), `coding-style.md`, `history.md` (decisions and current status)

## Build and test

- Submodules first: `git submodule update --init`
- Linux: `scripts/dev.sh` (build and run), `scripts/dev.sh -n` (build only), `ctest --test-dir build/linux --output-on-failure`
- Screenshots: `scripts/shot.sh`; full smoke check: `scripts/check.sh`
- Windows: CMake commands in [README.md](README.md)

## Workflow

1. **Understand before implementing.** Read the relevant parts of plan.md; after analysis, give the options for *how* to implement it plus a recommendation.
2. **State the impact.** Check history.md and say which existing parts will change and which features may be affected.
3. **Triage who does it.** The project is also for the contributor to learn, so for every item decide the owner and say so before touching files:
   - **Simple** (about one file and a few lines: reorder a list, swap a constant, change a gesture direction or a string; no new behaviour, protocol or hardware): do **not** edit. Give the contributor the file and location, a before/after snippet, how to check it (`scripts/dev.sh`, `scripts/shot.sh`) and which doc line to update. Review it when they ask.
   - **Hard** (several files, new behaviour, platform-specific causes, protocol, hardware): the agent assesses impact, gives options and a recommendation, then implements most of it.
   - **Hand back the remainder.** Of a hard item, leave one small, self-contained piece (a new string and its translation, a doc entry, a small component, a check on real hardware) to the contributor, with the same how-to as a simple item.
   - If the contributor says "just do it" for an item, the agent does it.
4. **Small changes** (layout tweaks, text, buttons): reuse existing components; don't add a parallel implementation.
5. **Large changes** (new features, protocol, hardware interfaces): update plan.md or the schema first, then implement; UI follows MVVM.
6. **Self-review after implementing:** anything redundant? Does it follow the rules below? Can it be simpler?
7. **Stop on problems.** Report what happened and offer two choices: continue (list the ways and let the contributor pick) or stop for now (commit progress and record the problem).

## Where to change things

- Protocol: only edit schemas in [riserbot-contracts](https://github.com/the-riser-bot/riserbot-contracts) (here: `external/contracts/`), then update the submodule; UI, backend and desktop implement from them.
- Palette, icons, UI / icon fonts and `Singleton.h`: [riserbot-ui-common](https://github.com/the-riser-bot/riserbot-ui-common) (here: `external/ui-common/`). The desktop app uses them too. Never copy them back into this repo.
- State is sent as codes; text is translated with `@tr()` in `.slint` and `rb::tr()` in ViewModels. Add the zh_TW text and run `node scripts/gen-i18n.js` (see docs/ui-guide.md) with every new string.
- Verify the UI on PC with the mock backend.
- Settings and secrets live in `/etc/riserbot/config.json` on the Pi; never put them in code or commits.

## Coding style

Follow `docs/coding-style.md` in the [riserbot](https://github.com/the-riser-bot/riserbot) repo: file layout (`.h`/`.cpp`), naming, formatting, and comments (every source file starts with a flowchart). .slint follows the existing files; developer guide: docs/ui-guide.md.

## Ground rules

- Current contracts are plan.md and riserbot-contracts; history.md is a record, not requirements.
- List settings that are "stored but not yet effective" and anything not verified on real hardware; don't call them done.
- A commit title is not proof of verification; record results in history.md with the environment (PC mock / Pi hardware).
- Check licences before adding libraries, fonts or assets.
- When behaviour changes, update the matching doc in the same change.
- One commit per finished item when a request has several items.

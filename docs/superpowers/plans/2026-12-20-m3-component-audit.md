# M3 Component Audit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring the shared Slint components in line with Material 3 (shape, type, motion, state layers, touch targets) without changing layout or features.

**Architecture:** Add shape/type/motion/state tokens to the `Theme` global, then make components reference them and fix the per-component gaps from the spec. Palette, icons and fonts (ui-common) are untouched.

**Tech Stack:** Slint 1.18 (`.slint`), C++17 `ui_check` click tests, `scripts/shot.sh` screenshots (PC mock backend).

**Spec:** [docs/superpowers/specs/2026-12-20-m3-component-audit-design.md](../specs/2026-12-20-m3-component-audit-design.md)

## Global Constraints

- Do not edit `src/view/generated/*` or `external/ui-common/*`.
- Only `Palette.c` roles that exist: `on-error`, `error-container`, `on-error-container` are already in `Colors`; just expose them in `Theme`.
- Pressed state layer opacity is 0.10 everywhere; touch targets of tappable elements are at least 48px.
- Layout and behaviour of every page stay as they are; clock-font code and OnScreenKeyboard sizes are not tokenised.
- "Pending decision" items (AppScreen bar height and title icon, ProgressRing gradient) stay unchanged.
- No new `@tr()` strings. Verified on PC mock only; do not claim hardware verification. No git commits unless the user asks.
- Run `scripts/dev.sh -n` before screenshots/tests; compile errors in `.slint` fail that build.

## Review Focus

- Light theme and every accent (`--settings` JSON with `appearance`): tokens and state layers must stay readable in both themes.
- Disabled controls (`enabled: false`): dimmed, no press feedback, no callback.
- PillSlider at 0 and 100 and while dragging: handle stays inside the track, value still commits once on release.
- Dialog opened and dismissed repeatedly: the enter animation restarts and never leaves the surface half-scaled.
- Long labels (zh_TW, `--lang zh_TW`) in buttons, tiles, chips: still elided, no overflow after font/weight change.

---

### Task 1: Baseline and tokens

**Files:**
- Modify: `src/view/theme.slint`
- Create (output only): `build/shots/m3-before/*.png`

**Interfaces:**
- Produces (in `Theme`, `out property`): `shape-xs/sm/md/lg/xl` (`length`: 4/8/12/16/28px), `shape-full` (`length`: 1000px); `on-error`, `error-container`, `ink-error-container` (`color`); `state-pressed` (`float` 0.10), `state-disabled` (`float` 0.38); `motion-fast`, `motion-medium`, `motion-slow` (`duration`: 150/300/500ms); `easing-standard` (`easing`, `cubic-bezier(0.2, 0, 0, 1)`). Type tokens in Step 3.
- Keep `radius` and `gap`; `radius` becomes `shape-md`.

- [ ] **Step 1: Capture baseline screenshots**

Run `scripts/dev.sh -n`, then `scripts/shot.sh build/shots/m3-before/<name>.png <args>` for: home (no args), `--screen settings --section 0..7`, `--screen weather`, `--screen calendar`, `--screen pomodoro`, `--screen debuglog`, `--screen pc`, `--screen apps`, `--screen modules`, `--screen others`, `--quick`, `--dialog power`, `--dialog confirm`, `--dialog password`. Also one light-theme shot of home and settings via `--settings` with appearance set to light.
Expected: all PNGs written, no "Not built" error.

- [ ] **Step 2: Check font weight support**

Build a throwaway Text with `font-weight: 500` in a scratch edit of one label, shot it, and compare with the baseline. Record whether the weight visibly changes. If it does not, drop weight from the type tokens and from every later "500" item (note it in the final report). Revert the scratch edit.

- [ ] **Step 3: Add the tokens to `Theme`**

Type tokens: `label-large-size` 14px, `label-medium-size` 12px, `label-small-size` 11px, `body-large-size` 16px, `body-medium-size` 14px, `title-medium-size` 16px, `title-large-size` 22px, `headline-small-size` 24px, plus `weight-medium` (int 500) if Step 2 passes. Add the shape, state, motion, easing and error tokens from Interfaces.

- [ ] **Step 4: Verify**

Run `scripts/dev.sh -n` (compiles) and `ctest --test-dir build/linux --output-on-failure`.
Expected: build OK, all tests pass, screenshots unchanged (tokens not yet used).

### Task 2: Components use the tokens, A-level fixes

**Files:**
- Modify: `src/view/components/{card,rb-button,tile-button,setting-item,dialog-surface,app-screen,on-screen-keyboard}.slint`, `src/view/dialogs.slint`, `src/view/quick-panel.slint`, `src/view/theme.slint`, other `.slint` files from the grep in Step 1

**Interfaces:**
- Consumes: Task 1 tokens.

- [ ] **Step 1: Replace literals with tokens**

`grep -rn "border-radius:\|font-size:\|duration:" src/view` and replace values that match a token (16px→`shape-lg`, 8px→`shape-sm`, 12px→`shape-md`, 28px→`shape-xl`; sizes in the type table; durations to `motion-*` with `easing-standard`). Leave clock fonts, OSK sizes, and one-off sizes (11/13/30/44px, 3/4/5px dots and bars) as they are.

- [ ] **Step 2: Fix the A-level component items**

- Card: radius `shape-md`; remove the hairline border (`border-width` 0). `Theme.hairline` stays if other files use it.
- RbButton: `danger` text colour `Theme.on-error`; disabled = container at `state-disabled` ×0.32 equivalent (container 12% of ink, content 38%) instead of whole-element opacity; press layer `state-pressed`.
- TileButton: remove the hairline border; add a press state layer (ink at `state-pressed`) instead of switching background.
- SettingItem: press layer 0.12 → `state-pressed`. OSK key press layer → `state-pressed`.
- DialogSurface: `Theme.scrim` becomes `#00000052` (32%); body-to-actions spacing 24px in `ConfirmDialog`.
- AppScreen: back button width 48px (touch ≥ 48px), icon `Icons.arrow-back` (add to `scripts/gen-theme.js` input only if missing from `generated/icons.slint`; if missing use the nearest existing arrow and report), press layer on the back button.
- Quick panel `Chip`: radius `shape-sm`, border `Theme.outline`.

- [ ] **Step 3: Verify**

Run `scripts/dev.sh -n`, `ctest --test-dir build/linux --output-on-failure`, then re-shoot the Task 1 set into `build/shots/m3-after-a/`.
Expected: build and tests pass; diff the PNGs against `m3-before` by eye: only the intended items changed (squarer-to-rounder cards, no hairline, lighter scrim, wider back button).

### Task 3: B-level improvements

**Files:**
- Modify: `src/view/components/{pill-slider,setting-item,dialog-surface,page-dots,rb-button}.slint`, `src/view/dialogs.slint`

- [ ] **Step 1: PillSlider handle and gap**

Add a 4px-wide handle (height = track height − 8px, `Theme.primary`, vertically centred) at `fill-end + gap`, with a 6px gap between the fill and the inactive part; handle is `ink-primary-container`-contrast-safe on `secondary-container`. Handle stays within `[4px, width-4px]` at 0 and 100. `committed` still fires once on release. `level`, `committed`, `icon-clicked` signatures unchanged.

- [ ] **Step 2: RbSwitch**

Off track `surface-container-highest`; animate `background`, thumb `width` and `x` with `motion-fast` + `easing-standard`; thumb grows to 28px while the row is pressed (add `in property <bool> pressed` fed from `SettingItem`'s `touch.pressed`).

- [ ] **Step 3: Dialog and list details**

`DialogSurface`: enter animation, opacity 0→1 and surface `transform-scale` 0.92→1 over `motion-medium`, restarts each time the dialog is created. `SettingHeader`: label-large size and weight-medium (if Task 1 Step 2 passed). `ConfirmDialog`: confirm button becomes a flat button with `Theme.error` text (new `RbButton` property `danger-text` or reuse `flat` with an `ink` override; one mechanism, no parallel button). `PageDots`: each cell 48px wide, animation `motion-fast`. `RbButton`: add `outlined: bool` (1px `Theme.outline` border, transparent background, primary text); label-large size and weight-medium.

- [ ] **Step 4: Verify**

Run `scripts/dev.sh -n` and `ctest --test-dir build/linux --output-on-failure`; add one `ui_check.cpp` case: a slider tapped at 0 and at 100 commits 0 and 100, and a switch row toggles once per tap. Re-shoot the set (including `--lang zh_TW` for home, settings, quick panel) into `build/shots/m3-after-b/`.
Expected: tests pass; no clipped or overflowing zh_TW labels.

### Task 4: Docs and hand-off

**Files:**
- Modify: `docs/ui-guide.md`

- [ ] **Step 1: Document**

Add a short "Theme tokens" section to `docs/ui-guide.md` (shape, type, motion, state; where to use them) and note "verified on PC mock only; not on hardware". List the pending-decision items as not changed.

- [ ] **Step 2: Final check and screenshots for the user**

Run `scripts/check.sh` (ctest and all-screen screenshots). Report the paths of `m3-before`, `m3-after-a`, `m3-after-b` and the final shots, and stop for the user's confirmation. Do not commit.
Expected: `check.sh` passes.

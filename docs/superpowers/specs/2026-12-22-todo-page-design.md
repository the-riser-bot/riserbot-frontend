# Todo page on the Pi (design)

Date: 2026-12-22. Source: riserbot-todo-frontend.md (desktop side is done and pushes `todo.list`).

## Intent
Show the desktop app's unfinished todos on the Pi, read-only, so the user can glance at what is left while away from the PC.

## Goals
- "Others" page gets a "Todo" tile that opens a full screen todo page.
- Contract, backend (riserbotd, C) and frontend (Slint + C++ MVVM) all support `todo.list`.

## Non-goals
- No add / complete / delete on the Pi (no return channel in the protocol).
- No Home card in this version.
- No re-sorting: show in received order.

## Constraints
- The source doc assumes Qt QML; the real stack is Slint + C++ ViewModels, backend in C. Follow the calendar implementation.
- AGENTS.md: schema and docs first, then implement; new strings get zh_TW and `node scripts/gen-i18n.js`; verify on PC with the mock backend; nothing is claimed verified on Pi hardware.

## Approach (chosen: mirror calendar)
Reuse the calendar pipeline end to end (batching/drop rules in `calendar.c`, `CalendarViewModel`, `calendar.slint`) rather than a new mechanism. Alternatives (a generic list module, a Home card first) were rejected as more work or out of scope.

## Design
1. Contracts: `agent.schema.json` adds `todo.list` (seq, last, todos <= 50; title 1-80, priority low|normal|high|urgent, status todo|inProgress, optional dueMs >= 0, additionalProperties false); new `todo.schema.json` (riserbotd -> UI, whole list, <= 50); both READMEs get a row.
2. Backend: validate and batch `todo.list` like `calendar.events`; on `last:true` replace the cache and push to UI; send the cache when the UI connects (before `sync.done`); keep the last list when the agent disconnects; empty list is valid and clears.
3. Frontend: `TodoViewModel` (replaces the whole model, tracks "never received" vs "received empty"), `todo.slint` page, `Screen.todo`, tile in `others.slint` (5 -> 6 tiles, re-space), title/route in `app.slint`, mock backend sample data.
4. UI: each row has a priority colour bar (urgent red, high orange, normal default, low grey; unknown -> normal), single-line elided title, due time (today = time only, otherwise month/day, overdue in warning colour, hidden when no `dueMs`), "In progress" tag. Scrollable, up to 50 rows.
5. Empty states: "No data from the desktop app yet" vs "No unfinished todos".
6. i18n: page title, two empty-state lines, four priority names, "In progress", "Overdue" (zh_TW + en).
7. Docs: update riserbot-doc protocol/frontend/changelog.

## Left to the builder
Exact colours from the theme, tile layout spacing, persistence of the cache across riserbotd restarts (default: not persisted, shows the "never received" empty state).

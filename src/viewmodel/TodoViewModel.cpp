// TodoViewModel.cpp - see TodoViewModel.h.
#include "TodoViewModel.h"
#include "TimeFormat.h"
#include "app.h"
#include "I18n.h"

#include <chrono>
#include <memory>

namespace {

// Priorities the Pi knows how to colour; anything else from the desktop is shown as "normal"
bool knownPriority(const std::string &p)
{
    return p == "low" || p == "normal" || p == "high" || p == "urgent";
}

}   // namespace

TodoViewModel::TodoViewModel(MainWindow &ui, IBackend &backend) : m_ui(ui)
{
    backend.setTodoListener([this](const TodoSnapshot &s) {
        m_snapshot = s;
        refresh();
    });
    rb::onLocaleChanged([this] { refresh(); });
    m_timer.start(slint::TimerMode::Repeated, std::chrono::seconds(30), [this] { refresh(); });
}

void TodoViewModel::refresh()
{
    const std::int64_t now = rb::nowMs();
    std::vector<TodoEntry> rows;
    for (const TodoItem &t : m_snapshot.items) {
        TodoEntry e{};   // {} : Slint structs are not zero-initialised
        e.title = slint::SharedString(t.title);
        e.priority = slint::SharedString(knownPriority(t.priority) ? t.priority : std::string("normal"));
        e.in_progress = t.status == "inProgress";
        if (t.hasDue) {
            e.due_text = slint::SharedString(rb::daysFromToday(t.dueMs, now) == 0 ? rb::timeText(t.dueMs)
                                                                                   : rb::dateText(t.dueMs));
            e.overdue = t.dueMs <= now;
        }
        rows.push_back(e);
    }
    auto &g = m_ui.global<TodoVM>();
    g.set_received(m_snapshot.received);
    g.set_rows(std::make_shared<slint::VectorModel<TodoEntry>>(std::move(rows)));
}

// DebugLogViewModel.cpp - see DebugLogViewModel.h.
#include "DebugLogViewModel.h"
#include "DebugLog.h"
#include "TimeFormat.h"
#include "app.h"

#include <memory>
#include <vector>

DebugLogViewModel::DebugLogViewModel(MainWindow &ui) : m_ui(ui)
{
    auto &g = ui.global<DebugLogVM>();
    g.on_set_filter([this](slint::SharedString f) {
        m_filter = std::string(f);
        m_ui.global<DebugLogVM>().set_filter(f);
        refresh();
    });
    g.on_clear([] { rb::DebugLog::instance().clear(); });
    rb::DebugLog::instance().setListener([this] { refresh(); });
    refresh();
}

void DebugLogViewModel::refresh()
{
    std::vector<LogItem> items;
    for (const rb::LogLine &l : rb::DebugLog::instance().lines()) {
        if ((m_filter == "ipc" && !l.ipc) || (m_filter == "other" && l.ipc))
            continue;
        LogItem it{};
        it.text = slint::SharedString(rb::timeText(l.ms) + "  " + l.text);
        it.level = int(l.level);
        items.push_back(it);
    }
    m_ui.global<DebugLogVM>().set_lines(std::make_shared<slint::VectorModel<LogItem>>(std::move(items)));
}

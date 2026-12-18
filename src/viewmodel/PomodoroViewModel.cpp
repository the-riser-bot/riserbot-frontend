// PomodoroViewModel.cpp - see PomodoroViewModel.h.
#include "PomodoroViewModel.h"
#include "app.h"   // generated from ui/app.slint

#include <cstdio>
#include <memory>
#include <string>
#include <vector>

namespace {

PomodoroPhase toSlint(PomodoroSnapshot::Phase p)
{
    switch (p) {
    case PomodoroSnapshot::Phase::Focus: return PomodoroPhase::Focus;
    case PomodoroSnapshot::Phase::Paused: return PomodoroPhase::Paused;
    case PomodoroSnapshot::Phase::ShortBreak: return PomodoroPhase::ShortBreak;
    case PomodoroSnapshot::Phase::LongBreak: return PomodoroPhase::LongBreak;
    default: return PomodoroPhase::Idle;
    }
}

}   // namespace

PomodoroViewModel::PomodoroViewModel(MainWindow &ui, IBackend &backend) : m_ui(ui)
{
    auto &vm = ui.global<PomodoroVM>();
    vm.on_start([&backend] { backend.command("pomodoro.start"); });
    vm.on_pause([&backend] { backend.command("pomodoro.pause"); });
    vm.on_resume([&backend] { backend.command("pomodoro.resume"); });
    vm.on_stop([&backend] { backend.command("pomodoro.stop"); });

    backend.addSettingsListener([this](const SettingsMap &m) {
        auto f = m.find("pomodoro.focus"), r = m.find("pomodoro.rounds");
        if (f != m.end()) m_focusMin = f->second.i;
        if (r != m.end()) m_rounds = r->second.i;
        render();
    });
    backend.setPomodoroListener([this](const PomodoroSnapshot &s) {
        m_s = s;
        render();
    });
}

void PomodoroViewModel::render()
{
    auto &g = m_ui.global<PomodoroVM>();
    // idle: show the focus length; otherwise what is left
    const int shown = m_s.phase == PomodoroSnapshot::Phase::Idle ? m_focusMin * 60 : m_s.remainingSec;
    char buf[16];
    std::snprintf(buf, sizeof buf, "%02d:%02d", shown / 60, shown % 60);
    g.set_remaining_text(slint::SharedString(buf));
    std::vector<slint::SharedString> chars;
    for (const char *c = buf; *c; ++c) chars.emplace_back(std::string(1, *c));
    g.set_remaining_chars(std::make_shared<slint::VectorModel<slint::SharedString>>(chars));
    g.set_phase(toSlint(m_s.phase));
    g.set_progress(m_s.totalSec > 0 ? float(m_s.remainingSec) / float(m_s.totalSec) : 0.0f);
    g.set_round(m_s.round);
    g.set_rounds(m_rounds);
    g.set_today_count(m_s.todayCount);
}

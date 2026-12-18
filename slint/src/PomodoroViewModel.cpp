// PomodoroViewModel.cpp - see PomodoroViewModel.h.
#include "PomodoroViewModel.h"
#include "app.h"   // generated from ui/app.slint

#include <cstdio>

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

PomodoroViewModel::PomodoroViewModel(MainWindow &ui, IBackend &backend)
{
    auto &vm = ui.global<PomodoroVM>();
    vm.on_start([&backend] { backend.command("pomodoro.start"); });
    vm.on_pause([&backend] { backend.command("pomodoro.pause"); });
    vm.on_resume([&backend] { backend.command("pomodoro.resume"); });
    vm.on_stop([&backend] { backend.command("pomodoro.stop"); });

    // `ui` outlives the backend listener: both are owned by main().
    backend.setPomodoroListener([&ui](const PomodoroSnapshot &s) {
        auto &g = ui.global<PomodoroVM>();
        char buf[16];
        std::snprintf(buf, sizeof buf, "%02d:%02d", s.remainingSec / 60, s.remainingSec % 60);
        g.set_remaining_text(slint::SharedString(buf));
        g.set_phase(toSlint(s.phase));
        g.set_progress(s.totalSec > 0 ? 1.0f - float(s.remainingSec) / float(s.totalSec) : 0.0f);
        g.set_round(s.round);
        g.set_today_count(s.todayCount);
    });
}

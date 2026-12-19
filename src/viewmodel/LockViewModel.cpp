// LockViewModel.cpp - see LockViewModel.h.
#include "LockViewModel.h"
#include "app.h"

#include <chrono>

namespace {
std::int64_t steadyMs()
{
    return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::steady_clock::now().time_since_epoch()).count();
}
}   // namespace

LockViewModel::LockViewModel(MainWindow &ui, IBackend &backend, std::unique_ptr<rb::IdleWatcher> idle)
    : m_ui(ui), m_backend(backend), m_idle(std::move(idle))
{
    auto &lock = ui.global<Lock>();
    lock.on_unlocked([this] {
        sendState(false);
        if (m_idle) m_idle->touch(steadyMs());   // the long press itself is activity: do not lock again at once
    });
    lock.on_relock([this] { sendState(true); });
    backend.addSettingsListener([this](const SettingsMap &m) {
        auto it = m.find("system.lockAfter");
        if (it != m.end()) m_afterSec = it->second.i;
    });
    if (m_idle) {
        m_idle->scan();
        m_idle->touch(steadyMs());
    }
    m_timer.start(slint::TimerMode::Repeated, std::chrono::milliseconds(250), [this] { tick(); });
}

void LockViewModel::sendState(bool locked)
{
    m_backend.command("ui.lock", {{"locked", locked ? "true" : "false"}});
}

void LockViewModel::lockNow()
{
    auto &lock = m_ui.global<Lock>();
    if (lock.get_locked()) return;
    lock.set_locked(true);
    sendState(true);
}

void LockViewModel::tick()
{
    if (!m_idle) return;
    const std::int64_t now = steadyMs();
    if (m_idle->deviceCount() == 0 && now - m_lastScanMs > 10000) {   // devices may appear later (USB touch screen)
        m_lastScanMs = now;
        m_idle->scan();
    }
    m_idle->poll(now);
    if (m_ui.global<Lock>().get_locked() || m_afterSec <= 0) return;
    if (m_idle->idleMs(now) >= std::int64_t(m_afterSec) * 1000) lockNow();
}

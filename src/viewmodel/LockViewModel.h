// LockViewModel.h - the lock screen's brain (F10): idle time -> lock, unlock -> tell the backend.
//
//   IdleWatcher (/dev/input) --idle >= system.lockAfter--> Lock.locked = true --> ui.lock {locked:true}
//   Lock.unlocked (long press in the View)  ---------------------------------> ui.lock {locked:false}
//
// riserbotd owns the backlight: it dims to the minimum brightness (30 %) on ui.lock and restores it on unlock or when the UI disconnects.
#pragma once
#include "Backend.h"
#include "IdleWatcher.h"

#include <memory>
#include <slint.h>

class MainWindow;

class LockViewModel {
public:
    // idle == nullptr: no automatic locking (mock backend on a PC); lockNow() still works (--lock)
    LockViewModel(MainWindow &ui, IBackend &backend, std::unique_ptr<rb::IdleWatcher> idle);
    void lockNow();

private:
    void tick();
    void sendState(bool locked);

    MainWindow &m_ui;
    IBackend &m_backend;
    std::unique_ptr<rb::IdleWatcher> m_idle;
    int m_afterSec = 60;
    std::int64_t m_lastScanMs = 0;
    slint::Timer m_timer;
};

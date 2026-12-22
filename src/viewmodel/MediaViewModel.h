// MediaViewModel.h - what the desktop is playing (media.state) -> MediaVM (PC page card, lock screen).
//
//   MediaSnapshot --setMediaListener--> m_snap + arrival time --> cover JPEG -> temp file -> slint::Image
//   every second while playing: position = positionMs + time since arrival (capped at the length) -> progress, "1:05"
//   stale (desktop app gone): shown paused and not advanced
#pragma once
#include "Backend.h"

#include <slint.h>
#include <string>

class MainWindow;

class MediaViewModel {
public:
    MediaViewModel(MainWindow &ui, IBackend &backend);   // View control(action) --> backend.command("media.control", {action})
    ~MediaViewModel();

private:
    void apply();
    void updateProgress();
    void loadCover();

    MainWindow &m_ui;
    IBackend &m_backend;
    MediaSnapshot m_snap;
    std::int64_t m_arrivedMs = 0;   // local clock when m_snap arrived
    std::string m_coverFile;        // the temp file of the cover now shown; "" = none
    bool m_haveSnap = false;
    slint::Timer m_timer;
};

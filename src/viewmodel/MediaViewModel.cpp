// MediaViewModel.cpp - see MediaViewModel.h.
#include "MediaViewModel.h"
#include "TimeFormat.h"
#include "app.h"

#include <algorithm>
#include <chrono>
#include <cstdio>
#include <filesystem>
#include <fstream>

namespace {

// 65000 ms -> "1:05"; one hour or more -> "1:02:03"
slint::SharedString clockText(std::int64_t ms)
{
    const std::int64_t s = std::max<std::int64_t>(0, ms) / 1000;
    char b[24];
    if (s >= 3600) std::snprintf(b, sizeof b, "%lld:%02lld:%02lld", (long long)(s / 3600), (long long)(s / 60 % 60), (long long)(s % 60));
    else std::snprintf(b, sizeof b, "%lld:%02lld", (long long)(s / 60), (long long)(s % 60));
    return slint::SharedString(b);
}

}   // namespace

MediaViewModel::MediaViewModel(MainWindow &ui, IBackend &backend) : m_ui(ui), m_backend(backend)
{
    // the new state comes back as media.state; nothing is guessed here (the desktop may refuse, e.g. no player)
    ui.global<MediaVM>().on_control([this](slint::SharedString action) { m_backend.command("media.control", {{"action", std::string(action)}}); });
    backend.setMediaListener([this](const MediaSnapshot &s) {
        const bool newCover = !m_haveSnap || s.artJpeg != m_snap.artJpeg;   // the first snapshot always sets the cover
        m_snap = s;
        m_haveSnap = true;
        m_arrivedMs = rb::nowMs();
        if (newCover) loadCover();
        apply();
    });
    m_timer.start(slint::TimerMode::Repeated, std::chrono::seconds(1), [this] { updateProgress(); });
}

MediaViewModel::~MediaViewModel()
{
    if (!m_coverFile.empty()) std::filesystem::remove(m_coverFile);
}

// The cover arrives as JPEG bytes; Slint loads images from files, so it goes through the temp directory (tmpfs on the Pi).
void MediaViewModel::loadCover()
{
    static int coverSeq = 0;   // one counter for the whole process: a name must never repeat, or Slint serves the cached old image
    const std::string old = m_coverFile;
    m_coverFile.clear();
    auto &g = m_ui.global<MediaVM>();
    if (!m_snap.artJpeg.empty()) {
        std::error_code ec;
        const std::string path = (std::filesystem::temp_directory_path(ec) / ("riserbot-cover-" + std::to_string(++coverSeq) + ".jpg")).string();
        std::ofstream f(path, std::ios::binary);
        f.write(m_snap.artJpeg.data(), std::streamsize(m_snap.artJpeg.size()));
        f.close();
        slint::Image img = f ? slint::Image::load_from_path(slint::SharedString(path)) : slint::Image();
        const auto size = img.size();
        if (size.width > 0 && size.height > 0) {   // a JPEG Slint cannot decode: keep the default cover
            m_coverFile = path;
            g.set_art(img);
            g.set_has_art(true);
        } else {
            std::filesystem::remove(path, ec);
        }
    }
    if (m_coverFile.empty()) {
        g.set_art(slint::Image());
        g.set_has_art(false);
    }
    if (!old.empty()) std::filesystem::remove(old);
}

void MediaViewModel::apply()
{
    auto &g = m_ui.global<MediaVM>();
    g.set_received(m_snap.received);
    g.set_active(m_snap.active);
    g.set_playing(m_snap.active && m_snap.playing && !m_snap.stale);
    g.set_title(slint::SharedString(m_snap.title));
    g.set_artist(slint::SharedString(m_snap.artist));
    g.set_album(slint::SharedString(m_snap.album));
    g.set_app(slint::SharedString(m_snap.app));
    g.set_has_duration(m_snap.active && m_snap.durationMs > 0);
    g.set_duration_text(m_snap.durationMs > 0 ? clockText(m_snap.durationMs) : slint::SharedString());
    updateProgress();
}

void MediaViewModel::updateProgress()
{
    auto &g = m_ui.global<MediaVM>();
    if (!m_snap.active || m_snap.durationMs <= 0) {
        g.set_progress(0);
        g.set_position_text(slint::SharedString());
        return;
    }
    std::int64_t pos = m_snap.positionMs;
    if (m_snap.playing && !m_snap.stale) pos += std::max<std::int64_t>(0, rb::nowMs() - m_arrivedMs);
    pos = std::min(pos, m_snap.durationMs);   // at the end it stops and waits for the next track
    g.set_progress(float(double(pos) / double(m_snap.durationMs)));
    g.set_position_text(clockText(pos));
}

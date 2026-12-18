// PcViewModel.cpp - see PcViewModel.h.
#include "PcViewModel.h"
#include "app.h"
#include "generated/icons.h"

#include <cstdio>
#include <memory>

namespace {

slint::SharedString fmt(const char *f, double v)
{
    char b[32];
    std::snprintf(b, sizeof b, f, v);
    return slint::SharedString(b);
}

std::string boolText(bool b) { return b ? "true" : "false"; }

}   // namespace

PcViewModel::PcViewModel(MainWindow &ui, IBackend &backend) : m_ui(ui), m_backend(backend)
{
    auto &g = ui.global<PcVM>();
    g.on_set_volume([this](int v) { setVolume(v); });
    g.on_set_mic([this](int v) { setMic(v); });
    g.on_toggle_mic_mute([this] {
        if (m_s.mic == 0) { setMic(m_lastMic); return; }   // "unmute" from 0: restore the last level
        m_s.micMuted = !m_s.micMuted;
        apply();
        m_backend.command("pc.micMute", {{"muted", boolText(m_s.micMuted)}});
    });
    g.on_set_brightness([this](int v) {
        m_s.brightness = v;
        apply();
        m_backend.command("pc.brightness", {{"value", std::to_string(v)}});
    });
    g.on_run_macro([this](slint::SharedString id) {
        if (std::string_view(id) == "mute") {
            if (m_s.volume == 0) { setVolume(m_lastVolume); return; }
            m_s.muted = !m_s.muted;   // optimistic; the backend value overwrites
            apply();
        }
        m_backend.command("pc.macro", {{"id", std::string(id)}});
    });

    g.on_power([this](slint::SharedString id) { m_backend.command("pc." + std::string(id)); });   // pc.shutdown | reboot | sleep | logout | lock

    backend.setPcListener([this](const PcSnapshot &s) {
        m_s = s;
        if (s.volume > 0) m_lastVolume = s.volume;
        if (s.mic > 0) m_lastMic = s.mic;
        apply();
    });
}

void PcViewModel::setVolume(int v)
{
    m_s.volume = v;
    if (v > 0) { m_s.muted = false; m_lastVolume = v; }   // moving the slider unmutes
    apply();
    m_backend.command("pc.volume", {{"value", std::to_string(v)}});
}

void PcViewModel::setMic(int v)
{
    m_s.mic = v;
    if (v > 0) { m_s.micMuted = false; m_lastMic = v; }
    apply();
    m_backend.command("pc.mic", {{"value", std::to_string(v)}});
}

void PcViewModel::apply()
{
    auto &g = m_ui.global<PcVM>();
    const PcSnapshot &s = m_s;
    g.set_online(s.online);
    g.set_cpu(float(s.cpu));
    g.set_gpu(float(s.gpu));
    g.set_ram(s.ramTotalGB > 0 ? float(s.ramUsedGB * 100.0 / s.ramTotalGB) : 0.0f);
    g.set_cpu_sub(s.cpuMHz > 0 ? fmt("%.0f MHz", s.cpuMHz) : slint::SharedString());
    g.set_ram_sub(fmt("%.1f GB", s.ramUsedGB));
    g.set_gpu_sub(s.gpuTemp < 0 ? slint::SharedString("--") : fmt("%.0f\u00b0C", s.gpuTemp));
    g.set_net_down(fmt("%.1f MB/s", s.netDownMBs));
    g.set_net_up(fmt("%.1f MB/s", s.netUpMBs));
    g.set_info_name(slint::SharedString(s.infoName));
    g.set_info_cpu(slint::SharedString(s.infoCpu));
    g.set_info_gpu(slint::SharedString(s.infoGpu));
    g.set_info_memory(s.ramTotalGB > 0 ? fmt("%.0f GB", s.ramTotalGB) : slint::SharedString());
    g.set_info_os(slint::SharedString(s.infoOs));
    g.set_volume(s.volume);
    g.set_mic(s.mic);
    g.set_brightness(s.brightness);
    g.set_muted(s.muted || s.volume == 0);          // volume 0 counts as muted
    g.set_mic_muted(s.micMuted || s.mic == 0);
    std::vector<MacroItem> macros;
    for (const PcMacro &m : s.macros) {
        const char *icon = m.id == "lock" ? "lock" : m.id == "screenshot" ? "camera" : "mute";
        macros.push_back({slint::SharedString(m.id), slint::SharedString(m.name), slint::SharedString(rb::iconGlyph(icon))});
    }
    g.set_macros(std::make_shared<slint::VectorModel<MacroItem>>(std::move(macros)));
}

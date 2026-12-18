// NetworkViewModel.cpp - see NetworkViewModel.h.
#include "NetworkViewModel.h"
#include "app.h"
#include "I18n.h"
#include "generated/icons.h"

#include <cctype>
#include <memory>

namespace {

std::string wifiIcon(int signal)
{
    return signal >= 67 ? "wifi-3" : signal >= 34 ? "wifi-2" : "wifi-1";
}

// result codes of ipc.schema.json network.result
std::string errorText(const std::string &code)
{
    if (code == "auth_failed") return rb::tr("Wrong password");
    if (code == "not_found") return rb::tr("Network not found");
    if (code == "dhcp_failed") return rb::tr("Could not get an IP address");
    if (code == "timeout") return rb::tr("Timed out");
    if (code == "busy") return rb::tr("Another operation is in progress");
    if (code == "unavailable") return rb::tr("Wi-Fi is not available");
    return rb::tr("Operation failed");
}

}   // namespace

bool NetworkViewModel::validPassword(const std::string &p)
{
    if (p.size() == 64) {
        for (unsigned char c : p) if (!std::isxdigit(c)) return false;
        return true;
    }
    if (p.size() < 8 || p.size() > 63) return false;
    for (unsigned char c : p) if (c < 0x20 || c > 0x7E) return false;
    return true;
}

NetworkViewModel::NetworkViewModel(MainWindow &ui, IBackend &backend) : m_ui(ui), m_backend(backend)
{
    auto &g = ui.global<NetworkVM>();
    g.on_scan([this] {
        if (!begin()) return;
        m_backend.command("network.scan");
    });
    g.on_connect([this](slint::SharedString ssid, slint::SharedString pw) {
        if (!begin()) return;
        m_busy = true;
        m_forgetting = false;
        m_busySsid = std::string(ssid);
        apply();
        IBackend::Args a{{"ssid", m_busySsid}};
        if (pw.size() > 0) a["password"] = std::string(pw);
        m_backend.command("network.connect", a);
    });
    g.on_forget([this](slint::SharedString ssid) {
        if (!begin()) return;
        m_busy = true;
        m_forgetting = true;
        m_busySsid = std::string(ssid);
        apply();
        m_backend.command("network.forget", {{"ssid", m_busySsid}});
    });
    g.on_valid_password([](slint::SharedString p) { return validPassword(std::string(p)); });

    rb::onLocaleChanged([this] { apply(); });
    backend.setNetworkListener([this](const NetworkStatus &s) {
        m_s = s;
        apply();
    });
    backend.setNetworkResultListener([this](const NetworkResult &r) { onResult(r); });
}

// Start a command: refused while busy or scanning; clears the last error
bool NetworkViewModel::begin()
{
    if (m_busy || m_s.scanning) return false;
    m_errorSsid.clear();
    m_errorCode.clear();
    m_ui.global<NetworkVM>().set_auth_failed_ssid("");
    apply();
    return true;
}

void NetworkViewModel::onResult(const NetworkResult &r)
{
    m_busy = false;
    m_busySsid.clear();
    if (r.ok) {
        m_errorSsid.clear();
        m_errorCode.clear();
    } else {
        m_errorSsid = r.ssid;
        m_errorCode = r.code;
    }
    apply();
    if (r.op == "connect" && !r.ok && r.code == "auth_failed")
        m_ui.global<NetworkVM>().set_auth_failed_ssid(slint::SharedString(r.ssid));
}

void NetworkViewModel::apply()
{
    auto &g = m_ui.global<NetworkVM>();
    g.set_connected(m_s.connected);
    g.set_wired(m_s.wired);
    g.set_ssid(slint::SharedString(m_s.ssid));
    g.set_ip(slint::SharedString(m_s.ip));
    const std::string icon = m_s.wired ? "lan" : m_s.connected ? wifiIcon(m_s.signal) : "wifi-0";
    g.set_glyph(rb::iconGlyph(icon.c_str()));
    g.set_link_text(slint::SharedString(m_s.wired ? rb::tr("Ethernet (LAN)")
        : m_s.connected ? m_s.ssid + " \u00b7 " + std::to_string(m_s.signal) + "%" : rb::tr("Not connected")));
    g.set_scanning(m_s.scanning);
    g.set_busy(m_busy);
    g.set_scan_error(slint::SharedString(m_errorSsid.empty() && !m_errorCode.empty() ? errorText(m_errorCode) : ""));

    std::vector<WifiItem> rows;
    for (const WifiNetwork &n : m_s.networks) {
        WifiItem w{};
        w.ssid = slint::SharedString(n.ssid);
        w.glyph = rb::iconGlyph(wifiIcon(n.signal).c_str());
        w.saved = n.saved;
        w.active = n.active;
        w.locked = n.security == "psk" && !n.saved;
        w.usable = !n.active && n.security != "unsupported";
        std::string s;
        if (m_busy && m_busySsid == n.ssid && !m_forgetting) s = rb::tr("Connecting\u2026");
        else if (!m_errorCode.empty() && m_errorSsid == n.ssid) { s = errorText(m_errorCode); w.error = true; }
        else if (n.security == "unsupported") s = rb::tr("Not supported");
        else if (n.active) s = rb::tr("Connected");
        else if (n.saved) s = rb::tr("Saved");
        w.summary = slint::SharedString(s);
        rows.push_back(w);
    }
    g.set_networks(std::make_shared<slint::VectorModel<WifiItem>>(std::move(rows)));
}

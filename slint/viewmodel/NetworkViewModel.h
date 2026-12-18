// NetworkViewModel.h - the Pi's network link and Wi-Fi list <-> NetworkVM.
//
//   NetworkStatus --> link text, glyph, rows (summary: Connected / Saved / Connecting... / error)
//   View scan / connect / forget --> busy = true --> backend "network.*" --> NetworkResult --> busy = false
//                                    auth_failed --> auth-failed-ssid (the View asks for the password again)
// While a scan or an operation is running the three commands are ignored.
#pragma once
#include "Backend.h"

#include <string>

class MainWindow;

class NetworkViewModel {
public:
    NetworkViewModel(MainWindow &ui, IBackend &backend);

    // 8-63 printable ASCII, or 64 hex digits (the same rule riserbotd applies)
    static bool validPassword(const std::string &p);

private:
    bool begin();
    void apply();
    void onResult(const NetworkResult &r);

    MainWindow &m_ui;
    IBackend &m_backend;
    NetworkStatus m_s;
    bool m_busy = false;
    std::string m_busySsid, m_errorSsid, m_errorCode;
    bool m_forgetting = false;
};

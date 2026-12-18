// LinkViewModel.cpp - see LinkViewModel.h.
#include "LinkViewModel.h"
#include "app.h"

LinkViewModel::LinkViewModel(MainWindow &ui, IBackend &backend)
{
    backend.setLinkListener([&ui, &backend](LinkState s) {
        ui.global<LinkVM>().set_state(s == LinkState::Online ? "online" : s == LinkState::Offline ? "offline" : "mock");
        // About page: the daemon's version once it has answered hello, "Mock" for the demo backend
        if (s == LinkState::Mock) ui.global<SettingsVM>().set_about_backend("Mock");
        else if (s == LinkState::Online) ui.global<SettingsVM>().set_about_backend(slint::SharedString(backend.backendVersion().empty() ? "-" : backend.backendVersion()));
    });
}

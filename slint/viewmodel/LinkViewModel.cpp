// LinkViewModel.cpp - see LinkViewModel.h.
#include "LinkViewModel.h"
#include "app.h"

LinkViewModel::LinkViewModel(MainWindow &ui, IBackend &backend)
{
    backend.setLinkListener([&ui](LinkState s) {
        ui.global<LinkVM>().set_state(s == LinkState::Online ? "online" : s == LinkState::Offline ? "offline" : "mock");
    });
}

// LauncherViewModel.cpp - see LauncherViewModel.h.
#include "LauncherViewModel.h"
#include "app.h"

#include <memory>

LauncherViewModel::LauncherViewModel(MainWindow &ui, IBackend &backend)
{
    ui.global<LauncherVM>().on_launch([&backend](slint::SharedString id) {
        backend.command("app.launch", {{"id", std::string(id)}});
    });

    backend.setLauncherListener([&ui](const std::vector<LauncherApp> &apps) {
        std::vector<AppItem> items;
        for (const LauncherApp &a : apps)
            items.push_back({slint::SharedString(a.id), slint::SharedString(a.name), slint::SharedString(a.icon),
                             slint::SharedString(a.name.substr(0, 1))});   // placeholder glyph until the icon font is wired in
        ui.global<LauncherVM>().set_apps(std::make_shared<slint::VectorModel<AppItem>>(std::move(items)));
    });
    backend.setPcListener([&ui](const PcSnapshot &p) { ui.global<PcVM>().set_online(p.online); });
}

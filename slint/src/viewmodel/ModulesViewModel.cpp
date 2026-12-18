// ModulesViewModel.cpp - see ModulesViewModel.h.
#include "ModulesViewModel.h"
#include "app.h"
#include "I18n.h"

#include <memory>

ModulesViewModel::ModulesViewModel(MainWindow &ui, IBackend &backend)
{
    ui.global<ModulesVM>().on_update_firmware([&backend](slint::SharedString id) {
        backend.command("module.update", {{"id", std::string(id)}});
    });
    auto publish = [&ui](const std::vector<ModuleInfo> &mods) {
        std::vector<ModuleItem> items;
        for (const ModuleInfo &m : mods) {
            ModuleItem it{};
            it.id = slint::SharedString(m.id);
            it.type = slint::SharedString(m.type);
            it.fw_text = slint::SharedString(rb::trf("Firmware v{}", m.fwVer));
            it.updating = m.updating;
            it.progress = float(m.progress) / 100.0f;
            items.push_back(it);
        }
        ui.global<ModulesVM>().set_items(std::make_shared<slint::VectorModel<ModuleItem>>(std::move(items)));
    };
    auto last = std::make_shared<std::vector<ModuleInfo>>();
    backend.setModuleListener([publish, last](const std::vector<ModuleInfo> &mods) { *last = mods; publish(mods); });
    rb::onLocaleChanged([publish, last] { publish(*last); });
}

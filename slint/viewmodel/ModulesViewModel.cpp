// ModulesViewModel.cpp - see ModulesViewModel.h.
#include "ModulesViewModel.h"
#include "app.h"

#include <memory>

ModulesViewModel::ModulesViewModel(MainWindow &ui, IBackend &backend)
{
    ui.global<ModulesVM>().on_update_firmware([&backend](slint::SharedString id) {
        backend.command("module.update", {{"id", std::string(id)}});
    });
    backend.setModuleListener([&ui](const std::vector<ModuleInfo> &mods) {
        std::vector<ModuleItem> items;
        for (const ModuleInfo &m : mods) {
            ModuleItem it{};
            it.id = slint::SharedString(m.id);
            it.type = slint::SharedString(m.type);
            it.fw_text = slint::SharedString("Firmware v" + m.fwVer);
            it.updating = m.updating;
            it.progress = float(m.progress) / 100.0f;
            items.push_back(it);
        }
        ui.global<ModulesVM>().set_items(std::make_shared<slint::VectorModel<ModuleItem>>(std::move(items)));
    });
}

// ModulesViewModel.h - expansion modules -> ModulesVM.
//
//   ModuleInfo list --> items ("Firmware v1.2.0", progress 0..1)     View update-firmware(id) --> backend "module.update"
#pragma once
#include "Backend.h"

class MainWindow;

class ModulesViewModel {
public:
    ModulesViewModel(MainWindow &ui, IBackend &backend);
};

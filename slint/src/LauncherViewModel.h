// LauncherViewModel.h - launcher catalog and PC online state -> LauncherVM / PcVM.
//
//   catalog (id, name, icon) --> LauncherVM.apps        PcSnapshot.online --> PcVM.online
//   View launch(id) --> backend.command("app.launch", {id})   (the UI never sends a command line)
#pragma once
#include "Backend.h"

class MainWindow;

class LauncherViewModel {
public:
    LauncherViewModel(MainWindow &ui, IBackend &backend);
};

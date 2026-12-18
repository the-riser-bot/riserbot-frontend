// LauncherViewModel.h - launcher catalog -> LauncherVM.
//
//   catalog (id, name, icon) --> LauncherVM.apps (icon name -> font glyph)
//   View launch(id) --> backend.command("app.launch", {id})   (the UI never sends a command line)
#pragma once
#include "Backend.h"

class MainWindow;

class LauncherViewModel {
public:
    LauncherViewModel(MainWindow &ui, IBackend &backend);
};

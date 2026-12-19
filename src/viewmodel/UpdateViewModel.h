// UpdateViewModel.h - OS update state (riserbotd system.update) -> UpdateVM, which drives the bottom banner.
//
//   backend.setUpdateListener --> UpdateVM.state / percent / text   ("System update in progress 42%", ...)
//   the text follows the UI language, so it is rebuilt when the language changes
#pragma once
#include "Backend.h"

class MainWindow;

class UpdateViewModel {
public:
    UpdateViewModel(MainWindow &ui, IBackend &backend);

private:
    void render();

    MainWindow &m_ui;
    UpdateStatus m_u;
};

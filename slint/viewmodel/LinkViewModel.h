// LinkViewModel.h - link state of the backend (mock / online / offline) -> LinkVM.
//
//   backend.setLinkListener --> LinkVM.state   (the offline banner, quick panel and Settings > System read it)
#pragma once
#include "Backend.h"

class MainWindow;

class LinkViewModel {
public:
    LinkViewModel(MainWindow &ui, IBackend &backend);
};

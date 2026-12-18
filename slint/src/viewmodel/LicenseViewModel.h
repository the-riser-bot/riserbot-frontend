// LicenseViewModel.h - reads a full licence text for the Settings > Licences page.
//
//   View: LicenseVM.open(title, "a.txt;b.txt") --> read the files --> LicenseVM.body / viewing
// The files live in the repository (licenses/, fonts/licenses/, external/ui-common/fonts/licenses/); `root` is the
// folder they are relative to. Deployment must ship them next to the program (see docs/slint-guide.md).
#pragma once
#include <string>

class MainWindow;

class LicenseViewModel {
public:
    LicenseViewModel(MainWindow &ui, std::string root);
};

// LicenseViewModel.cpp - see LicenseViewModel.h.
#include "LicenseViewModel.h"
#include "app.h"   // generated from view/app.slint

#include <fstream>
#include <sstream>

namespace {

std::string readFile(const std::string &path)
{
    std::ifstream f(path, std::ios::binary);
    if (!f) return "Licence text not found: " + path;
    std::ostringstream ss;
    ss << f.rdbuf();
    return ss.str();
}

}   // namespace

LicenseViewModel::LicenseViewModel(MainWindow &ui, std::string root)
{
    auto &vm = ui.global<LicenseVM>();
    vm.on_open([&ui, root](slint::SharedString title, slint::SharedString files) {
        std::string body;
        std::string list(files.data());
        size_t pos = 0;
        while (pos <= list.size()) {
            size_t end = list.find(';', pos);
            if (end == std::string::npos) end = list.size();
            if (end > pos) {
                if (!body.empty()) body += "\n\n" + std::string(40, '=') + "\n\n";
                body += readFile(root + "/" + list.substr(pos, end - pos));
            }
            pos = end + 1;
        }
        auto &g = ui.global<LicenseVM>();
        g.set_title(title);
        g.set_body(slint::SharedString(body));
        g.set_viewing(true);
    });
    vm.on_close([&ui] { ui.global<LicenseVM>().set_viewing(false); });
}

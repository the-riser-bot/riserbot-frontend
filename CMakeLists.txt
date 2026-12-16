cmake_minimum_required(VERSION 3.21)
project(riserbot-frontend VERSION 0.5.0 LANGUAGES CXX)
# 版本字串 X.Y.Z+<commit>：X.Y.Z 改上面的 project(VERSION)，commit 每次 build 重新取
set(RISERBOT_COMMIT "" CACHE STRING "Commit id to embed; empty = ask git")
set(RB_VERSION_DIR ${CMAKE_CURRENT_BINARY_DIR}/generated)
add_custom_target(riserbot_version
    COMMAND ${CMAKE_COMMAND} "-DRB_SRC=${CMAKE_CURRENT_SOURCE_DIR}" "-DRB_OUT=${RB_VERSION_DIR}/riserbot_version.h"
            "-DRB_VERSION=${PROJECT_VERSION}" "-DRB_COMMIT=${RISERBOT_COMMIT}"
            -P ${CMAKE_CURRENT_SOURCE_DIR}/cmake/version.cmake
    BYPRODUCTS ${RB_VERSION_DIR}/riserbot_version.h
    VERBATIM)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Palette, icon table, shared fonts and Singleton.h come from the riserbot-ui-common submodule
set(RB_UI_COMMON external/ui-common)
if(NOT EXISTS ${CMAKE_CURRENT_SOURCE_DIR}/${RB_UI_COMMON}/src/Singleton.h)
    message(FATAL_ERROR "${RB_UI_COMMON} is missing. Run: git submodule update --init")
endif()

find_package(Qt6 6.5 REQUIRED COMPONENTS Quick QuickControls2 Network LinguistTools)
qt_standard_project_setup(REQUIRES 6.5)

qt_add_executable(riserbot-frontend src/main.cpp)

# Licence texts are embedded (Settings > Licences reads them from the module); aliases drop the folder
set(RB_LICENSE_FILES
    licenses/GPL-2.0.txt licenses/GPL-3.0.txt licenses/LGPL-3.0.txt)
foreach(f Aldrich Bungee NotoSansCJK PressStart2P)
    list(APPEND RB_LICENSE_FILES fonts/licenses/${f}_OFL.txt)
endforeach()
list(APPEND RB_LICENSE_FILES fonts/licenses/TRSMillion_CC0.txt)
list(APPEND RB_LICENSE_FILES
    ${RB_UI_COMMON}/fonts/licenses/GoogleSansFlex_OFL.txt
    ${RB_UI_COMMON}/fonts/licenses/MaterialSymbols_Apache2_LICENSE.txt)
foreach(f ${RB_LICENSE_FILES})
    get_filename_component(n ${f} NAME)
    set_source_files_properties(${f} PROPERTIES QT_RESOURCE_ALIAS licenses/${n})
endforeach()

# Shared JS keeps its old place inside the QML module, so `import "Palette.js"` still resolves
set_source_files_properties(${RB_UI_COMMON}/qml/Palette.js
    PROPERTIES QT_RESOURCE_ALIAS qml/theme/Palette.js)
set_source_files_properties(${RB_UI_COMMON}/qml/IconGlyphs.js
    PROPERTIES QT_RESOURCE_ALIAS qml/components/IconGlyphs.js)

# QML singletons must be flagged before qt_add_qml_module
set_source_files_properties(
    qml/Clock.qml
    qml/theme/Theme.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE
)

qt_add_qml_module(riserbot-frontend
    URI RiserBot
    VERSION 1.0
    QML_FILES
        qml/Main.qml
        qml/Clock.qml
        qml/theme/Theme.qml
        ${RB_UI_COMMON}/qml/Palette.js
        qml/ClockMath.js
        qml/KeyboardLayout.js
        # building blocks
        qml/components/Box.qml
        qml/components/Icon.qml
        qml/components/IconButton.qml
        qml/components/TileButton.qml
        qml/components/PowerTile.qml
        qml/components/AppScreen.qml
        qml/components/ScreenStack.qml
        ${RB_UI_COMMON}/qml/IconGlyphs.js
        qml/components/Card.qml
        qml/components/Surface.qml
        qml/components/RbButton.qml
        qml/components/RbSlider.qml
        qml/components/RbSwitch.qml
        qml/components/TrackTimer.qml
        qml/components/PcDial.qml
        qml/components/PcInfoCard.qml
        qml/components/PageDots.qml
        qml/components/LoopPages.qml
        qml/components/WeatherIcon.qml
        qml/components/ClockView.qml
        qml/components/ClockWeatherCard.qml
        qml/components/DialogSurface.qml
        qml/components/ConfirmDialog.qml
        qml/components/PickerDialog.qml
        qml/components/ReminderPopup.qml
        qml/components/QuickMenu.qml
        qml/components/PullDownSheet.qml
        qml/components/PullDownEdge.qml
        qml/components/ReleaseSlider.qml
        qml/components/QuickPanel.qml
        qml/components/PillSlider.qml
        qml/components/ColorSwatches.qml
        qml/components/OnScreenKeyboard.qml
        qml/components/WifiPasswordDialog.qml
        # home cards
        qml/components/WeatherCard.qml
        qml/components/PomodoroCard.qml
        qml/components/LaunchCard.qml
        qml/components/CalendarCard.qml
        qml/components/CalendarGlance.qml
        qml/components/PcLevelSliders.qml
        qml/components/PcOffline.qml
        # pages
        qml/pages/HomePage.qml
        qml/pages/WeatherPage.qml
        qml/pages/PcPage.qml
        qml/pages/AppsPage.qml
        qml/pages/OthersPage.qml
        qml/pages/CalendarPage.qml
        qml/pages/ModulesPage.qml
        qml/pages/SettingsPage.qml
        qml/pages/DebugLogPage.qml
        # settings
        qml/settings/SettingItem.qml
        qml/settings/SettingHeader.qml
        qml/settings/SliderItem.qml
        qml/settings/SettingsDetail.qml
        qml/settings/SettingsList.qml
        qml/settings/SettingsNetwork.qml
        qml/settings/SettingsWeather.qml
        qml/settings/SettingsCalendar.qml
        qml/settings/SettingsPomodoro.qml
        qml/settings/SettingsPc.qml
        qml/settings/SettingsAppearance.qml
        qml/settings/SettingsSystem.qml
        qml/settings/SettingsAbout.qml
        qml/settings/SettingsLicenses.qml
        qml/settings/LicenseText.qml
        qml/settings/LicenseData.js
    RESOURCES ${RB_LICENSE_FILES}
        images/riserbot-logo.svg        # copy of 00_Image/logo in the riserbot docs repo
    SOURCES
        ${RB_UI_COMMON}/src/Singleton.h
        src/PomodoroViewModel.h
        src/WeatherViewModel.h
        src/PcViewModel.h
        src/DebugLog.h
        src/DebugLog.cpp
        src/NetworkViewModel.h
        src/NetworkViewModel.cpp
        src/LauncherViewModel.h
        src/SettingsViewModel.h
        src/SettingsViewModel.cpp
        src/CalendarViewModel.h
        src/CalendarViewModel.cpp
        src/ModuleListModel.h
        src/ModuleListModel.cpp
        src/LocaleManager.h
        src/LocaleManager.cpp
        src/MockBackend.h
        src/MockBackend.cpp
        src/RiserbotClient.h
        src/RiserbotClient.cpp
)

qt_add_translations(riserbot-frontend
    TS_FILES i18n/riserbot_zh_TW.ts
    RESOURCE_PREFIX /i18n
)

# Fonts (OFL / freebie licences in fonts/licenses) are loaded from <exe dir>/fonts;
# this repo's clock fonts and the shared UI / icon fonts are merged there
add_custom_command(TARGET riserbot-frontend POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_directory
            ${CMAKE_CURRENT_SOURCE_DIR}/fonts $<TARGET_FILE_DIR:riserbot-frontend>/fonts
    COMMAND ${CMAKE_COMMAND} -E copy_directory
            ${CMAKE_CURRENT_SOURCE_DIR}/${RB_UI_COMMON}/fonts $<TARGET_FILE_DIR:riserbot-frontend>/fonts)

add_dependencies(riserbot-frontend riserbot_version)
target_include_directories(riserbot-frontend PRIVATE src ${RB_UI_COMMON}/src ${RB_VERSION_DIR})
target_link_libraries(riserbot-frontend PRIVATE Qt6::Quick Qt6::QuickControls2 Qt6::Network)

# Unit tests (ctest): RiserbotClient against a QLocalServer
option(RISERBOT_BUILD_TESTS "Build unit tests" OFF)
if(RISERBOT_BUILD_TESTS)
    enable_testing()
    find_package(Qt6 REQUIRED COMPONENTS Test)
    qt_add_executable(tst_riserbotclient
        tests/tst_riserbotclient.cpp
        src/RiserbotClient.cpp
        src/DebugLog.cpp
        src/SettingsViewModel.cpp
        src/CalendarViewModel.cpp
        src/ModuleListModel.cpp
        src/LocaleManager.cpp
        src/NetworkViewModel.cpp
        # header-only ViewModels: listed so AUTOMOC runs on them
        src/PomodoroViewModel.h
        src/PcViewModel.h
        src/LauncherViewModel.h
        src/WeatherViewModel.h
    )
    add_dependencies(tst_riserbotclient riserbot_version)
    target_include_directories(tst_riserbotclient PRIVATE src ${RB_UI_COMMON}/src ${RB_VERSION_DIR})
    target_link_libraries(tst_riserbotclient PRIVATE Qt6::Test Qt6::Qml Qt6::Network Qt6::Gui)
    add_test(NAME tst_riserbotclient COMMAND tst_riserbotclient)

    qt_add_executable(tst_fakeserver
        tests/tst_fakeserver.cpp
        tools/fake-riserbotd/FakeServer.cpp
        tools/fake-riserbotd/FakeServer.h
    )
    target_include_directories(tst_fakeserver PRIVATE tools/fake-riserbotd)
    target_link_libraries(tst_fakeserver PRIVATE Qt6::Test Qt6::Network)
    add_test(NAME tst_fakeserver COMMAND tst_fakeserver)
endif()

# Fake riserbotd for trying the UI's --backend socket on a PC (see tools/fake-riserbotd)
option(RISERBOT_BUILD_FAKE "Build fake-riserbotd" OFF)
if(RISERBOT_BUILD_FAKE)
    qt_add_executable(fake-riserbotd
        tools/fake-riserbotd/main.cpp
        tools/fake-riserbotd/FakeServer.cpp
        tools/fake-riserbotd/FakeServer.h
    )
    target_include_directories(fake-riserbotd PRIVATE tools/fake-riserbotd)
    target_link_libraries(fake-riserbotd PRIVATE Qt6::Core Qt6::Network)
endif()

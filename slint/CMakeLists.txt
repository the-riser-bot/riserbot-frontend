# Slint prototype of the RiserBot UI (branch slint-prototype). Standalone: does not touch the Qt build in ../
# Needs the Slint C++ SDK (prebuilt package, 1.18.x): cmake -DCMAKE_PREFIX_PATH=<slint sdk dir>
cmake_minimum_required(VERSION 3.21)
project(riserbot-slint VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Slint REQUIRED)

# Narrow string literals must be UTF-8 (MSVC would use the ANSI code page: "\u00b0" becomes invalid UTF-8)
if(MSVC)
    add_compile_options(/utf-8)
endif()

# Model layer (src/model/) and helpers (src/util/): no Slint, no Qt. This is what the unit tests link.
add_library(rb_core STATIC
    src/model/DebugLog.cpp
    src/model/SocketBackend.cpp
    src/model/MockBackend.cpp
    src/model/Json.cpp
    src/model/UnixSocket.cpp
    src/util/TimeFormat.cpp
    src/util/LocalIp.cpp)
target_include_directories(rb_core PUBLIC src/model src/util)
if(WIN32)
    target_link_libraries(rb_core PUBLIC ws2_32)
endif()

# View (src/view/*.slint) and ViewModels (src/viewmodel/): the .slint files and the C++ that feeds them (shared by the app and ui_check)
add_library(rb_ui STATIC
    src/viewmodel/ClockViewModel.cpp
    src/viewmodel/PomodoroViewModel.cpp
    src/viewmodel/WeatherViewModel.cpp
    src/viewmodel/CalendarViewModel.cpp
    src/viewmodel/LauncherViewModel.cpp
    src/viewmodel/PcViewModel.cpp
    src/viewmodel/SettingsViewModel.cpp
    src/viewmodel/LinkViewModel.cpp
    src/viewmodel/NetworkViewModel.cpp
    src/viewmodel/ModulesViewModel.cpp
    src/viewmodel/DebugLogViewModel.cpp
    src/viewmodel/LicenseViewModel.cpp
    src/viewmodel/TextEntryViewModel.cpp)
slint_target_sources(rb_ui src/view/app.slint)
target_include_directories(rb_ui PUBLIC src/viewmodel)
target_link_libraries(rb_ui PUBLIC Slint::Slint rb_core)

add_executable(riserbot-slint src/main.cpp)
target_link_libraries(riserbot-slint PRIVATE rb_ui)
target_compile_definitions(riserbot-slint PRIVATE RB_REPO_DIR="${CMAKE_CURRENT_SOURCE_DIR}/..")   # licence texts
target_include_directories(riserbot-slint PRIVATE test)   # png.h for --snapshot

# Windows: put the Slint DLL next to the exe
if(WIN32)
    add_custom_command(TARGET riserbot-slint POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different $<TARGET_RUNTIME_DLLS:riserbot-slint> $<TARGET_FILE_DIR:riserbot-slint>
        COMMAND_EXPAND_LISTS)
endif()

enable_testing()
add_executable(tst_mockbackend test/tst_mockbackend.cpp)
target_link_libraries(tst_mockbackend PRIVATE rb_core)
add_test(NAME mockbackend COMMAND tst_mockbackend)

# UI check without a window on screen: Slint testing backend, synthetic clicks, PNG snapshots
add_executable(ui_check test/ui_check.cpp)
target_link_libraries(ui_check PRIVATE rb_ui)
add_test(NAME ui_check COMMAND ui_check)
if(WIN32)
    add_custom_command(TARGET ui_check POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different $<TARGET_RUNTIME_DLLS:ui_check> $<TARGET_FILE_DIR:ui_check>
        COMMAND_EXPAND_LISTS)
endif()

add_executable(tst_json test/tst_json.cpp)
target_link_libraries(tst_json PRIVATE rb_core)
add_test(NAME json COMMAND tst_json)

add_executable(tst_socketbackend test/tst_socketbackend.cpp)
target_link_libraries(tst_socketbackend PRIVATE rb_core)
add_test(NAME socketbackend COMMAND tst_socketbackend)

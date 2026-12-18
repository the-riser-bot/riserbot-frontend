# Cross-compile riserbot-frontend on an x86_64 PC for the Raspberry Pi (64-bit Raspberry Pi OS).
# Used by scripts/deploy.sh --cross. The sysroot is a copy of the Pi's /usr/include and /usr/lib
# (scripts/deploy.sh --sync-sysroot); its path comes from -DRB_SYSROOT=... or the RB_SYSROOT environment variable.
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR aarch64)
set(CMAKE_C_COMPILER aarch64-linux-gnu-gcc)
set(CMAKE_CXX_COMPILER aarch64-linux-gnu-g++)

if(NOT RB_SYSROOT AND DEFINED ENV{RB_SYSROOT})
  set(RB_SYSROOT "$ENV{RB_SYSROOT}")
endif()
if(RB_SYSROOT)
  set(CMAKE_SYSROOT "${RB_SYSROOT}")
  # Shared libraries (libslint_cpp.so) pull in the Pi's libudev, libinput, ...: let the linker find them in the sysroot
  set(CMAKE_EXE_LINKER_FLAGS_INIT "-Wl,-rpath-link,${RB_SYSROOT}/usr/lib/aarch64-linux-gnu")
endif()

# Programs (cmake, slint-compiler) come from the PC; libraries and headers only from the sysroot / the SDK
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE BOTH)

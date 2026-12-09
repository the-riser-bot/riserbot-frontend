# Cross-compile riserbot-frontend for Raspberry Pi CM4 (Raspberry Pi OS trixie, apt Qt 6.8).
# Used by scripts/deploy.sh --cross. Qt headers/libs come from a sysroot copied from the Pi
# (scripts/sync-sysroot.sh); moc/rcc/qmlcachegen etc. run on the PC from a host Qt (QT_HOST_PATH).
# Dynamic link on purpose: the Pi's own Qt libraries are used at run time.
# Why clang: Ubuntu's aarch64 g++ hard-codes its own glibc/libstdc++ header dirs, which clash with the
# Pi's newer glibc in the sysroot. clang with --sysroot uses the sysroot's GCC headers and libs instead.
# 流程：
#   1. 確認 RB_SYSROOT（Pi 複製下來的 sysroot）-> 2. 指定 clang 與 aarch64 target，用 lld 連結
#   3. 讓 find_package 只在 sysroot 內找 Qt -> 4. 連結時到 sysroot 解析相依函式庫
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR aarch64)

if(NOT DEFINED ENV{RB_SYSROOT} AND NOT DEFINED RB_SYSROOT)
  message(FATAL_ERROR "RB_SYSROOT is not set; run scripts/sync-sysroot.sh first")
endif()
if(NOT DEFINED RB_SYSROOT)
  set(RB_SYSROOT "$ENV{RB_SYSROOT}")
endif()

set(CMAKE_SYSROOT "${RB_SYSROOT}")
set(CMAKE_C_COMPILER clang)
set(CMAKE_CXX_COMPILER clang++)
set(CMAKE_C_COMPILER_TARGET aarch64-linux-gnu)
set(CMAKE_CXX_COMPILER_TARGET aarch64-linux-gnu)
set(CMAKE_LIBRARY_ARCHITECTURE aarch64-linux-gnu)

# Debian puts Qt's CMake packages under usr/lib/<arch>/cmake inside the sysroot
set(CMAKE_FIND_ROOT_PATH "${RB_SYSROOT}")
set(CMAKE_PREFIX_PATH "${RB_SYSROOT}/usr")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

# Shared libraries that Qt depends on are resolved inside the sysroot at link time
set(CMAKE_EXE_LINKER_FLAGS_INIT
    "-fuse-ld=lld -Wl,-rpath-link,${RB_SYSROOT}/usr/lib/aarch64-linux-gnu -Wl,-rpath-link,${RB_SYSROOT}/lib/aarch64-linux-gnu")

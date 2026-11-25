# Shared by shot.sh / check.sh (source it): sets $src (ui folder) and $exe (built riserbot-frontend).
# Screenshots default to the offscreen platform (no display needed); override with QT_QPA_PLATFORM=xcb|wayland.
# Qt outside the system path: export CMAKE_PREFIX_PATH / LD_LIBRARY_PATH before building (see dev.sh).
src="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exe="$src/build/linux/riserbot-frontend"
export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}"

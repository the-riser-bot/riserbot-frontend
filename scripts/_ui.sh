# Shared by shot.sh / check.sh (source it): sets $src (repo root) and $exe (built riserbot-frontend).
# The app draws into an off-screen window for --snapshot, so no display and no mouse/keyboard are needed.
src="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exe="$src/build/linux/riserbot-frontend"
[[ -x "$exe" ]] || exe="$src/build/windows/riserbot-frontend.exe"

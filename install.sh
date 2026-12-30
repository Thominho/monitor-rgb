#!/bin/bash
#
# monitor-rgb installer
#
#   curl -fsSL https://raw.githubusercontent.com/Thominho/monitor-rgb/main/install.sh | bash
#
# Puts the latest signed release into ~/.local/bin (or $PREFIX/bin), turns on automatic updates
# and has the monitor settings restored after every login.
# No sudo. Set AUTOUPDATE=0 or AUTORESTORE=0 to leave either of them off.
set -euo pipefail

URL="https://github.com/Thominho/monitor-rgb/releases/latest/download/monitor-rgb.zip"
BIN="${PREFIX:-$HOME/.local}/bin"
RULE='anchor apple generic and identifier "io.github.thominho.monitor-rgb" and certificate leaf[subject.OU] = "8782UU52UX"'

if [[ "$(uname -s)" != "Darwin" || "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" != "1" ]]; then
  echo "monitor-rgb needs a Mac with Apple silicon." >&2
  exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
echo "Downloading monitor-rgb…"
curl -fsSL "$URL" -o "$tmp/monitor-rgb.zip"
ditto -x -k "$tmp/monitor-rgb.zip" "$tmp"
if ! codesign --verify --strict -R="$RULE" "$tmp/monitor-rgb"; then
  echo "The download is not signed by the author, nothing was installed." >&2
  exit 1
fi
mkdir -p "$BIN"
install -m 0755 "$tmp/monitor-rgb" "$BIN/monitor-rgb"
echo "✓ $BIN/monitor-rgb $("$BIN/monitor-rgb" version)"
[[ "${AUTOUPDATE:-1}" == "0" ]] || "$BIN/monitor-rgb" autoupdate on
[[ "${AUTORESTORE:-1}" == "0" ]] || "$BIN/monitor-rgb" autorestore on

case ":$PATH:" in
  *":$BIN:"*) ;;
  *)
    echo
    echo "$BIN is not on your PATH yet. Add it with:"
    echo "  echo 'export PATH=\"$BIN:\$PATH\"' >> ~/.zshrc && source ~/.zshrc"
    ;;
esac
echo
echo "Next:  monitor-rgb         full colors and smooth text"
echo "       monitor-rgb undo    back to how it was"

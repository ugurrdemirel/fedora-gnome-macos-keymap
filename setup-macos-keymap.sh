#!/usr/bin/env bash
set -euo pipefail

# macOS-style Cmd shortcuts for Fedora (GNOME/Wayland) using keyd
# Run as: sudo bash ./setup-macos-keymap.sh

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [[ $EUID -ne 0 ]]; then
  echo "Please run with sudo: sudo bash $0" >&2
  exit 1
fi

echo "[1/6] Installing keyd (COPR: alternateved/keyd)..."
dnf -y copr enable alternateved/keyd
dnf -y install keyd

echo "[2/6] Writing keyd configuration..."
install -d -m 0755 /etc/keyd
install -m 0644 "$SCRIPT_DIR/default.conf" /etc/keyd/default.conf

echo "[3/6] Enabling keyd service..."
systemctl enable --now keyd

echo "[4/6] Setting up keyd-application-mapper for the user..."
# For application-specific mappings (terminal copy/paste)
TARGET_USER="${SUDO_USER:-$USER}"
TARGET_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
install -d -o "$TARGET_USER" -g "$TARGET_USER" -m 0755 "$TARGET_HOME/.config/keyd"
install -o "$TARGET_USER" -g "$TARGET_USER" -m 0644 "$SCRIPT_DIR/app.conf" "$TARGET_HOME/.config/keyd/app.conf"

# Add the user to the keyd group for keyd-application-mapper (if needed)
if getent group keyd >/dev/null 2>&1; then
  usermod -aG keyd "$TARGET_USER" || true
fi

echo "[5/6] Enabling the keyd-application-mapper user service for $TARGET_USER..."
TARGET_UID=$(id -u "$TARGET_USER")
RUNTIME_DIR="/run/user/$TARGET_UID"
if [[ -S "$RUNTIME_DIR/bus" ]] && su - "$TARGET_USER" -c "XDG_RUNTIME_DIR=$RUNTIME_DIR DBUS_SESSION_BUS_ADDRESS=unix:path=$RUNTIME_DIR/bus systemctl --user enable --now keyd-application-mapper"; then
  echo "keyd-application-mapper.service enabled."
else
  echo "Warning: could not enable keyd-application-mapper.service automatically." >&2
  echo "After logging out and back in, run:" >&2
  echo "  systemctl --user enable --now keyd-application-mapper" >&2
fi

echo "[6/6] Done."
echo
echo "Next steps:"
echo "  - Log out and back in (or reboot)."
echo "  - Test: Cmd+C/V should work in GUI apps; in a terminal Cmd+C copies and Ctrl+C interrupts."
echo
echo "Note: this configuration lives in /etc/keyd/default.conf. To undo:"
echo "  sudo systemctl disable --now keyd && sudo rm -f /etc/keyd/default.conf"

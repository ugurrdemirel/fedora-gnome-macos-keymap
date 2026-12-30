#!/usr/bin/env bash
set -euo pipefail

# Removes the macOS-style Cmd keymap, the GNOME Shell extension and the keyd setup.
# Run as: sudo bash ./uninstall-macos-keymap.sh [--keep-packages]

KEEP_PACKAGES=0
for arg in "$@"; do
  case "$arg" in
    --keep-packages)
      KEEP_PACKAGES=1
      ;;
    -h|--help)
      echo "Usage: sudo bash $0 [--keep-packages]"
      echo "  --keep-packages  keep the keyd package and its COPR repository installed"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg (try --help)" >&2
      exit 1
      ;;
  esac
done

EXT_UUID="keyd@keyd.rvaiya.github.com"

if [[ $EUID -ne 0 ]]; then
  echo "Please run this script with sudo: sudo bash $0" >&2
  exit 1
fi

TARGET_USER="${SUDO_USER:-}"
if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" ]]; then
  echo "Could not determine your regular user account." >&2
  echo "Run the script with sudo from your own shell (not from 'sudo -i' or a root shell):" >&2
  echo "  sudo bash $0" >&2
  exit 1
fi

TARGET_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
TARGET_UID=$(id -u "$TARGET_USER")
RUNTIME_DIR="/run/user/$TARGET_UID"

echo "[1/5] Disabling the keyd GNOME Shell extension..."
if command -v gnome-extensions >/dev/null 2>&1 && [[ -S "$RUNTIME_DIR/bus" ]]; then
  su - "$TARGET_USER" -c "XDG_RUNTIME_DIR=$RUNTIME_DIR DBUS_SESSION_BUS_ADDRESS=unix:path=$RUNTIME_DIR/bus gnome-extensions disable $EXT_UUID" >/dev/null 2>&1 || true
fi
# The extension stops the mapper when disabled; make sure no instance is left behind.
pkill -u "$TARGET_UID" -f keyd-application-mapper 2>/dev/null || true

echo "[2/5] Removing user configuration and the GNOME Shell extension..."
rm -rf "$TARGET_HOME/.local/share/gnome-shell/extensions/$EXT_UUID"
rm -f "$TARGET_HOME/.config/keyd/app.conf" "$TARGET_HOME/.config/keyd/app.log" "$TARGET_HOME/.config/keyd/app.lock"
rmdir "$TARGET_HOME/.config/keyd" 2>/dev/null || true
rm -f "$RUNTIME_DIR/keyd.fifo"

echo "[3/5] Stopping keyd and removing the keyd configuration..."
systemctl disable --now keyd 2>/dev/null || true
rm -f /etc/keyd/default.conf
rmdir /etc/keyd 2>/dev/null || true

echo "[4/5] Removing $TARGET_USER from the keyd group..."
if getent group keyd >/dev/null 2>&1; then
  gpasswd -d "$TARGET_USER" keyd >/dev/null 2>&1 || true
fi

if [[ $KEEP_PACKAGES -eq 0 ]]; then
  echo "[5/5] Removing the keyd package and COPR repository..."
  dnf -y remove keyd || true
  dnf -y copr remove alternateved/keyd || true
else
  echo "[5/5] Keeping the keyd package and COPR repository (--keep-packages)."
fi

echo
echo "Done. Log out and back in (or reboot) to apply all changes."

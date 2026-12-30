#!/usr/bin/env bash
set -euo pipefail

# macOS-style Cmd shortcuts for Fedora (GNOME) using keyd
# Run as: sudo bash ./setup-macos-keymap.sh

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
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
TARGET_GROUP=$(id -gn "$TARGET_USER")

echo "[1/6] Installing keyd (COPR: alternateved/keyd)..."
dnf -y copr enable alternateved/keyd
dnf -y install keyd

echo "[2/6] Writing keyd configuration..."
install -d -m 0755 /etc/keyd
install -m 0644 "$SCRIPT_DIR/default.conf" /etc/keyd/default.conf

echo "[3/6] Enabling keyd service..."
systemctl enable --now keyd

echo "[4/6] Installing user configuration for $TARGET_USER..."
# Application-specific mappings (terminal copy/paste, ...)
install -d -o "$TARGET_USER" -g "$TARGET_GROUP" -m 0755 "$TARGET_HOME/.config/keyd"
install -o "$TARGET_USER" -g "$TARGET_GROUP" -m 0644 "$SCRIPT_DIR/app.conf" "$TARGET_HOME/.config/keyd/app.conf"

# keyd-application-mapper talks to /var/run/keyd.socket, which requires the keyd group
if getent group keyd >/dev/null 2>&1; then
  usermod -aG keyd "$TARGET_USER" || true
fi

echo "[5/6] Installing the keyd GNOME Shell extension for $TARGET_USER..."
# keyd-application-mapper can only track the focused window on GNOME through the
# keyd GNOME Shell extension, which also starts and stops the mapper itself.
# The extension ships inside the keyd package (/usr/share/keyd/gnome-extension-45).
# It is copied to the user's extension directory with GNOME 50 and 51 added to
# shell-version and a fix for global.stage.get_title(), which no longer exists in
# current GNOME versions. Upstream only lists GNOME 45-49 (keyd 2.6.0):
#   https://github.com/rvaiya/keyd/issues/1322
#   https://github.com/rvaiya/keyd/pull/1270
EXT_SRC=""
for d in /usr/share/keyd/gnome-extension-45 /usr/local/share/keyd/gnome-extension-45; do
  if [[ -f "$d/extension.js" && -f "$d/metadata.json" ]]; then
    EXT_SRC="$d"
    break
  fi
done
EXT_DST="$TARGET_HOME/.local/share/gnome-shell/extensions/$EXT_UUID"

if [[ -n "$EXT_SRC" ]]; then
  install -d -o "$TARGET_USER" -g "$TARGET_GROUP" -m 0755 "$EXT_DST"
  if python3 - "$EXT_SRC" "$EXT_DST" <<'PY'
import json
import os
import sys

src, dst = sys.argv[1], sys.argv[2]

with open(os.path.join(src, "metadata.json")) as f:
    meta = json.load(f)
versions = {str(v) for v in meta.get("shell-version", [])} | {
    "45", "46", "47", "48", "49", "50", "51",
}
meta["shell-version"] = sorted(versions, key=int)
with open(os.path.join(dst, "metadata.json"), "w") as f:
    json.dump(meta, f, indent=4)
    f.write("\n")

with open(os.path.join(src, "extension.js")) as f:
    js = f.read()
old = "send(`system-modal\t${global.stage.get_title()}\\n`);"
new = (
    "const win = global.display.focus_window;\n"
    "\t\t\t\tconst title = win ? win.get_title() : '';\n"
    "\t\t\t\tsend(`system-modal\t${title}\\n`);"
)
js = js.replace(old, new)
with open(os.path.join(dst, "extension.js"), "w") as f:
    f.write(js)
PY
  then
    chown -R "$TARGET_USER:$TARGET_GROUP" "$EXT_DST"
    echo "Installed GNOME Shell extension: $EXT_DST"
  else
    echo "Warning: could not install the GNOME Shell extension; terminal shortcuts will not work until it is set up manually (see README.md)." >&2
  fi
else
  echo "Warning: keyd GNOME extension files not found under /usr/share/keyd; skipping." >&2
  echo "Terminal shortcuts will not work until the extension is set up manually (see README.md)." >&2
fi

echo "[6/6] Done."
echo
echo "Next steps:"
echo "  1. Log out and back in (or reboot) so the keyd group membership applies"
echo "     and GNOME Shell discovers the extension."
echo "  2. Enable the GNOME Shell extension:"
echo "       gnome-extensions enable $EXT_UUID"
echo "     (or enable \"keyd\" in the Extensions app). It starts"
echo "     keyd-application-mapper automatically."
echo "  3. Test: Cmd+C/V should work in GUI apps; in a terminal Cmd+C copies"
echo "     and the physical Ctrl+C still interrupts."
echo
echo "Note: the configuration is in /etc/keyd/default.conf."
echo "To uninstall, run: sudo bash $SCRIPT_DIR/uninstall-macos-keymap.sh"

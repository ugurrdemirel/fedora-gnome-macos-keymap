# macOS-style Cmd keymap for Fedora GNOME (keyd)

[`keyd`](https://github.com/rvaiya/keyd) config that makes macOS `Cmd (⌘)` shortcuts work on Fedora + GNOME — for people coming from a Mac.

Built for an Apple Silicon MacBook running [AuroraSilicon](https://github.com/aurora-silicon/fedora-aurora) (Aurora Fedora Remix for Apple Silicon, Asahi Linux), but works on any Fedora GNOME install.

## What it does

| Shortcut | Action |
| --- | --- |
| `Cmd+C/V/X/Z/A/S/F/T/W/N/...` | `Ctrl+...` in GUI apps (copy, paste, undo, save, find, new tab, ...) |
| `Cmd+Shift+...` | Same with `Shift` (e.g. `Cmd+Shift+T` → `Ctrl+Shift+T`) |
| `Cmd+Tab` / `Cmd+Shift+Tab` | Switch apps (`Alt+Tab` / `Alt+Shift+Tab`) |
| `` Cmd+` `` / `` Cmd+Shift+` `` | Switch windows of the current app (`` Alt+` `` / `` Alt+Shift+` ``) |
| `Cmd+Q` | Close window (`Alt+F4`) |
| `Cmd+Left/Right` | Beginning / end of line (`Home` / `End`) |
| `Cmd+Up/Down` | Beginning / end of document (`Ctrl+Home` / `Ctrl+End`) |
| `Cmd+Backspace` / `Cmd+Delete` | Delete to beginning / end of line (`Ctrl+U` / `Ctrl+K`) |
| Tap `Cmd` | GNOME Overview (`Super`) |
| Hold `Cmd` | Shortcut layer (`Cmd` behaves like `Ctrl`) |
| Physical `Ctrl` | Untouched — `Ctrl+C` still interrupts in the terminal |

In terminals (Ptyxis, GNOME Terminal) `Cmd+C/V/T/W/N/F/...` map to `Ctrl+Shift+...`.

## Installation

```bash
git clone https://github.com/ugurrdemirel/fedora-gnome-macos-keymap.git
cd fedora-macos-keymap
sudo bash ./setup-macos-keymap.sh
```

Then **log out and back in** and enable the GNOME extension (installed by the script; it starts `keyd-application-mapper` automatically):

```bash
gnome-extensions enable keyd@keyd.rvaiya.github.com
```

Test: `Cmd+C`/`Cmd+V` in a GUI app, tap `Cmd` for the Overview, and in a terminal `Cmd+C` copies while physical `Ctrl+C` still interrupts.

Requires Fedora + GNOME, [`keyd`](https://github.com/rvaiya/keyd) (installed from the `alternateved/keyd` COPR by the script) and Python 3.

> **Wayland?** Not required. `keyd` works at the kernel level, so the keymap also works on X11 or a TTY. Only the terminal remapping needs the GNOME Shell extension, which works on both Wayland and X11.

## Files

| File | Installed to | Purpose |
| --- | --- | --- |
| `default.conf` | `/etc/keyd/default.conf` | Main keymap |
| `app.conf` | `~/.config/keyd/app.conf` | Terminal-specific overrides |
| `setup-macos-keymap.sh` | — | Installer |
| `uninstall-macos-keymap.sh` | — | Removes everything (`--keep-packages` keeps `keyd`) |

## Notes

- Tested on an Apple Silicon MacBook with AuroraSilicon 45 (Fedora 45, GNOME, Wayland, aarch64 / Asahi Linux).
- **GNOME 50/51:** keyd 2.6.0's extension only supports GNOME 45–49, so the setup script installs a patched copy to `~/.local/share/gnome-shell/extensions/keyd@keyd.rvaiya.github.com`.
- Holding `Cmd` does not send `Super`, so GNOME shortcuts that need `Super` held (e.g. `Super+Left` tiling) are not reachable with `Cmd`.
- Not a 1:1 clone: `Cmd+Q` closes the window instead of quitting the app; `Cmd+H` / `Cmd+M` just send `Ctrl+H` / `Ctrl+M`.
- Customize `/etc/keyd/default.conf`, then `sudo keyd reload`. Window classes in `app.conf` are normalized (`org.gnome.Ptyxis` → `org-gnome-ptyxis`); `keyd-application-mapper -v` prints the active one.

## Uninstall

```bash
sudo bash ./uninstall-macos-keymap.sh
```

Log out and back in afterwards.

## License

[MIT](LICENSE) · built on [keyd](https://github.com/rvaiya/keyd) by Ryan Vaiya

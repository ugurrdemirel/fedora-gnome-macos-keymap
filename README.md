# macOS-style Cmd keymap for Fedora GNOME (keyd)

A [`keyd`](https://github.com/rvaiya/keyd) configuration that makes Fedora + GNOME feel like macOS for people who are used to Mac keyboard shortcuts.

I installed Fedora on my MacBook with [Aurora](https://getaurora.dev/) (Aurora Fedora Remix for Apple Silicon) and kept stumbling over shortcuts: my fingers are wired to `Cmd (⌘)`, not `Ctrl`/`Alt`/`Super`. This project remaps the `Cmd` keys at the kernel input level so that everyday shortcuts feel as close to macOS as possible, while keeping the physical `Ctrl` key intact for terminal interrupts and Linux habits.

## Features

| Shortcut | Action |
| --- | --- |
| `Cmd+C/V/X/Z/A/S/F/T/W/N/...` | Acts as `Ctrl+...` in GUI apps (copy, paste, cut, undo, select all, save, find, new tab/window, ...) |
| `Cmd+Shift+...` | Works as expected with `Shift` (e.g. `Cmd+Shift+T` → `Ctrl+Shift+T`, `Cmd+Shift+Z` → redo) |
| `Cmd+Tab` / `Cmd+Shift+Tab` | Switch applications (`Alt+Tab` / `Alt+Shift+Tab`) |
| `` Cmd+` `` / `` Cmd+Shift+` `` | Switch windows of the current app (`` Alt+` `` / `` Alt+Shift+` ``) |
| `Cmd+Q` | Close window (`Alt+F4`) |
| `Cmd+Left` / `Cmd+Right` | Beginning / end of line (`Home` / `End`) |
| `Cmd+Up` / `Cmd+Down` | Beginning / end of document (`Ctrl+Home` / `Ctrl+End`) |
| `Cmd+Backspace` / `Cmd+Delete` | Delete to beginning / end of line (`Ctrl+U` / `Ctrl+K`) |
| Tap `Cmd` | GNOME Overview (`Super`) |
| Hold `Cmd` | Activates the macOS-style shortcut layer |
| Physical `Ctrl` | Unchanged — `Ctrl+C` still interrupts a command in the terminal |

In terminals (Ptyxis, GNOME Terminal) `Cmd+C/V/T/W/N/F/...` are additionally remapped to `Ctrl+Shift+...`, so `Cmd+C` copies instead of sending `^C` to the shell.

## Requirements

- Fedora with GNOME (developed and tested on Aurora 45 / Fedora 45, aarch64, Wayland)
- [`keyd`](https://github.com/rvaiya/keyd) — installed by the setup script from the [`alternateved/keyd` COPR](https://copr.fedorainfracloud.org/coprs/alternateved/keyd/)
- Python 3 (used by `keyd-application-mapper` and the setup script; preinstalled on Fedora)

### Is Wayland required?

**No.** `keyd` works at the kernel input layer (evdev/uinput), so the main keymap in `default.conf` is independent of the display server: it works on Wayland, on X11, and even in a TTY. The configuration was developed on GNOME/Wayland (and GNOME 50+ is Wayland-only anyway), but Wayland itself is not a requirement.

Only the optional per-application mapping (`app.conf`, used for the terminal shortcuts above) needs to know which window is focused. On GNOME that information comes from the keyd GNOME Shell extension, which works on both Wayland and X11. `keyd-application-mapper` also supports focus tracking on X11, KDE, Sway/wlroots and COSMIC, but the installer in this repository targets GNOME.

## Installation

```bash
git clone https://github.com/ugurrdemirel/fedora-macos-keymap.git
cd fedora-macos-keymap
sudo bash ./setup-macos-keymap.sh
```

The script:

1. enables the `alternateved/keyd` COPR and installs `keyd`;
2. installs `default.conf` to `/etc/keyd/default.conf` and enables/starts `keyd.service`;
3. installs `app.conf` to `~/.config/keyd/app.conf` and adds your user to the `keyd` group;
4. installs the keyd GNOME Shell extension into `~/.local/share/gnome-shell/extensions/keyd@keyd.rvaiya.github.com` (see [GNOME 50/51](#notes-and-troubleshooting)).

Then:

1. **Log out and back in** (or reboot). This applies the `keyd` group membership and lets GNOME Shell discover the extension.
2. Enable the extension:
   ```bash
   gnome-extensions enable keyd@keyd.rvaiya.github.com
   ```
   or enable **keyd** in the Extensions app. The extension starts `keyd-application-mapper` when enabled and stops it when disabled.
3. Try it out: `Cmd+C` / `Cmd+V` in a GUI app, tap `Cmd` for the Overview, and in a terminal `Cmd+C` should copy while physical `Ctrl+C` still interrupts.

### Manual installation (other distros)

Copy `default.conf` to `/etc/keyd/default.conf` and `app.conf` to `~/.config/keyd/app.conf`, enable `keyd`, and add your user to the `keyd` group. Start `keyd-application-mapper` at login (for example `keyd-application-mapper -d`); on GNOME, once the extension is installed and enabled, this happens automatically.

## Files

| File | Installed to | Purpose |
| --- | --- | --- |
| `default.conf` | `/etc/keyd/default.conf` | Global keymap: `Cmd` overload, `mac_cmd` shortcut layer, navigation keys |
| `app.conf` | `~/.config/keyd/app.conf` | Per-application overrides for `keyd-application-mapper` (terminals) |
| `setup-macos-keymap.sh` | — | Installer for Fedora + GNOME |
| `uninstall-macos-keymap.sh` | — | Removes the keymap, the extension and the keyd setup |

## How it works

- `leftmeta = overload(mac_cmd, leftmeta)` and `rightmeta = overload(mac_cmd, rightmeta)` (the Mac `Cmd` keys): tapping sends `Super` (which opens the GNOME Overview), holding activates the `mac_cmd` layer.
- `[mac_cmd:C]` is a layer with the `Ctrl` modifier attached. Keys without an explicit binding behave like `Ctrl+key` (`Cmd+1` → `Ctrl+1`, `Cmd+=` → `Ctrl+=`, ...). Explicit bindings such as `a = C-a` ignore the attached modifier and send exactly the right-hand side; modifiers held on the keyboard still combine, so `Cmd+Shift+T` → `Ctrl+Shift+T` and `Cmd+Shift+Left` → `Shift+Home`.
- `tab = swapm(appswitch, A-tab)` swaps the active `mac_cmd` layer for `appswitch` while `Cmd` is held and sends `Alt+Tab`. `[appswitch:A]` is intentionally empty: it keeps `Alt` held, so repeated `Tab` / `` ` `` presses while holding `Cmd` keep cycling (`Alt+Tab` / `` Alt+` ``, reversed with `Shift`).
- `Cmd+Left/Right` map to `Home`/`End` and `Cmd+Up/Down` to `Ctrl+Home`/`Ctrl+End`, matching macOS line/document navigation in most apps.
- `q = A-f4` closes the focused window; unlike macOS `Cmd+Q`, this closes the window rather than quitting the whole application.
- `app.conf` is applied on top of the global keymap whenever a matching window is focused, which is how terminals get `Ctrl+Shift+...` while the global layer stays unchanged.
- The keyd GNOME Shell extension reports the focused window to `keyd-application-mapper` and starts/stops the mapper with the extension.

## Customizing

- Global shortcuts: edit `/etc/keyd/default.conf`, then run `sudo keyd reload`. (The script copies the files, so re-running it overwrites your edits.)
- Key names: `sudo keyd monitor` prints the names of the keys you press (`sudo systemctl stop keyd` first to see raw input); see `man keyd` for the configuration language.
- Per-application overrides: edit `~/.config/keyd/app.conf`; the mapper reloads it when saved. To find the class and title of a window, stop the running mapper and run it in verbose mode:
  ```bash
  pkill -f keyd-application-mapper
  keyd-application-mapper -v
  ```
  It prints `Active window: <class>|<title>` using normalized names: lowercase, with each run of non-alphanumeric characters replaced by `-` (`org.gnome.Ptyxis` → `org-gnome-ptyxis`). Wildcards (`*`) are supported, e.g. `[*ptyxis*]`. When done, press `Ctrl+C` and start it again with `keyd-application-mapper -d`, or restart it through the GNOME extension (`gnome-extensions disable keyd@keyd.rvaiya.github.com && gnome-extensions enable keyd@keyd.rvaiya.github.com`).

## Uninstall

```bash
sudo bash ./uninstall-macos-keymap.sh
```

The script disables and removes the GNOME Shell extension, stops `keyd`, removes `/etc/keyd/default.conf` and `~/.config/keyd/app.conf`, removes your user from the `keyd` group, and uninstalls the `keyd` package and its COPR repository. Pass `--keep-packages` to keep `keyd` and the COPR repository installed.

Log out and back in (or reboot) afterwards.

Manual equivalent:

```bash
gnome-extensions disable keyd@keyd.rvaiya.github.com
rm -rf ~/.local/share/gnome-shell/extensions/keyd@keyd.rvaiya.github.com
sudo systemctl disable --now keyd
sudo rm -f /etc/keyd/default.conf
rm -f ~/.config/keyd/app.conf
sudo dnf remove keyd            # optional
sudo gpasswd -d "$USER" keyd    # optional, removes you from the keyd group
```

## Notes and troubleshooting

- **Tested on:** Apple Silicon MacBook running Aurora 45 (Fedora 45, GNOME, Wayland, aarch64). The core keymap should work on any Fedora (or Linux) machine with keyd; the installer is Fedora/GNOME-specific.
- **GNOME 50/51:** keyd 2.6.0's GNOME extension only declares GNOME 45–49, and its COPR subpackage requires `gnome-shell < 50`. The setup script therefore copies the extension that ships with `keyd` (`/usr/share/keyd/gnome-extension-45`) into your user extensions, adds GNOME 50 and 51 to `shell-version`, and replaces the call to `global.stage.get_title()` (removed from GNOME Shell) with a safe fallback. See [rvaiya/keyd#1322](https://github.com/rvaiya/keyd/issues/1322) and [rvaiya/keyd#1270](https://github.com/rvaiya/keyd/pull/1270). If the extension stops loading after a future GNOME upgrade, add the new version to `shell-version` in `~/.local/share/gnome-shell/extensions/keyd@keyd.rvaiya.github.com/metadata.json`, or check upstream.
- **Atomic Fedora (Aurora):** on immutable systems, new packages are layered and only become available after a reboot. If the script stops while enabling the service, reboot and run it again; it is safe to re-run.
- **`Super` shortcuts:** holding `Cmd` activates its own layer and does not send `Super`, so GNOME shortcuts that require holding `Super` (window tiling with `Super+Left/Right`, `Super+1..9`, ...) cannot be triggered with `Cmd`. On a MacBook keyboard there is no dedicated `Super` key, so add your own bindings to `default.conf` if you need them. Tapping `Cmd` still sends `Super` (Overview).
- **Not a 100% clone:** macOS-only behaviors such as quitting the whole app (`Cmd+Q`), hiding the app (`Cmd+H`) or minimizing (`Cmd+M`) map to `Alt+F4`, `Ctrl+H` and `Ctrl+M` here. Add your own bindings if you want different behavior.
- **Trackpad `disable-while-typing`:** `keyd` creates a virtual keyboard; if the MacBook trackpad stops ignoring touches while typing, add this to `/etc/libinput/local-overrides.quirks` (from the keyd FAQ):
  ```
  [Serial Keyboards]
  MatchUdevType=keyboard
  MatchName=keyd*keyboard
  AttrKeyboardIntegration=internal
  ```
- **Locked out by a bad config?** Press `Backspace+Esc+Enter` to make keyd terminate (see the keyd README).
- **No `keyd-application-mapper` systemd user service:** keyd's Fedora package does not ship one. On GNOME the extension starts `keyd-application-mapper -d` itself, so `systemctl --user enable --now keyd-application-mapper` is not needed (and there is no such unit).

## Credits

- [keyd](https://github.com/rvaiya/keyd) by Ryan Vaiya (MIT) — the remapping daemon and the GNOME Shell extension this setup is built on.
- [Aurora](https://getaurora.dev/) — the Fedora-based desktop used for testing on Apple Silicon.

## License

[MIT](LICENSE)

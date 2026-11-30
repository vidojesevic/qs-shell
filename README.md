# quickshell

Hyprland bar and notification daemon built with [Quickshell](https://quickshell.org). Tokyo Night colors.

## Bar

Workspaces (per-monitor), weather, clock, keyboard layout, CPU, memory, Docker, Claude usage, Bluetooth, WiFi, volume, battery, session.

Most widgets open a popup on click — not just a readout:

- **WiFi** — scan, connect, disconnect, toggle radio (`nmcli`)
- **Bluetooth** — pair, connect, trust, toggle adapter
- **Docker** — containers grouped by compose project, start/stop/restart
- **Claude usage** — tokens spent in the active 5 hour window, per model and per project. Turns red and sends a desktop warning past 80%
- **Volume** — per-sink and per-app sliders, output switching (`pactl`)
- **CPU / Memory / Battery** — live graphs, per-core load, top processes
- **Clock** — calendar
- **Session** — lock, suspend, reboot, poweroff (`loginctl`)

## Notifications

Popup toasts plus a notification center with history, grouping and inline actions.

## Settings

`SUPER + SHIFT + H` (`qs ipc call settings toggle`) opens a modal: network, Bluetooth, sound, displays (side, refresh rate, internal name), appearance, bar widgets, notifications, screensaver, system facts, and the laptop's own hardware switches. The last one needs a page for your machine in `settings/hardware/local/` (gitignored). Without one, it shows a short brief; see [settings/hardware/README.md](settings/hardware/README.md) for a guide and a ThinkPad example.

## Install

```sh
git clone <repo> ~/.config/quickshell
cd ~/.config/quickshell
cp config.default.js config.js
ln -s catppuccin.js theme/current.js
qs
```

`config.js` and `theme/current.js` are local and gitignored. Quickshell does
not start without them.

Upgrading a clone from before this split: the pull deletes `config.js` and
`theme/current.js`. Copy your `config.js` somewhere before you pull. After
the pull, put it back, or run the `cp` and `ln -s` lines above if the files
are missing.

Requires: Hyprland, Quickshell, a Nerd Font. Optional per widget: `nmcli`, `pactl`, `docker`, `curl`, `python3`, `notify-send`.

## Config

Font, bar height, monitors, widgets, notifications and screensaver live in
`config.js`, your local copy of [config.default.js](config.default.js). The
settings modal writes its changes to `config.js`. Monitor workspace ranges
are in [qsbar/Bar.qml](qsbar/Bar.qml).

When `config.default.js` gets a new key, the shell sends a notification at
start that lists the keys `config.js` does not have. Copy them over from
`config.default.js`. The shell does not change `config.js` by itself.

Colors come from the theme. `theme/switch.sh <name>` (catppuccin, onedark,
dracula, tokyonight, ember) links `theme/current.js` to a theme and
`theme/wallpaper` to `~/.config/walls/<wallpaper>`, restarts `swaybg`, and
also themes other apps on this machine (read the script first). The shell
itself does not need `theme/wallpaper`.

## License

MIT

# qs-shell

A desktop shell for [Hyprland](https://hyprland.org), built with
[Quickshell](https://quickshell.org): bar, notifications, settings modal,
app launcher, theme switcher, screensaver and polkit prompt. Five color
themes; Catppuccin is the default.

<!--
Screenshots go in screenshots/ and show here:
![Desktop with the bar](screenshots/desktop.png)
![Settings modal](screenshots/settings.png)
-->

## Requirements

- Hyprland. Tested on 0.57 with the Lua config. Only Settings → Displays
  needs the Lua config; the rest works with `hyprland.conf` too.
- Quickshell. Tested on 0.3.2.
- A Nerd Font. The default is JetBrainsMono Nerd Font.

Some widgets need a tool. Without it, that widget shows nothing:

| Tool | Used by |
|---|---|
| `nmcli` (NetworkManager) | Wi-Fi widget, Settings → Network |
| `pactl` (PipeWire or PulseAudio) | Volume widget, Settings → Sound |
| `power-profiles-daemon` | Settings → Power |
| `docker` | Docker widget |
| `curl` | Weather widget |
| `python3` | Claude usage widget |
| `nvidia-smi` | GPU widget (NVIDIA only) |
| `notify-send` | Warnings from the shell |

## Install

The shell goes in its own folder, `~/.config/quickshell/qs-shell`, so it
does not mix with other Quickshell configs.

```sh
git clone https://github.com/vidojesevic/qs-shell.git ~/.config/quickshell/qs-shell
cd ~/.config/quickshell/qs-shell
cp config.default.js config.js
ln -s catppuccin.js theme/current.js
qs -c qs-shell
```

`-c qs-shell` picks the folder by name. Quickshell ignores named folders
when `~/.config/quickshell/shell.qml` exists, so move that file away first,
or start the shell by path: `qs -p ~/.config/quickshell/qs-shell`.

`config.js` and `theme/current.js` are your local files and are not in git.
Quickshell does not start without them.

To start the shell with Hyprland, add to your config:

```lua
-- Lua config
hl.exec_cmd("qs -c qs-shell")
```

```ini
# hyprland.conf
exec-once = qs -c qs-shell
```

## Keybinds

The shell has no keybinds of its own. Each part opens through
`qs ipc -c qs-shell call <target> <function>`, so you bind the keys in
Hyprland. Example binds:

```lua
-- Lua config
hl.bind("SUPER + SHIFT + D", hl.dsp.exec_cmd("qs ipc -c qs-shell call launcher toggle"))
hl.bind("SUPER + N", hl.dsp.exec_cmd("qs ipc -c qs-shell call notifications toggle"))
hl.bind("SUPER + SHIFT + H", hl.dsp.exec_cmd("qs ipc -c qs-shell call settings toggle"))
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd("qs ipc -c qs-shell call theme toggle"))
hl.bind("SUPER + SHIFT + Escape", hl.dsp.exec_cmd("qs ipc -c qs-shell call screensaver toggle"))
```

```ini
# hyprland.conf
bind = SUPER SHIFT, D, exec, qs ipc -c qs-shell call launcher toggle
bind = SUPER, N, exec, qs ipc -c qs-shell call notifications toggle
bind = SUPER SHIFT, H, exec, qs ipc -c qs-shell call settings toggle
bind = SUPER SHIFT, T, exec, qs ipc -c qs-shell call theme toggle
bind = SUPER SHIFT, Escape, exec, qs ipc -c qs-shell call screensaver toggle
```

`qs ipc -c qs-shell show` lists every target and function.

## Bar

Workspaces (per monitor), weather, clock, keyboard layout, CPU, memory,
GPU, Docker, Claude usage, mail, Bluetooth, Wi-Fi, volume, screen
brightness, displays, battery, session.

Most widgets open a popup on click:

- **Wi-Fi**: scan, connect, disconnect, radio on/off (`nmcli`)
- **Bluetooth**: pair, connect, trust, adapter on/off
- **Docker**: containers by compose project, start/stop/restart
- **Claude usage**: tokens used in the current 5-hour window, per model and
  per project, read from `~/.claude`. Turns red and sends a warning past
  `dangerLevel` (80% by default)
- **Mail**: unread count from Thunderbird's `folderCache.json`. Inbox only,
  unless `inboxOnly` is false
- **Volume**: output and app volume, output switching (`pactl`)
- **CPU / Memory / GPU / Battery**: live graphs, per-core load, top
  processes
- **Clock**: calendar
- **Session**: lock, suspend, reboot, power off (`loginctl`)

Turn a widget off with `enabled: false` in `config.js`. The weather city is
`widgets.weather.city`.

## Notifications

Popup toasts and a notification center with history, grouping and inline
actions. The shell is the notification daemon, so stop any other one
(`mako`, `dunst`, `swaync`).

## Settings

`qs ipc -c qs-shell call settings toggle` opens a modal with these sections: Network,
Bluetooth, Sound, Power, Displays, Appearance, Bar, Notifications,
Screensaver, System, and Hardware.

- **Power**: power profile (power saver, balanced, performance).
- **Sound**: master volume, default output, and volume and output for each
  app, so one app can play on headphones and another on speakers.
- **Displays**: monitor order (drag to swap) and refresh rate. Set at
  runtime with `hyprctl eval`; your Hyprland config is not edited. The
  internal monitor name must match your Hyprland config.
- **Hardware**: needs a page for your machine in `settings/hardware/local/`
  (not in git). Without one, it shows a short guide. See
  [settings/hardware/README.md](settings/hardware/README.md) for a ThinkPad
  example.

Changes in the other sections are saved to `config.js`.

## Other parts

- **Launcher**: app search. `qs ipc -c qs-shell call launcher toggle`.
- **Theme switcher**: pick a theme, `qs ipc -c qs-shell call theme toggle`. See
  [Themes](#themes).
- **Screensaver**: animated text that moves, so the screen does not burn
  in. Starts only by hand, `qs ipc -c qs-shell call screensaver toggle`.
- **Polkit prompt**: password dialog for `pkexec`. Stays idle when another
  polkit agent runs.
- **Recording badge**: a border and a timer around a screen recording. Your
  own recording script calls it:
  `qs ipc -c qs-shell call recording region <x> <y> <w> <h>`,
  `qs ipc -c qs-shell call recording monitor <name>`, `qs ipc -c qs-shell call recording stop`.

## Config

Font, bar height, monitors, widgets, notifications and screensaver are in
`config.js`, your copy of [config.default.js](config.default.js).
Workspace ranges for each monitor are in [qsbar/Bar.qml](qsbar/Bar.qml).

When `config.default.js` gets a new key, the shell sends a notification at
start with the keys that `config.js` does not have. Copy them from
`config.default.js`. The shell does not change `config.js` by itself.

## Themes

Themes: catppuccin, onedark, dracula, tokyonight, ember.
`theme/current.js` is a link to one of them. To change it by hand:

```sh
ln -sf dracula.js theme/current.js
qs ipc -c qs-shell call shell reload
```

The theme switcher runs `theme/switch.sh <name>`. This script also sets a
wallpaper from `~/.config/walls/` and themes other apps on the author's
machine. Read it before you use it.

## Upgrading

From a clone made before `config.js` left git: the pull deletes `config.js`
and `theme/current.js`. Copy your `config.js` to a safe place before you
pull. After the pull, put it back. If the files are missing, run the `cp`
and `ln -s` lines from [Install](#install).

## License

MIT

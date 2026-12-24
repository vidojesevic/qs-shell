.import "theme/current.js" as Theme

const colors = Theme.colors
const text = Theme.text

const bar = {
    fontFamily: "JetBrainsMono Nerd Font",
    // fontFamily: "Ubuntu Mono",
    fontSize: 14,
    height: 30,
    padding: 2
}

/**
 * Monitors
 * @description internal must match INTERNAL in
 *              ~/.config/hypr/configuration/monitors.lua.
 *              externalSide puts the first other monitor "left" or "right"
 *              of the internal one. internalRate and externalRate are in Hz;
 *              0 keeps the current rate. A rate the monitor does not
 *              offer is skipped. The shell sets these at runtime and never
 *              edits the Hyprland config.
 */
const monitors = {
    internal: "eDP-1",
    externalSide: "left",
    internalRate: 0,
    externalRate: 0
}

/**
 * Bar widgets
 * @description enabled: false hides a widget and its separator.
 *              workspaces and clock stay on. refresh is in seconds.
 */
const widgets = {
    workspaces: { enabled: true },
    clock: { enabled: true },
    cpu: { enabled: true },
    memory: { enabled: true, alertLevel: 80 },
    gpu: { enabled: true },
    battery: { enabled: true },
    docker: { enabled: true },
    claude: { enabled: true, dangerLevel: 80, refresh: 60 },
    keyboard: { enabled: true },
    weather: { enabled: true, city: "Belgrade", refresh: 600 },
    mail: { enabled: true, refresh: 60, inboxOnly: true },
    bluetooth: { enabled: true },
    media: { enabled: true },
    volume: { enabled: true },
    wifi: { enabled: true },
    screen: { enabled: true },
    display: { enabled: true },
    session: { enabled: true }
}

const notifications = {
    timeout: 5000
}

/**
 * Screensaver
 * @description Text animation on a black screen. Manual start only, with
 *              SUPER + SHIFT + Escape (qs ipc call screensaver toggle).
 *              The same keybind closes it.
 * @reload      Quickshell reloads by itself when you save this file. If the
 *              old values still show, force a reload:
 *              qs ipc call shell reload
 */
const screensaver = {
    text: "Dejane Sušče",
    fontSize: 96,
    animation: "dvd" // decrypt, typewriter, drop, scatter, wave, dvd
}

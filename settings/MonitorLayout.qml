pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

import "../config.js" as Config

// Puts the external monitor left or right of the internal one and sets the
// saved refresh rates (monitors block in config.js). Runs at shell start, so
// also after Apply, and when a monitor connects. It changes Hyprland at
// runtime with `hyprctl eval 'hl.monitor(...)'`; the Lua config ignores
// `hyprctl keyword`. Nothing is written to ~/.config/hypr, so a Hyprland
// reload brings back the rules from monitors.lua.
Scope {
    id: layout

    // Live state from `hyprctl monitors -j`.
    property var monitors: []

    readonly property var internal: layout.internalOf(layout.monitors)
    readonly property var external: layout.externalOf(layout.monitors)

    // A refresh or apply that arrives while a process runs is kept here and
    // done after it ends. Setting running on a running Process does nothing.
    property bool applyAfterRead: false
    property bool readAgain: false

    function internalOf(monitors) {
        return monitors.find(m => m.name === Config.monitors.internal) ?? null
    }

    // First monitor that is not the internal one, same rule as qsbar/Bar.qml.
    function externalOf(monitors) {
        return monitors.find(m => m.name !== Config.monitors.internal) ?? null
    }

    // Refresh rates the monitor offers at its current resolution.
    function rates(monitor) {
        const prefix = monitor.width + "x" + monitor.height + "@"
        return monitor.availableModes
            .filter(mode => mode.startsWith(prefix))
            .map(mode => parseFloat(mode.slice(prefix.length)))
            .filter((rate, i, all) => all.indexOf(rate) === i)
    }

    // Logical size. Transforms 1, 3, 5 and 7 turn the monitor 90 or 270
    // degrees, so width and height swap.
    function sizeOf(monitor) {
        const turned = monitor.transform % 2 === 1
        return {
            w: (turned ? monitor.height : monitor.width) / monitor.scale,
            h: (turned ? monitor.width : monitor.height) / monitor.scale
        }
    }

    // Hyprland reports 60.003 for a "60.00Hz" mode.
    function sameRate(a, b) {
        return Math.abs(a - b) < 0.01
    }

    // Position of each monitor by name. With one internal and one external
    // monitor, the external goes to side ("left" or "right"): the left one
    // at x 0, the right one next to it. y stays. Else the live positions.
    function plan(monitors, side) {
        const positions = {}
        for (const m of monitors)
            positions[m.name] = { x: m.x, y: m.y }

        const internal = layout.internalOf(monitors)
        const external = layout.externalOf(monitors)

        if (monitors.length === 2 && internal && external) {
            const [left, right] = side === "right" ? [internal, external] : [external, internal]
            positions[left.name].x = 0
            positions[right.name].x = Math.round(layout.sizeOf(left).w)
        }

        return positions
    }

    // Lua for `hyprctl eval`: one hl.monitor call for each monitor that is
    // not as planned, or "" when all match. Mode size, scale and transform
    // stay live. A rate of 0, or one the monitor does not offer, keeps the
    // live rate: a wrong rate gives no signal. The rule lives until Hyprland
    // reloads, so an external monitor is matched by description, as in
    // monitors.lua; by port, the next monitor on it would get this mode.
    function luaFor(monitors, side, internalRate, externalRate) {
        const positions = layout.plan(monitors, side)
        const wanted = {}
        const internal = layout.internalOf(monitors)
        const external = layout.externalOf(monitors)

        if (internal)
            wanted[internal.name] = internalRate
        if (external)
            wanted[external.name] = externalRate

        return monitors.map(m => {
            const position = positions[m.name]
            let rate = wanted[m.name] ?? 0

            if (!layout.rates(m).some(r => layout.sameRate(r, rate)))
                rate = m.refreshRate

            if (position.x === m.x && position.y === m.y && layout.sameRate(rate, m.refreshRate))
                return ""

            // JSON escapes a control character as \u00XX, which Lua does not read.
            const output = m.name === Config.monitors.internal ? m.name
                : "desc:" + m.description.replace(/[\x00-\x1f\x7f]/g, "")

            return "hl.monitor({ output = " + JSON.stringify(output)
                + ", mode = \"" + m.width + "x" + m.height + "@" + rate.toFixed(2)
                + "\", position = \"" + position.x + "x" + position.y
                + "\", scale = " + m.scale + ", transform = " + m.transform + " })"
        }).filter(line => line !== "").join("\n")
    }

    // Reads the live state; with andApply, applies config.js after it.
    function refresh(andApply) {
        if (andApply)
            layout.applyAfterRead = true

        if (reader.running)
            layout.readAgain = true
        else
            reader.running = true
    }

    function apply() {
        const lua = layout.luaFor(layout.monitors, Config.monitors.externalSide,
            Config.monitors.internalRate, Config.monitors.externalRate)

        if (lua === "")
            return

        // The read after the running write applies again.
        if (writer.running) {
            layout.applyAfterRead = true
            return
        }

        writer.command = ["hyprctl", "eval", lua]
        writer.running = true
    }

    Component.onCompleted: layout.refresh(true)

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "monitoradded")
                layout.refresh(true)
            else if (event.name === "monitorremoved")
                layout.refresh(false)
        }
    }

    Process {
        id: reader

        command: ["hyprctl", "monitors", "-j"]

        onExited: {
            if (layout.readAgain) {
                layout.readAgain = false
                reader.running = true
            }
        }

        stdout: StdioCollector {
            onStreamFinished: {
                layout.monitors = JSON.parse(text)

                if (layout.applyAfterRead && !layout.readAgain) {
                    layout.applyAfterRead = false
                    layout.apply()
                }
            }
        }
    }

    Process {
        id: writer

        onExited: layout.refresh(false)

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() !== "ok")
                    console.warn("hyprctl eval:", text)
            }
        }
    }
}

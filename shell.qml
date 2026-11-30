import Quickshell
import Quickshell.Io
import QtQuick

import "notifications"
import "perun-launcher"
import "polkit"
import "qsbar"
import "recording"
import "screensaver"
import "settings"
import "theme"

import "config.js" as Config
import "config.default.js" as Default

ShellRoot {
    id: root

    readonly property string notifyIcon:
        Quickshell.env("HOME") + "/Pictures/Logos/quickshell.svg"

    Process {
        id: reloadNotify
    }

    // Key paths of defaults that local lacks. A missing block counts once.
    function missingKeys(defaults, local, prefix) {
        let missing = []
        for (const key of Object.keys(defaults)) {
            const value = defaults[key]
            if (local?.[key] === undefined)
                missing.push(prefix + key)
            else if (value !== null && typeof value === "object" && !Array.isArray(value))
                missing = missing.concat(root.missingKeys(value, local[key], prefix + key + "."))
        }
        return missing
    }

    // config.js is a local copy of config.default.js. Warn when a new key
    // in config.default.js is not in the copy yet. Nothing is rewritten.
    // A JS import lists no names, so the top-level names come from the text.
    FileView {
        id: defaultsFile
        path: Quickshell.shellDir + "/config.default.js"
        blockLoading: true
    }

    Process {
        readonly property var missing: {
            const text = defaultsFile.text()
            const pattern = /^const\s+([A-Za-z_$][\w$]*)/gm
            const defaults = {}
            for (let m = pattern.exec(text); m; m = pattern.exec(text))
                defaults[m[1]] = Default[m[1]]
            return root.missingKeys(defaults, Config, "")
        }

        running: missing.length > 0
        command: ["notify-send", "-a", "Quickshell", "-i", root.notifyIcon,
            "config.js lacks keys", "Copy them from config.default.js:\n" + missing.join("\n")]
    }

    // Manual reload, for when the file watcher misses a change:
    // qs ipc call shell reload
    IpcHandler {
        target: "shell"

        function reload(): void { Quickshell.reload(true) }
    }

    // Quickshell only watches .qml files, not JS imports, so saving
    // config.js would not reload without this.
    FileView {
        path: Quickshell.shellDir + "/config.js"
        watchChanges: true
        onFileChanged: Quickshell.reload(false)
    }

    // Replace the built in reload toast with notify-send, so reload messages
    // look like every other notification on the machine. The inhibit only
    // works from inside the reload handlers.
    Connections {
        target: Quickshell

        function onReloadCompleted() {
            Quickshell.inhibitReloadPopup()

            reloadNotify.command = [
                "notify-send",
                "-a", "Quickshell",
                "-i", root.notifyIcon,
                "-t", "3000",
                "Quickshell", "Config reloaded"
            ]

            reloadNotify.running = true
        }

        function onReloadFailed(errorString) {
            Quickshell.inhibitReloadPopup()

            reloadNotify.command = [
                "notify-send",
                "-u", "critical",
                "-a", "Quickshell",
                "-i", root.notifyIcon,
                "Quickshell reload failed", errorString
            ]

            reloadNotify.running = true
        }
    }

    Bar {}

    Notifications {}

    ThemeSwitcher {
        id: themeSwitcher
    }

    Launcher {}

    PolkitPrompt {}

    RecordingHud {}

    Screensaver {}

    Settings {
        onThemeRequested: name => themeSwitcher.apply(name)
    }
}

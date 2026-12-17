import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Mpris
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "../../config.js" as Config

Text {
    id: mediaRoot

    // Glyphs (Material Design set in Nerd Fonts).
    readonly property string iconPlay: "\u{F040A}"
    readonly property string iconPause: "\u{F03E4}"
    readonly property string iconPrev: "\u{F04AE}"
    readonly property string iconNext: "\u{F04AD}"
    readonly property string iconShuffle: "\u{F049D}"
    readonly property string iconLoop: "\u{F0456}"
    readonly property string iconLoopOne: "\u{F0458}"
    readonly property string iconNote: "\u{F0387}"

    readonly property var players: Mpris.players.values
    readonly property bool hasPlayers: players.length > 0

    // Set by the switcher row. Falls back when that player goes away.
    property var pickedPlayer: null

    // dbusName -> time it last started to play.
    property var lastPlayed: ({})

    // dbusName of the last player seen playing YouTube.
    property string youtubeName: ""

    // Picked, then YouTube, then the last one to play.
    readonly property var player: {
        if (pickedPlayer && players.indexOf(pickedPlayer) >= 0)
            return pickedPlayer

        const recent = players.slice().sort((a, b) =>
            (lastPlayed[b.dbusName] ?? 0) - (lastPlayed[a.dbusName] ?? 0))

        return players.find(p => p.dbusName === youtubeName)
            ?? recent.find(p => p.isPlaying)
            ?? recent[0]
            ?? null
    }

    readonly property bool hasLength:
        player !== null && player.lengthSupported && player.length > 0

    readonly property bool canSeek:
        hasLength && player.canSeek && player.positionSupported

    // "Helium · YouTube": app name, plus the site when the player gives a URL.
    readonly property string sourceLabel: {
        if (!player)
            return ""

        if (player.dbusName === youtubeName)
            return player.identity + " · YouTube"

        const url = String(player.metadata["xesam:url"] ?? "")
        const host = url.match(/^https?:\/\/(?:www\.|music\.|m\.)?([^\/.]+)\./)

        if (!host)
            return player.identity

        const site = host[1].charAt(0).toUpperCase() + host[1].slice(1)

        return player.identity + " · " + site
    }

    // Chromium does not give the page URL, so look for a window title
    // with the track title and "YouTube" in it.
    function isYoutube(p) {
        if (String(p.metadata["xesam:url"] ?? "").includes("youtube.com"))
            return true

        if (!p.trackTitle)
            return false

        return Hyprland.toplevels.values.some(window =>
            window.title.includes(p.trackTitle) && window.title.includes("YouTube"))
    }

    function touch(p) {
        const times = Object.assign({}, lastPlayed)
        times[p.dbusName] = Date.now()
        lastPlayed = times
    }

    function formatTime(seconds) {
        const total = Math.max(0, Math.floor(seconds))
        const h = Math.floor(total / 3600)
        const m = Math.floor((total % 3600) / 60)
        const s = total % 60
        const ss = s < 10 ? "0" + s : s

        if (h > 0)
            return h + ":" + (m < 10 ? "0" + m : m) + ":" + ss

        return m + ":" + ss
    }

    function cycleLoop() {
        if (!player || !player.loopSupported)
            return

        if (player.loopState === MprisLoopState.None)
            player.loopState = MprisLoopState.Playlist
        else if (player.loopState === MprisLoopState.Playlist)
            player.loopState = MprisLoopState.Track
        else
            player.loopState = MprisLoopState.None
    }

    textFormat: Text.PlainText

    text: player
        ? (player.isPlaying ? iconPause : iconPlay) + " "
            + (player.trackTitle || player.identity)
        : ""

    elide: Text.ElideRight
    Layout.maximumWidth: 240

    color: mediaPopup.visible ? Config.text.active : Config.text.normal

    leftPadding: Config.bar.padding
    rightPadding: Config.bar.padding

    font {
        family: Config.bar.fontFamily
        pixelSize: Config.bar.fontSize
        bold: true
    }

    Instantiator {
        model: Mpris.players

        delegate: Connections {
            required property MprisPlayer modelData

            target: modelData

            function onIsPlayingChanged() {
                if (modelData.isPlaying)
                    mediaRoot.touch(modelData)
            }

            Component.onCompleted: {
                if (modelData.isPlaying)
                    mediaRoot.touch(modelData)
            }
        }
    }

    // The window title changes a moment after the track, so check
    // the playing players on a timer.
    Timer {
        interval: 2000
        running: mediaRoot.hasPlayers
        repeat: true
        triggeredOnStart: true

        onTriggered: {
            const youtube = mediaRoot.players.find(p =>
                p.isPlaying && mediaRoot.isYoutube(p))

            if (youtube)
                mediaRoot.youtubeName = youtube.dbusName
        }
    }

    // MPRIS does not push position. Poll it while the popover is open.
    Timer {
        interval: 500
        repeat: true

        running: mediaPopup.visible
            && mediaRoot.player !== null
            && mediaRoot.player.isPlaying

        onTriggered: mediaRoot.player.positionChanged()
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        acceptedButtons: Qt.LeftButton | Qt.MiddleButton

        onEntered: {
            popupCloseTimer.stop()
            mediaPopup.visible = true
        }

        onExited: popupCloseTimer.restart()

        onClicked: mouse => {
            if (!mediaRoot.player)
                return

            if (mouse.button === Qt.MiddleButton
                    || mouse.button === Qt.LeftButton) {
                if (mediaRoot.player.canTogglePlaying)
                    mediaRoot.player.togglePlaying()
            }
        }

        onWheel: wheel => {
            if (!mediaRoot.player)
                return

            if (wheel.angleDelta.y < 0 && mediaRoot.player.canGoNext)
                mediaRoot.player.next()
            else if (wheel.angleDelta.y > 0 && mediaRoot.player.canGoPrevious)
                mediaRoot.player.previous()
        }
    }

    // Close shortly after the pointer leaves both the bar item and the popover.
    Timer {
        id: popupCloseTimer

        interval: 400
        repeat: false

        onTriggered: mediaPopup.visible = false
    }

    PopupWindow {
        id: mediaPopup

        anchor {
            item: mediaRoot

            edges: Edges.Bottom | Edges.Right
            gravity: Edges.Bottom | Edges.Left

            margins.top: 32
            margins.right: 16
        }

        implicitWidth: 420
        implicitHeight: content.implicitHeight + 28

        visible: false
        color: "transparent"

        Rectangle {
            anchors.fill: parent

            radius: 8
            color: Config.colors.background

            border {
                width: 1
                color: Config.colors.muted
            }

            HoverHandler {
                onHoveredChanged: {
                    if (hovered)
                        popupCloseTimer.stop()
                    else
                        popupCloseTimer.restart()
                }
            }

            ColumnLayout {
                id: content

                anchors.fill: parent
                anchors.margins: 14
                spacing: 12

                // Art + track
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    ClippingRectangle {
                        implicitWidth: 84
                        implicitHeight: 84

                        radius: 6
                        color: Config.colors.backgroundAlt

                        Text {
                            anchors.centerIn: parent
                            visible: art.status !== Image.Ready

                            text: mediaRoot.iconNote
                            color: Config.text.dim

                            font {
                                family: Config.bar.fontFamily
                                pixelSize: 32
                            }
                        }

                        Image {
                            id: art

                            anchors.fill: parent

                            source: mediaRoot.player?.trackArtUrl ?? ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true

                            sourceSize.width: 168
                            sourceSize.height: 168
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 4

                        // Two lines, so long set names are readable.
                        Text {
                            Layout.fillWidth: true

                            textFormat: Text.PlainText
                            text: mediaRoot.player?.trackTitle || "Nothing playing"

                            wrapMode: Text.WordWrap
                            maximumLineCount: 2
                            elide: Text.ElideRight

                            color: Config.text.active

                            font {
                                family: Config.bar.fontFamily
                                pixelSize: Config.bar.fontSize
                                bold: true
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0

                            textFormat: Text.PlainText
                            text: mediaRoot.player?.trackArtist ?? ""
                            elide: Text.ElideRight

                            color: Config.text.normal

                            font {
                                family: Config.bar.fontFamily
                                pixelSize: Config.bar.fontSize - 2
                            }
                        }

                        Text {
                            Layout.fillWidth: true

                            textFormat: Text.PlainText
                            text: mediaRoot.sourceLabel
                            elide: Text.ElideRight

                            color: Config.colors.foregroundAlt

                            font {
                                family: Config.bar.fontFamily
                                pixelSize: Config.bar.fontSize - 3
                            }
                        }
                    }
                }

                // Seek
                RowLayout {
                    Layout.fillWidth: true
                    visible: mediaRoot.hasLength
                    spacing: 10

                    Text {
                        text: mediaRoot.formatTime(
                            seekSlider.pressed
                                ? seekSlider.value
                                : (mediaRoot.player?.position ?? 0)
                        )

                        color: Config.colors.foregroundAlt

                        font {
                            family: Config.bar.fontFamily
                            pixelSize: Config.bar.fontSize - 3
                        }
                    }

                    Slider {
                        id: seekSlider

                        Layout.fillWidth: true

                        enabled: mediaRoot.canSeek

                        from: 0
                        to: mediaRoot.hasLength ? mediaRoot.player.length : 1

                        Binding {
                            target: seekSlider
                            property: "value"
                            value: mediaRoot.player?.position ?? 0
                            when: !seekSlider.pressed
                        }

                        // Seek once, on release.
                        onPressedChanged: {
                            if (!pressed && mediaRoot.canSeek)
                                mediaRoot.player.position = value
                        }

                        background: Rectangle {
                            x: seekSlider.leftPadding
                            y: seekSlider.topPadding
                                + seekSlider.availableHeight / 2 - height / 2

                            implicitWidth: 120
                            implicitHeight: 4

                            width: seekSlider.availableWidth
                            height: implicitHeight

                            radius: 2
                            color: Config.colors.border

                            Rectangle {
                                width: seekSlider.visualPosition * parent.width
                                height: parent.height

                                radius: 2
                                color: Config.colors.accent
                            }
                        }

                        // Handle shows only on hover, keeps the bar quiet.
                        handle: Rectangle {
                            x: seekSlider.leftPadding
                                + seekSlider.visualPosition
                                    * (seekSlider.availableWidth - width)

                            y: seekSlider.topPadding
                                + seekSlider.availableHeight / 2 - height / 2

                            implicitWidth: 12
                            implicitHeight: 12

                            radius: 6

                            visible: seekSlider.enabled
                                && (seekSlider.hovered || seekSlider.pressed)

                            color: Config.colors.background

                            border {
                                width: 2
                                color: Config.colors.accent
                            }
                        }
                    }

                    Text {
                        text: mediaRoot.formatTime(mediaRoot.player?.length ?? 0)
                        color: Config.colors.foregroundAlt

                        font {
                            family: Config.bar.fontFamily
                            pixelSize: Config.bar.fontSize - 3
                        }
                    }
                }

                // Transport
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    MediaButton {
                        icon: mediaRoot.iconShuffle
                        available: mediaRoot.player?.shuffleSupported ?? false
                        highlighted: mediaRoot.player?.shuffle ?? false

                        onClicked:
                            mediaRoot.player.shuffle = !mediaRoot.player.shuffle
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MediaButton {
                        icon: mediaRoot.iconPrev
                        available: mediaRoot.player?.canGoPrevious ?? false

                        onClicked: mediaRoot.player.previous()
                    }

                    MediaButton {
                        primary: true

                        icon: mediaRoot.player?.isPlaying
                            ? mediaRoot.iconPause
                            : mediaRoot.iconPlay

                        available: mediaRoot.player?.canTogglePlaying ?? false

                        onClicked: mediaRoot.player.togglePlaying()
                    }

                    MediaButton {
                        icon: mediaRoot.iconNext
                        available: mediaRoot.player?.canGoNext ?? false

                        onClicked: mediaRoot.player.next()
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MediaButton {
                        icon: mediaRoot.player?.loopState === MprisLoopState.Track
                            ? mediaRoot.iconLoopOne
                            : mediaRoot.iconLoop

                        available: mediaRoot.player?.loopSupported ?? false

                        highlighted: (mediaRoot.player?.loopState
                            ?? MprisLoopState.None) !== MprisLoopState.None

                        onClicked: mediaRoot.cycleLoop()
                    }
                }

                // Player switcher, only with more than one player.
                Rectangle {
                    Layout.fillWidth: true
                    visible: mediaRoot.players.length > 1

                    implicitHeight: 1
                    color: Config.colors.border
                }

                Flow {
                    Layout.fillWidth: true
                    visible: mediaRoot.players.length > 1
                    spacing: 6

                    Repeater {
                        model: mediaRoot.players

                        Rectangle {
                            id: chip

                            required property var modelData

                            readonly property bool current:
                                modelData === mediaRoot.player

                            implicitWidth: chipLabel.implicitWidth + 16
                            implicitHeight: 24

                            radius: 5

                            color: current
                                ? Qt.alpha(Config.colors.accent, 0.18)
                                : (chipMouse.containsMouse
                                    ? Config.colors.border
                                    : "transparent")

                            border {
                                width: 1

                                color: current
                                    ? Config.colors.accent
                                    : Config.colors.border
                            }

                            Text {
                                id: chipLabel

                                anchors.centerIn: parent

                                textFormat: Text.PlainText

                                text: (chip.modelData.isPlaying
                                        ? mediaRoot.iconPlay + " "
                                        : "")
                                    + chip.modelData.identity

                                color: chip.current
                                    ? Config.text.active
                                    : Config.text.normal

                                font {
                                    family: Config.bar.fontFamily
                                    pixelSize: Config.bar.fontSize - 3
                                    bold: chip.current
                                }
                            }

                            MouseArea {
                                id: chipMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor

                                onClicked:
                                    mediaRoot.pickedPlayer = chip.modelData
                            }
                        }
                    }
                }
            }
        }
    }
}

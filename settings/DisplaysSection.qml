pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import "../config.js" as Config

ColumnLayout {
    id: section

    required property var form

    readonly property var layout: form.monitorLayout
    readonly property var monitors: layout.monitors

    // Swap only with one internal and one external monitor.
    readonly property bool canSwap: monitors.length === 2 && !!layout.internal && !!layout.external

    // The canvas shows the pending side, else the saved one. Opening the
    // section applies the saved side again, so live follows it.
    readonly property string side: form.valueOf("monitors.externalSide")

    // One box per monitor in canvas pixels, at side. The layout is scaled to
    // fit the canvas and centered.
    readonly property var boxes: {
        const positions = layout.plan(monitors, side)
        const all = monitors.map(m => Object.assign(layout.sizeOf(m), {
            name: m.name,
            size: m.width + "×" + m.height,
            internal: m.name === Config.monitors.internal,
            x: positions[m.name].x,
            y: positions[m.name].y
        }))
        const left = Math.min(...all.map(b => b.x))
        const top = Math.min(...all.map(b => b.y))
        const width = Math.max(...all.map(b => b.x + b.w)) - left
        const height = Math.max(...all.map(b => b.y + b.h)) - top
        const k = Math.min((canvas.width - 40) / width, (canvas.height - 40) / height)
        const x0 = (canvas.width - width * k) / 2
        const y0 = (canvas.height - height * k) / 2

        return all.map(b => Object.assign(b, {
            x: x0 + (b.x - left) * k,
            y: y0 + (b.y - top) * k,
            w: b.w * k,
            h: b.h * k
        }))
    }

    spacing: 0

    Component.onCompleted: section.layout.refresh(true)

    // The page stays loaded while the modal is closed.
    Connections {
        target: section.form

        function onVisibleChanged() {
            if (section.form.visible)
                section.layout.refresh(true)
        }
    }

    function swap() {
        section.form.change("monitors.externalSide", section.side === "left" ? "right" : "left")
    }

    Rectangle {
        id: canvas

        Layout.fillWidth: true
        Layout.topMargin: section.form.rowPadding
        implicitHeight: 200

        radius: 8
        color: "transparent"
        border.width: 1
        border.color: section.form.colors.border

        activeFocusOnTab: true
        Keys.onPressed: event => {
            // Plain S only; Ctrl+S is Apply.
            if (event.key === Qt.Key_S && event.modifiers === Qt.NoModifier && section.canSwap) {
                section.swap()
                event.accepted = true
            }
        }

        FocusRing {
            form: section.form
            visible: canvas.activeFocus
        }

        Repeater {
            model: section.boxes

            Rectangle {
                id: screen

                required property var modelData

                property real dragOffset: 0

                x: screen.modelData.x + 2 + screen.dragOffset
                y: screen.modelData.y + 2
                z: mover.pressed ? 1 : 0
                width: screen.modelData.w - 4
                height: screen.modelData.h - 4

                radius: 6
                color: section.form.colors.backgroundAlt
                border.width: 1
                border.color: mover.pressed ? section.form.colors.accent : section.form.colors.border

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter

                        textFormat: Text.PlainText
                        text: screen.modelData.name
                        color: section.form.text.normal

                        font {
                            family: Config.bar.fontFamily
                            pixelSize: Config.bar.fontSize - 2
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter

                        text: screen.modelData.size
                        color: section.form.text.dim

                        font {
                            family: Config.bar.fontFamily
                            pixelSize: Config.bar.fontSize - 2
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: screen.modelData.internal

                        text: "Internal"
                        color: section.form.colors.accent

                        font {
                            family: Config.bar.fontFamily
                            pixelSize: Config.bar.fontSize - 2
                        }
                    }
                }

                // Drag left or right past the other monitor to swap sides.
                MouseArea {
                    id: mover

                    property real pressX: 0

                    anchors.fill: parent
                    enabled: section.canSwap
                    cursorShape: section.canSwap ? Qt.SizeHorCursor : Qt.ArrowCursor

                    onPressed: mouse => {
                        canvas.forceActiveFocus()
                        mover.pressX = mover.mapToItem(canvas, mouse.x, 0).x
                    }

                    onPositionChanged: mouse => {
                        screen.dragOffset = mover.mapToItem(canvas, mouse.x, 0).x - mover.pressX
                    }

                    onReleased: {
                        const other = section.boxes.find(b => b.name !== screen.modelData.name)
                        const center = screen.modelData.x + screen.modelData.w / 2
                        const otherCenter = other.x + other.w / 2

                        if ((center + screen.dragOffset > otherCenter) !== (center > otherCenter))
                            section.swap()

                        screen.dragOffset = 0
                    }

                    onCanceled: screen.dragOffset = 0
                }
            }
        }
    }

    Text {
        Layout.topMargin: 8
        visible: section.canSwap

        text: "Drag a display or press S to swap sides"
        color: section.form.text.dim

        font {
            family: Config.bar.fontFamily
            pixelSize: Config.bar.fontSize - 2
        }
    }

    // One rate choice for the internal and one for the first external
    // monitor: Auto (0) plus the rates of its current resolution.
    Repeater {
        model: [
            { key: "monitors.internalRate", monitor: section.layout.internal },
            { key: "monitors.externalRate", monitor: section.layout.external }
        ].filter(row => row.monitor)

        ColumnLayout {
            id: rate

            required property var modelData

            readonly property var options: [0].concat(section.layout.rates(rate.modelData.monitor))
            readonly property var value: section.form.valueOf(rate.modelData.key)

            Layout.fillWidth: true
            spacing: 0

            SegmentedChoice {
                form: section.form
                key: rate.modelData.key
                label: "Refresh rate (Hz) · " + rate.modelData.monitor.name
                options: rate.options
                labels: ({ 0: "Auto" })
            }

            // A rate saved for another monitor, for example the other Samsung.
            Text {
                Layout.topMargin: 8
                visible: !rate.options.includes(rate.value)

                text: rate.value + " Hz is not offered here, so it is skipped"
                color: section.form.text.dim

                font {
                    family: Config.bar.fontFamily
                    pixelSize: Config.bar.fontSize - 2
                }
            }
        }
    }

    TextField {
        form: section.form
        key: "monitors.internal"
        label: "Internal monitor"
        isRequired: true
        hint: "Monitor name cannot be empty"
    }

    Text {
        Layout.topMargin: section.form.rowPadding

        text: "Must match your Hyprland config"
        color: section.form.text.dim

        font {
            family: Config.bar.fontFamily
            pixelSize: Config.bar.fontSize - 2
        }
    }
}

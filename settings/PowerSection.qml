import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts

import "../config.js" as Config

// Live section: the pick goes to power-profiles-daemon at once. Left / Right
// change the profile.
ColumnLayout {
    id: section

    required property var form

    readonly property string hint: "←/→ profile"

    // Some machines have no performance profile.
    readonly property var profiles: PowerProfiles.hasPerformanceProfile
        ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
        : [PowerProfile.PowerSaver, PowerProfile.Balanced]

    readonly property var battery: UPower.displayDevice

    spacing: 0

    function label(profile) {
        if (profile === PowerProfile.PowerSaver) return "Power saver"
        if (profile === PowerProfile.Performance) return "Performance"
        return "Balanced"
    }

    function step(delta) {
        const index = section.profiles.indexOf(PowerProfiles.profile) + delta
        if (index >= 0 && index < section.profiles.length)
            PowerProfiles.profile = section.profiles[index]
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: column.implicitHeight + 2 * section.form.rowPadding

        Column {
            id: column

            y: section.form.rowPadding
            spacing: 8

            Text {
                text: "Profile"
                color: section.form.text.normal

                font {
                    family: Config.bar.fontFamily
                    pixelSize: Config.bar.fontSize - 2
                }
            }

            Row {
                id: pills

                spacing: 4
                activeFocusOnTab: true

                Keys.onLeftPressed: section.step(-1)
                Keys.onRightPressed: section.step(1)

                Repeater {
                    model: section.profiles

                    Rectangle {
                        id: pill

                        required property var modelData

                        readonly property bool selected: pill.modelData === PowerProfiles.profile

                        width: name.implicitWidth + 20
                        height: 28

                        radius: 6
                        color: pill.selected ? section.form.colors.accent : "transparent"
                        border.width: 1
                        border.color: pill.selected ? section.form.colors.accent : section.form.colors.border

                        Text {
                            id: name

                            anchors.centerIn: parent

                            text: section.label(pill.modelData)
                            color: pill.selected ? section.form.colors.background : section.form.colors.foregroundAlt

                            font {
                                family: Config.bar.fontFamily
                                pixelSize: Config.bar.fontSize - 2
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                pills.forceActiveFocus()
                                PowerProfiles.profile = pill.modelData
                            }
                        }

                        FocusRing {
                            form: section.form
                            visible: pills.activeFocus && pill.selected
                        }
                    }
                }
            }

            Text {
                visible: section.battery.isLaptopBattery

                text: "Battery " + Math.round(section.battery.percentage * 100) + " %, "
                    + (UPower.onBattery ? "on battery" : "on charger")
                color: section.form.text.dim

                font {
                    family: Config.bar.fontFamily
                    pixelSize: Config.bar.fontSize - 2
                }
            }
        }

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: section.form.colors.border
        }
    }
}

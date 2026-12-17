import QtQuick

import "../../config.js" as Config

// Round icon button for the Media popover. Primary is the filled play button.
Rectangle {
    id: button

    property string icon: ""
    property bool available: true
    property bool highlighted: false
    property bool primary: false

    signal clicked()

    implicitWidth: primary ? 38 : 32
    implicitHeight: primary ? 38 : 32

    radius: width / 2

    color: primary
        ? (buttonMouse.containsMouse
            ? Qt.lighter(Config.colors.accent, 1.1)
            : Config.colors.accent)
        : (buttonMouse.containsMouse && available
            ? Config.colors.border
            : "transparent")

    opacity: available ? 1 : 0.35

    Text {
        anchors.centerIn: parent

        text: button.icon

        color: button.primary
            ? Config.colors.background
            : (button.highlighted
                ? Config.text.active
                : Config.text.normal)

        font {
            family: Config.bar.fontFamily
            pixelSize: button.primary ? 20 : 18
        }
    }

    MouseArea {
        id: buttonMouse

        anchors.fill: parent
        hoverEnabled: true
        enabled: button.available

        cursorShape: Qt.PointingHandCursor

        onClicked: button.clicked()
    }
}

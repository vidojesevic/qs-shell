pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import "../config.js" as Config

// Label with one pill per option under it. Left/Right change the choice.
// Options are strings or numbers; labels can name them ({ 0: "Auto" }).
Item {
    id: choice

    required property var form
    required property string key
    required property string label
    required property var options
    property var labels: ({})

    readonly property var value: form.valueOf(key)
    readonly property bool dirty: key in form.pending

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 2 * form.rowPadding

    function step(delta) {
        const index = choice.options.indexOf(choice.value) + delta
        if (index >= 0 && index < choice.options.length)
            choice.form.change(choice.key, choice.options[index])
    }

    Column {
        id: column

        y: choice.form.rowPadding
        spacing: 8

        Text {
            textFormat: Text.PlainText
            text: choice.label
            color: choice.form.text.normal

            font {
                family: Config.bar.fontFamily
                pixelSize: Config.bar.fontSize - 2
            }

            Text {
                anchors.left: parent.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                visible: choice.dirty
                text: "●"
                color: choice.form.colors.accent
                font: parent.font
            }
        }

        Row {
            id: pills

            spacing: 4
            activeFocusOnTab: true

            Keys.onLeftPressed: choice.step(-1)
            Keys.onRightPressed: choice.step(1)

            Repeater {
                model: choice.options

                Rectangle {
                    id: pill

                    required property var modelData

                    readonly property bool selected: pill.modelData === choice.value

                    width: name.implicitWidth + 20
                    height: 28

                    radius: 6
                    color: pill.selected ? choice.form.colors.accent : "transparent"
                    border.width: 1
                    border.color: pill.selected ? choice.form.colors.accent : choice.form.colors.border

                    Text {
                        id: name

                        anchors.centerIn: parent

                        text: choice.labels[pill.modelData] ?? pill.modelData
                        color: pill.selected ? choice.form.colors.background : choice.form.colors.foregroundAlt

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
                            choice.form.change(choice.key, pill.modelData)
                        }
                    }

                    FocusRing {
                        form: choice.form
                        visible: pills.activeFocus && pill.selected
                    }
                }
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: choice.form.colors.border
    }
}

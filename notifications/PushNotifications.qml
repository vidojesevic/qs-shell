import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
import Quickshell.Io
import QtQuick.Layouts
import Quickshell.Hyprland

import "../config.js" as Config

Scope {
    property var notificationServer
    property var focusApp
    PanelWindow {
	anchors {
	    bottom: true
	    right: true
	}

	margins {
	    bottom: 16
	    right: 16
	}

	// Pop up wherever the user is looking, not on a fixed monitor.
	screen: {
	    const focused = Hyprland.focusedMonitor
	    return Quickshell.screens.find(
		s => focused && s.name === focused.name)
		?? Quickshell.screens[0]
	}

	// An empty window has zero height and can go stale. Map it only
	// while there is a toast, so each burst gets a fresh surface.
	visible: server.trackedNotifications.values.length > 0

	color: "transparent"
	implicitWidth: 380
	implicitHeight: pushColumn.implicitHeight

	exclusionMode: ExclusionMode.Ignore

	ColumnLayout {
	    id: pushColumn
	    width: parent.width
	    spacing: 10

	    Repeater {
		model: server.trackedNotifications

		delegate: Rectangle {
		    id: card

		    required property var modelData

		    // Notification has no time field, so stamp it on arrival.
		    readonly property string time:
		    Qt.formatDateTime(new Date(), "HH:mm:ss")

		    Layout.fillWidth: true
		    implicitHeight: cardRow.implicitHeight + 20

		    color: Config.colors.background
		    border.width: 2
		    border.color:
		    modelData.urgency === NotificationUrgency.Critical
		    ? Config.colors.red
		    : Config.colors.purple

		    Timer {
			running:
			card.modelData.urgency !== NotificationUrgency.Critical

			interval: Config.notifications.timeout

			onTriggered: {
			    card.modelData.expire()
			}
		    }

		    MouseArea {
			anchors.fill: parent
			onClicked: {
			    focusApp(card.modelData.appName,
				     card.modelData.desktopEntry)
			    card.modelData.dismiss()
			}
		    }

		    RowLayout {
			id: cardRow

			anchors.fill: parent
			anchors.margins: 10
			spacing: 10

			Image {
			    Layout.preferredWidth: 36
			    Layout.preferredHeight: 36
			    Layout.alignment: Qt.AlignTop

			    fillMode: Image.PreserveAspectFit

			    source:
			    card.modelData.image
			    || card.modelData.appIcon
			    || ""

			    visible: source.toString() !== ""
			}

			ColumnLayout {
			    Layout.fillWidth: true
			    spacing: 2

			    RowLayout {
				Layout.fillWidth: true
				spacing: 6
				Text {
				    Layout.fillWidth: true
				    text: card.modelData.summary
				    color: Config.text.normal
				    font.family: Config.bar.fontFamily
				    font.pixelSize: Config.bar.fontSize
				    font.bold: true
				    elide: Text.ElideRight
				}
				Text {
				    text: card.time
				    color: Config.text.dim
				    font.pixelSize: Config.bar.fontSize - 3
				    font.family: Config.bar.fontFamily
				}
				Text {
				    text: "x"
				    color: Config.text.critical
				    font.pixelSize: Config.bar.fontSize
				    font.family: Config.bar.fontFamily
				    MouseArea {
					anchors.fill: parent
					onClicked: {
					    card.modelData.dismiss()
					}
				    }
				}
			    }

			    Text {
				Layout.fillWidth: true
				Layout.preferredHeight: contentHeight

				text: card.modelData.body
				visible: text !== ""

				color: Config.text.normal
				font.family: Config.bar.fontFamily
				font.pixelSize: Config.bar.fontSize - 2

				wrapMode: Text.WordWrap
			    }
			}
		    }

		}
	    }
	}
    }
}

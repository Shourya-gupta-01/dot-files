import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Dynamic Island Timer Pill: shows pause/resume and stop controls on the left
 * and the formatted active timer value (Pomodoro / Countdown / Stopwatch) on the right.
 */
RowLayout {
    id: diTimersRoot

    required property Item di

    anchors {
        fill: parent
        leftMargin: diTimersRoot.di.isMaterial ? 4 : 8
        rightMargin: 10
    }
    spacing: 6

    // Play / pause toggle
    Item {
        id: timerPauseButton
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 16
        implicitHeight: 16

        MaterialSymbol {
            anchors.fill: parent
            text: diTimersRoot.di.timerRunning() ? "pause" : "play_arrow"
            fill: 1
            iconSize: diTimersRoot.di.isMaterial ? 24 : 16
            color: Appearance.colors.colOnLayer0
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: diTimersRoot.di.toggleActiveTimer()
        }
    }

    // Stop / reset button
    Item {
        id: timerStopButton
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: 16
        implicitHeight: 16

        MaterialSymbol {
            anchors.fill: parent
            text: "stop_circle"
            fill: 1
            iconSize: diTimersRoot.di.isMaterial ? 24 : 16
            color: Appearance.colors.colOnLayer0
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: diTimersRoot.di.resetActiveTimer()
        }
    }

    Item { Layout.fillWidth: true }

    // Formatted remaining/elapsed time
    StyledText {
        Layout.alignment: Qt.AlignVCenter
        text: diTimersRoot.di.timerValueText()
        font.pixelSize: Appearance.font.pixelSize.small
        font.features: { "tnum": 1 }
        color: Appearance.colors.colOnLayer0
    }
}

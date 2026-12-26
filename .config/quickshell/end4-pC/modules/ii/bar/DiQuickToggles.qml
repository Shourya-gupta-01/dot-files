import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Dynamic Island Quick Toggles strip: Wi-Fi, Bluetooth, Mic Mute, and Idle Inhibit.
 * Left-clicking (or pressing Enter) opens subpanels for Wi-Fi/Bluetooth or toggles
 * Mic/Idle; right-clicking (or pressing Space) toggles power directly.
 */
FocusScope {
    id: diQuickTogglesRoot

    // =========================================================================
    // Properties & Live Toggle State
    // =========================================================================
    required property Item di

    anchors.fill: parent
    focus: true

    property int focusedIndex: 0

    readonly property bool wifiToggled: Network.wifiStatus !== "disabled" && Network.wifiEnabled
    readonly property string wifiIcon: (!Network.wifiEnabled || Network.wifiStatus === "disabled")
        ? "wifi_off"
        : (Network.materialSymbol || "wifi")

    readonly property bool btToggled: BluetoothStatus.enabled
    readonly property string btIcon: BluetoothStatus.connected
        ? "bluetooth_connected"
        : (BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled")

    readonly property bool micToggled: !Audio.source?.audio?.muted
    readonly property string micIcon: Audio.source?.audio?.muted ? "mic_off" : "mic"

    readonly property bool idleToggled: Idle.inhibit
    readonly property string idleIcon: Idle.inhibit ? "coffee" : "bedtime"

    readonly property var actions: [
        { name: "wifi" },
        { name: "bluetooth" },
        { name: "mic" },
        { name: "idle" }
    ]

    // =========================================================================
    // Action Helpers
    // =========================================================================
    function getIcon(idx) {
        switch (idx) {
            case 0: return diQuickTogglesRoot.wifiIcon;
            case 1: return diQuickTogglesRoot.btIcon;
            case 2: return diQuickTogglesRoot.micIcon;
            case 3: return diQuickTogglesRoot.idleIcon;
            default: return "";
        }
    }

    function getToggled(idx) {
        switch (idx) {
            case 0: return diQuickTogglesRoot.wifiToggled;
            case 1: return diQuickTogglesRoot.btToggled;
            case 2: return diQuickTogglesRoot.micToggled;
            case 3: return diQuickTogglesRoot.idleToggled;
            default: return false;
        }
    }

    function executeAction(idx) {
        switch (idx) {
            case 0: GlobalStates.diSubpanel = "wifi"; break;
            case 1: GlobalStates.diSubpanel = "bluetooth"; break;
            case 2: Audio.toggleMicMute(); break;
            case 3: Idle.toggleInhibit(); break;
        }
    }

    function togglePowerAction(idx) {
        switch (idx) {
            case 0: Network.toggleWifi(); break;
            case 1: BluetoothStatus.togglePower(); break;
            default: diQuickTogglesRoot.executeAction(idx); break;
        }
    }

    function confirmCurrent() {
        diQuickTogglesRoot.executeAction(diQuickTogglesRoot.focusedIndex);
    }

    function spaceCurrent() {
        if (diQuickTogglesRoot.focusedIndex === 0 || diQuickTogglesRoot.focusedIndex === 1) {
            diQuickTogglesRoot.togglePowerAction(diQuickTogglesRoot.focusedIndex);
        } else {
            diQuickTogglesRoot.confirmCurrent();
        }
    }

    function close() {
        GlobalStates.diQuickTogglesOpen = false;
    }

    // =========================================================================
    // Focus & Lifecycle Management
    // =========================================================================
    onVisibleChanged: {
        if (visible) diQuickTogglesRoot.forceActiveFocus();
    }

    Component.onCompleted: {
        diQuickTogglesRoot.forceActiveFocus();
    }

    Connections {
        target: diQuickTogglesRoot.Window.window
        function onActiveChanged() {
            if (diQuickTogglesRoot.Window.active && GlobalStates.diQuickTogglesOpen && GlobalStates.diSubpanel === "") {
                diQuickTogglesRoot.forceActiveFocus();
            }
        }
    }

    Connections {
        target: GlobalStates
        function onDiQuickTogglesOpenChanged() {
            if (GlobalStates.diQuickTogglesOpen) {
                diQuickTogglesRoot.focusedIndex = 0;
                Qt.callLater(() => diQuickTogglesRoot.forceActiveFocus());
            }
        }
        function onDiSubpanelChanged() {
            if (GlobalStates.diSubpanel === "" && GlobalStates.diQuickTogglesOpen) {
                Qt.callLater(() => diQuickTogglesRoot.forceActiveFocus());
            }
        }
    }

    // =========================================================================
    // Keyboard Navigation & Notification Shortcuts
    // =========================================================================
    Keys.onPressed: (event) => {
        // Yield keyboard events while a subpanel (Wi-Fi / Bluetooth) is open
        if (GlobalStates.diSubpanel !== "") return;

        switch (event.key) {
            case Qt.Key_Left:
            case Qt.Key_Up:
            case Qt.Key_Backtab:
            case Qt.Key_H:
                event.accepted = true;
                diQuickTogglesRoot.focusedIndex = (diQuickTogglesRoot.focusedIndex - 1 + diQuickTogglesRoot.actions.length) % diQuickTogglesRoot.actions.length;
                break;
            case Qt.Key_Right:
            case Qt.Key_Down:
            case Qt.Key_Tab:
            case Qt.Key_L:
                event.accepted = true;
                diQuickTogglesRoot.focusedIndex = (diQuickTogglesRoot.focusedIndex + 1) % diQuickTogglesRoot.actions.length;
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
                event.accepted = true;
                diQuickTogglesRoot.confirmCurrent();
                break;
            case Qt.Key_Space:
                event.accepted = true;
                diQuickTogglesRoot.spaceCurrent();
                break;
            case Qt.Key_C:
            case Qt.Key_Delete:
                event.accepted = true;
                Notifications.discardAllNotifications();
                break;
            case Qt.Key_D:
                event.accepted = true;
                Notifications.silent = !Notifications.silent;
                break;
            case Qt.Key_R:
                if (Notifications.list.length > 0) {
                    event.accepted = true;
                    GlobalStates.diQuickTogglesOpen = false;
                    GlobalStates.diReplying = true;
                }
                break;
            case Qt.Key_Escape:
                event.accepted = true;
                diQuickTogglesRoot.close();
                break;
        }
    }

    // =========================================================================
    // UI Layout
    // =========================================================================
    RowLayout {
        anchors.centerIn: parent
        spacing: 8

        Repeater {
            model: diQuickTogglesRoot.actions
            delegate: Item {
                id: actionDelegate
                required property var modelData
                required property int index

                readonly property bool isFocused: diQuickTogglesRoot.focusedIndex === actionDelegate.index
                readonly property bool isToggled: diQuickTogglesRoot.getToggled(actionDelegate.index)
                readonly property string iconText: diQuickTogglesRoot.getIcon(actionDelegate.index)

                implicitWidth: 28
                implicitHeight: 28
                scale: actionDelegate.isFocused ? 1.15 : 1.0

                Behavior on scale {
                    NumberAnimation { duration: 150; easing.type: Easing.OutBack }
                }

                Rectangle {
                    id: iconBg
                    anchors.fill: parent
                    radius: width / 2
                    color: actionDelegate.isFocused
                        ? Appearance.colors.colPrimary
                        : (actionDelegate.isToggled ? Appearance.colors.colSecondaryContainer : "transparent")
                    border.width: actionDelegate.isFocused ? 0 : 1
                    border.color: actionDelegate.isFocused
                        ? "transparent"
                        : (actionDelegate.isToggled
                            ? Appearance.colors.colSecondaryContainer
                            : ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.7))

                    Behavior on color { ColorAnimation { duration: 150 } }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: actionDelegate.iconText
                        iconSize: 18
                        fill: (actionDelegate.isFocused || actionDelegate.isToggled) ? 1 : 0
                        color: actionDelegate.isFocused
                            ? Appearance.colors.colOnPrimary
                            : (actionDelegate.isToggled ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer0)

                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onEntered: diQuickTogglesRoot.focusedIndex = actionDelegate.index
                    onClicked: (mouse) => {
                        diQuickTogglesRoot.focusedIndex = actionDelegate.index;
                        if (mouse.button === Qt.RightButton) {
                            diQuickTogglesRoot.togglePowerAction(actionDelegate.index);
                        } else {
                            diQuickTogglesRoot.executeAction(actionDelegate.index);
                        }
                    }
                }
            }
        }
    }
}

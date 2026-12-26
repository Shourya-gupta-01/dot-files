import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.sidebarRight.notifications

/**
 * Floating dropdown hosted beneath the Dynamic Island when Quick Toggles are open.
 * Shows the Notification Center by default, or switches to the inline Wi-Fi / Bluetooth
 * subpanel when `GlobalStates.diSubpanel` is set. Also exposes IPC & shortcut hooks.
 */
Scope {
    id: root

    PanelWindow {
        id: panelWindow

        // =====================================================================
        // Window Geometry, Layer & Visibility
        // =====================================================================
        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]

        property bool reallyVisible: false
        visible: reallyVisible && !GlobalStates.screenLocked

        readonly property real targetTopMargin: Appearance.sizes.baseBarHeight + Appearance.sizes.hyprlandGapsOut + 4
        readonly property real hiddenTopMargin: -(cardContainer.height + 40)

        WlrLayershell.namespace: "quickshell:diNotificationCenter"
        WlrLayershell.layer: WlrLayer.Overlay
        // Only claim exclusive keyboard focus when a subpanel (Wi-Fi/Bluetooth) needs text/list input;
        // otherwise Bar holds focus so Quick Toggles inside the Dynamic Island stay keyboard-navigable.
        WlrLayershell.keyboardFocus: (GlobalStates.diQuickTogglesOpen && GlobalStates.diSubpanel !== "")
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None
        exclusiveZone: 0
        color: "transparent"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Component.onCompleted: {
            GlobalStates.diNotificationCenterWindow = panelWindow;
        }

        // =====================================================================
        // Outside-Click Dismissal Mask
        // =====================================================================
        mask: Region {
            item: GlobalStates.diQuickTogglesOpen ? outsideClickMask : null
        }

        Item {
            id: outsideClickMask
            anchors {
                fill: parent
                // Leave the bar itself clickable while Quick Toggles are open
                topMargin: Config.options.bar.bottom ? 0 : Appearance.sizes.baseBarHeight
                bottomMargin: Config.options.bar.bottom ? Appearance.sizes.baseBarHeight : 0
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: GlobalStates.diQuickTogglesOpen = false
            }
        }

        // =====================================================================
        // Open / Close & Subpanel Transitions
        // =====================================================================
        Connections {
            target: GlobalStates
            function onDiQuickTogglesOpenChanged() {
                if (GlobalStates.diQuickTogglesOpen) {
                    animOut.stop();
                    panelWindow.reallyVisible = true;
                    animIn.restart();
                } else {
                    animIn.stop();
                    animOut.restart();
                }
            }

            function onDiSubpanelChanged() {
                if (GlobalStates.diSubpanel === "wifi" || GlobalStates.diSubpanel === "bluetooth") {
                    if (!panelWindow.reallyVisible) {
                        animOut.stop();
                        panelWindow.reallyVisible = true;
                        animIn.restart();
                    }
                    const targetLoader = GlobalStates.diSubpanel === "wifi" ? wifiPanelLoader : btPanelLoader;
                    Qt.callLater(() => targetLoader.item?.forceActiveFocus());
                }
            }
        }

        ParallelAnimation {
            id: animIn
            NumberAnimation {
                target: cardContainer
                property: "anchors.topMargin"
                from: panelWindow.hiddenTopMargin
                to: panelWindow.targetTopMargin
                duration: 350
                easing.type: Easing.OutBack
                easing.overshoot: 1.1
            }
            NumberAnimation {
                target: cardContainer
                property: "opacity"
                from: 0
                to: 1
                duration: 250
                easing.type: Easing.OutCubic
            }
        }

        ParallelAnimation {
            id: animOut
            NumberAnimation {
                target: cardContainer
                property: "anchors.topMargin"
                from: cardContainer.anchors.topMargin
                to: panelWindow.hiddenTopMargin
                duration: 250
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: cardContainer
                property: "opacity"
                to: 0
                duration: 200
                easing.type: Easing.InCubic
            }
            onFinished: {
                panelWindow.reallyVisible = false;
            }
        }

        // =====================================================================
        // Card Container & Content
        // =====================================================================
        StyledRectangularShadow {
            target: cardContainer
        }

        Rectangle {
            id: cardContainer
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            opacity: 0

            Component.onCompleted: {
                cardContainer.anchors.topMargin = panelWindow.hiddenTopMargin;
            }

            width: GlobalStates.diSubpanel !== ""
                ? Math.min(340, (panelWindow.screen?.width ?? 600) - 40)
                : Math.min(420, (panelWindow.screen?.width ?? 600) - 40)
            height: GlobalStates.diSubpanel !== ""
                ? Math.min(360, (panelWindow.screen?.height ?? 800) - 100)
                : Math.min(480, (panelWindow.screen?.height ?? 800) - 100)
            radius: Appearance.rounding.windowRounding ?? 16
            color: Appearance.colors.colUiBackground
            border.width: 1
            border.color: ColorUtils.transparentize(Appearance.colors.colLayer0Border, 0.8)

            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

            // Absorb clicks inside the card so they don't trigger `outsideClickMask`
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: (mouse) => { mouse.accepted = true; }
            }

            Keys.onPressed: (event) => {
                if (GlobalStates.diSubpanel !== "") return;
                switch (event.key) {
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
                        GlobalStates.diQuickTogglesOpen = false;
                        break;
                }
            }

            WindowGlass {
                anchors.fill: parent
                glassEnabled: (parent?.color.a ?? 0) > 0
                cardRadius: parent?.radius ?? 0
                tint: parent?.color ?? "transparent"
            }

            // Default view: Notification Center
            ColumnLayout {
                visible: GlobalStates.diSubpanel === ""
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // Header row
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 28
                    spacing: 8

                    MaterialSymbol {
                        text: "notifications"
                        iconSize: 20
                        color: Appearance.colors.colPrimary
                    }

                    StyledText {
                        text: Translation.tr("Notifications")
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.weight: Font.DemiBold
                        color: Appearance.colors.colOnLayer0
                    }

                    Item { Layout.fillWidth: true }

                    // Unread/total notification count badge
                    Rectangle {
                        visible: Notifications.list.length > 0
                        implicitWidth: Math.max(22, countText.implicitWidth + 10)
                        implicitHeight: 20
                        radius: 10
                        color: Appearance.colors.colPrimaryContainer

                        StyledText {
                            id: countText
                            anchors.centerIn: parent
                            text: Notifications.list.length.toString()
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            font.weight: Font.Bold
                            color: Appearance.colors.colOnPrimaryContainer
                        }
                    }

                    // Close button
                    Item {
                        implicitWidth: 24
                        implicitHeight: 24

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "close"
                            iconSize: 18
                            color: closeMouseArea.containsMouse ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                        }

                        MouseArea {
                            id: closeMouseArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: GlobalStates.diQuickTogglesOpen = false
                        }
                    }
                }

                // Notification list body
                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    NotificationList {
                        anchors.fill: parent
                    }
                }
            }

            // Wi-Fi subpanel
            Loader {
                id: wifiPanelLoader
                anchors.fill: parent
                anchors.margins: 12
                active: panelWindow.reallyVisible && GlobalStates.diSubpanel === "wifi"
                visible: active
                focus: active
                source: Qt.resolvedUrl("DiWifiPanel.qml")
                onLoaded: Qt.callLater(() => item?.forceActiveFocus())
            }

            // Bluetooth subpanel
            Loader {
                id: btPanelLoader
                anchors.fill: parent
                anchors.margins: 12
                active: panelWindow.reallyVisible && GlobalStates.diSubpanel === "bluetooth"
                visible: active
                focus: active
                source: Qt.resolvedUrl("DiBluetoothPanel.qml")
                onLoaded: Qt.callLater(() => item?.forceActiveFocus())
            }
        }

        // =====================================================================
        // IPC Handlers & Compositor Shortcuts
        // =====================================================================
        IpcHandler {
            target: "sidebarRight"

            function toggle(): void {
                GlobalStates.diQuickTogglesOpen = !GlobalStates.diQuickTogglesOpen;
            }
            function close(): void {
                GlobalStates.diQuickTogglesOpen = false;
            }
            function open(): void {
                GlobalStates.diQuickTogglesOpen = true;
            }
        }

        IpcHandler {
            target: "quickToggles"

            function toggle(): void {
                GlobalStates.diQuickTogglesOpen = !GlobalStates.diQuickTogglesOpen;
            }
            function close(): void {
                GlobalStates.diQuickTogglesOpen = false;
            }
            function open(): void {
                GlobalStates.diQuickTogglesOpen = true;
            }
        }

        CompositorGlobalShortcut {
            name: "sidebarRightToggle"
            description: "Toggles dynamic island quick toggles and notification center"
            onPressed: GlobalStates.diQuickTogglesOpen = !GlobalStates.diQuickTogglesOpen
        }

        CompositorGlobalShortcut {
            name: "sidebarRightOpen"
            description: "Opens dynamic island quick toggles and notification center"
            onPressed: GlobalStates.diQuickTogglesOpen = true
        }

        CompositorGlobalShortcut {
            name: "sidebarRightClose"
            description: "Closes dynamic island quick toggles and notification center"
            onPressed: GlobalStates.diQuickTogglesOpen = false
        }

        CompositorGlobalShortcut {
            name: "quickTogglesToggle"
            description: "Toggles dynamic island quick toggles"
            onPressed: GlobalStates.diQuickTogglesOpen = !GlobalStates.diQuickTogglesOpen
        }
    }
}

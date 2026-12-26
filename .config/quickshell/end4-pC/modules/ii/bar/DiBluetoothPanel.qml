import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Bluetooth
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Dynamic Island Bluetooth Subpanel: lists nearby/paired Bluetooth devices with
 * full keyboard navigation (Arrows/HJKL/Tab, Space to connect/disconnect, Enter
 * to expand Connect/Pair/Forget actions, T to toggle adapter power, R/S/F5 to scan).
 */
FocusScope {
    id: root
    focus: true

    // =========================================================================
    // Navigation & Selection State
    // =========================================================================
    property bool inHeader: false
    property int headerIndex: 0       // 0: power, 1: scan, 2: back
    property int selectedIndex: 0
    property var selectedDevice: null
    property var expandedDevice: null
    property int actionIndex: 0       // 0: connect/disconnect, 1: pair/forget

    readonly property var devices: BluetoothStatus.friendlyDeviceList
    readonly property bool isDiscovering: Bluetooth.defaultAdapter?.discovering ?? false

    // =========================================================================
    // Helper Functions
    // =========================================================================

    function closePanel() {
        const adapter = Bluetooth.defaultAdapter;
        if (adapter) adapter.discovering = false;
        root.expandedDevice = null;
        GlobalStates.diSubpanel = "";
    }

    function selectIndex(idx) {
        const list = root.devices;
        if (list.length === 0) {
            root.selectedIndex = 0;
            root.selectedDevice = null;
            return;
        }
        const clamped = Math.max(0, Math.min(idx, list.length - 1));
        root.selectedIndex = clamped;
        root.selectedDevice = list[clamped] ?? null;
        devicesView.positionViewAtIndex(clamped, ListView.Contain);
    }

    // Keep selection anchored to the same device object when the sorted list refreshes
    function syncSelectionToModel() {
        const list = root.devices;
        if (root.expandedDevice && !list.includes(root.expandedDevice)) {
            root.expandedDevice = null;
        }
        if (root.selectedDevice) {
            const idx = list.indexOf(root.selectedDevice);
            if (idx >= 0) {
                root.selectIndex(idx);
                return;
            }
        }
        root.selectIndex(root.selectedIndex);
    }

    function toggleConnect(device) {
        if (!device) return;
        if (BluetoothStatus.isConnected(device)) device.disconnect();
        else device.connect();
    }

    function togglePair(device) {
        if (!device) return;
        if (device.paired) device.forget();
        else device.pair();
    }

    // =========================================================================
    // Lifecycle & Service Connections
    // =========================================================================
    Component.onCompleted: {
        root.selectIndex(0);
        const adapter = Bluetooth.defaultAdapter;
        if (adapter?.enabled) adapter.discovering = true;
        Qt.callLater(() => root.forceActiveFocus());
    }

    Component.onDestruction: {
        const adapter = Bluetooth.defaultAdapter;
        if (adapter) adapter.discovering = false;
    }

    Connections {
        target: BluetoothStatus
        function onFriendlyDeviceListChanged() { root.syncSelectionToModel(); }
        function onEnabledChanged() {
            const adapter = Bluetooth.defaultAdapter;
            if (BluetoothStatus.enabled) {
                if (adapter) adapter.discovering = true;
                root.inHeader = false;
                root.selectIndex(0);
                Qt.callLater(() => root.forceActiveFocus());
            } else {
                if (adapter) adapter.discovering = false;
                root.expandedDevice = null;
            }
        }
    }

    // =========================================================================
    // Keyboard Navigation
    // =========================================================================
    Keys.onPressed: (event) => {
        // Esc / Backspace collapses expanded device actions first, otherwise returns to Notification Center
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_Backspace) {
            event.accepted = true;
            if (root.expandedDevice !== null) root.expandedDevice = null;
            else root.closePanel();
            return;
        }

        if (!BluetoothStatus.available) return;

        if (event.key === Qt.Key_T) {
            event.accepted = true;
            BluetoothStatus.togglePower();
            return;
        }
        if (event.key === Qt.Key_R || event.key === Qt.Key_S || event.key === Qt.Key_F5) {
            event.accepted = true;
            const adapter = Bluetooth.defaultAdapter;
            if (adapter && BluetoothStatus.enabled) adapter.discovering = !adapter.discovering;
            return;
        }

        const isUp = event.key === Qt.Key_Up || event.key === Qt.Key_K;
        const isDown = event.key === Qt.Key_Down || event.key === Qt.Key_J;
        const isLeft = event.key === Qt.Key_Left || event.key === Qt.Key_H;
        const isRight = event.key === Qt.Key_Right || event.key === Qt.Key_L;
        const isEnter = event.key === Qt.Key_Return || event.key === Qt.Key_Enter;
        const isConfirm = isEnter || event.key === Qt.Key_Space;

        // Powered-off state: toggle between header controls (power / back) and the Turn On CTA
        if (!BluetoothStatus.enabled) {
            if (isUp || isDown || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                event.accepted = true;
                root.inHeader = !root.inHeader;
                root.headerIndex = 0;
            } else if ((isLeft || isRight) && root.inHeader) {
                event.accepted = true;
                root.headerIndex = (root.headerIndex === 0) ? 2 : 0;
            } else if (isConfirm) {
                event.accepted = true;
                if (root.inHeader && root.headerIndex === 2) root.closePanel();
                else BluetoothStatus.togglePower();
            }
            return;
        }

        // Header toolbar focus
        if (root.inHeader) {
            if (isLeft) {
                event.accepted = true;
                root.headerIndex = (root.headerIndex + 2) % 3;
            } else if (isRight) {
                event.accepted = true;
                root.headerIndex = (root.headerIndex + 1) % 3;
            } else if (event.key === Qt.Key_Tab) {
                event.accepted = true;
                if (root.headerIndex < 2) root.headerIndex++;
                else if (root.devices.length > 0) { root.inHeader = false; root.selectIndex(0); }
                else root.headerIndex = 0;
            } else if (event.key === Qt.Key_Backtab) {
                event.accepted = true;
                if (root.headerIndex > 0) root.headerIndex--;
                else if (root.devices.length > 0) { root.inHeader = false; root.selectIndex(root.devices.length - 1); }
                else root.headerIndex = 2;
            } else if (isDown && root.devices.length > 0) {
                event.accepted = true;
                root.inHeader = false;
                root.selectIndex(root.selectedIndex);
            } else if (isConfirm) {
                event.accepted = true;
                if (root.headerIndex === 0) BluetoothStatus.togglePower();
                else if (root.headerIndex === 1) {
                    const adapter = Bluetooth.defaultAdapter;
                    if (adapter) adapter.discovering = !adapter.discovering;
                } else {
                    root.closePanel();
                }
            }
            return;
        }

        // Expanded device inline actions (Connect/Disconnect vs. Pair/Forget)
        const currentDevice = root.devices[root.selectedIndex] ?? null;
        if (currentDevice && root.expandedDevice === currentDevice) {
            if (isLeft || isRight || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                event.accepted = true;
                root.actionIndex = 1 - root.actionIndex;
                return;
            }
            if (isConfirm) {
                event.accepted = true;
                if (root.actionIndex === 0) root.toggleConnect(currentDevice);
                else root.togglePair(currentDevice);
                root.expandedDevice = null;
                return;
            }
        }

        // Device list navigation
        if (isUp) {
            event.accepted = true;
            root.expandedDevice = null;
            if (root.devices.length === 0 || root.selectedIndex <= 0) {
                root.inHeader = true;
                root.headerIndex = 0;
            } else {
                root.selectIndex(root.selectedIndex - 1);
            }
        } else if (isDown) {
            event.accepted = true;
            root.expandedDevice = null;
            if (root.selectedIndex < root.devices.length - 1) root.selectIndex(root.selectedIndex + 1);
        } else if (event.key === Qt.Key_Tab) {
            event.accepted = true;
            root.expandedDevice = null;
            if (root.selectedIndex < root.devices.length - 1) root.selectIndex(root.selectedIndex + 1);
            else { root.inHeader = true; root.headerIndex = 0; }
        } else if (event.key === Qt.Key_Backtab) {
            event.accepted = true;
            root.expandedDevice = null;
            if (root.selectedIndex > 0) root.selectIndex(root.selectedIndex - 1);
            else { root.inHeader = true; root.headerIndex = 2; }
        } else if (event.key === Qt.Key_Space) {
            event.accepted = true;
            if (currentDevice) root.toggleConnect(currentDevice);
        } else if (isEnter) {
            event.accepted = true;
            if (currentDevice) {
                root.expandedDevice = currentDevice;
                root.actionIndex = 0;
                devicesView.positionViewAtIndex(root.selectedIndex, ListView.Contain);
            } else {
                const adapter = Bluetooth.defaultAdapter;
                if (adapter) adapter.discovering = true;
            }
        }
    }

    // =========================================================================
    // Reusable Inline Components
    // =========================================================================
    component PillBtn: Rectangle {
        id: btn
        property string label: ""
        property bool focused: false
        property bool primary: false
        property bool danger: false
        signal clicked()

        implicitWidth: lbl.implicitWidth + 16
        implicitHeight: 24
        radius: 12
        color: focused
            ? (danger ? Appearance.colors.colError : Appearance.colors.colPrimary)
            : (primary ? Appearance.colors.colPrimaryContainer : ColorUtils.transparentize(Appearance.colors.colLayer2, 0.4))

        StyledText {
            id: lbl
            anchors.centerIn: parent
            text: btn.label
            font.pixelSize: Appearance.font.pixelSize.smallest
            font.weight: Font.Medium
            color: btn.focused
                ? (btn.danger ? Appearance.colors.colOnError : Appearance.colors.colOnPrimary)
                : (btn.danger ? Appearance.colors.colError : (btn.primary ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnLayer0))
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    component HeaderIconBtn: Rectangle {
        id: hBtn
        property string icon: ""
        property bool focused: false
        property bool activeHighlight: false
        property color idleColor: Appearance.colors.colOnLayer0
        signal clicked()

        implicitWidth: 24
        implicitHeight: 24
        radius: 12
        color: focused
            ? Appearance.colors.colPrimary
            : (activeHighlight
                ? Appearance.colors.colSecondaryContainer
                : (hMouse.containsMouse ? ColorUtils.transparentize(Appearance.colors.colLayer2, 0.3) : "transparent"))

        MaterialSymbol {
            anchors.centerIn: parent
            text: hBtn.icon
            iconSize: 16
            color: hBtn.focused
                ? Appearance.colors.colOnPrimary
                : (hBtn.activeHighlight ? Appearance.colors.colOnSecondaryContainer : hBtn.idleColor)
        }

        MouseArea {
            id: hMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: hBtn.clicked()
        }
    }

    // =========================================================================
    // UI Layout
    // =========================================================================
    ColumnLayout {
        anchors.fill: parent
        spacing: 8

        // Header bar (title, active device name, power toggle, scan, back)
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            spacing: 6

            MaterialSymbol {
                text: BluetoothStatus.connected ? "bluetooth_connected" : (BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled")
                iconSize: 18
                color: BluetoothStatus.enabled ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
            }

            StyledText {
                text: Translation.tr("Bluetooth")
                font.pixelSize: Appearance.font.pixelSize.normal
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer0
            }

            StyledText {
                Layout.fillWidth: true
                text: (BluetoothStatus.enabled && BluetoothStatus.connected) ? (BluetoothStatus.firstActiveDevice?.name ?? "") : ""
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            // Power toggle pill
            Rectangle {
                id: btPowerBtn
                visible: BluetoothStatus.available
                implicitWidth: btPowerRow.implicitWidth + 12
                implicitHeight: 24
                radius: 12
                readonly property bool isFocused: root.inHeader && root.headerIndex === 0

                color: isFocused
                    ? Appearance.colors.colPrimary
                    : (BluetoothStatus.enabled ? Appearance.colors.colSecondaryContainer : ColorUtils.transparentize(Appearance.colors.colLayer1, 0.4))
                border.width: isFocused ? 0 : 1
                border.color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.85)

                RowLayout {
                    id: btPowerRow
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialSymbol {
                        text: BluetoothStatus.enabled ? "bluetooth" : "bluetooth_disabled"
                        iconSize: 14
                        color: btPowerBtn.isFocused
                            ? Appearance.colors.colOnPrimary
                            : (BluetoothStatus.enabled ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colSubtext)
                    }

                    StyledText {
                        text: BluetoothStatus.enabled ? Translation.tr("On") : Translation.tr("Off")
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        font.weight: Font.Medium
                        color: btPowerBtn.isFocused
                            ? Appearance.colors.colOnPrimary
                            : (BluetoothStatus.enabled ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colSubtext)
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        BluetoothStatus.togglePower();
                        root.forceActiveFocus();
                    }
                }
            }

            // Discovery toggle button
            HeaderIconBtn {
                visible: BluetoothStatus.available && BluetoothStatus.enabled
                icon: "bluetooth_searching"
                focused: root.inHeader && root.headerIndex === 1
                activeHighlight: root.isDiscovering
                onClicked: {
                    const adapter = Bluetooth.defaultAdapter;
                    if (adapter) adapter.discovering = !adapter.discovering;
                    root.forceActiveFocus();
                }
            }

            // Back button
            HeaderIconBtn {
                icon: "arrow_back"
                focused: root.inHeader && root.headerIndex === 2
                idleColor: Appearance.colors.colSubtext
                onClicked: root.closePanel()
            }
        }

        // Discovery progress bar
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 3

            Rectangle {
                anchors.fill: parent
                radius: 2
                color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.92)
                visible: !root.isDiscovering
            }

            StyledIndeterminateProgressBar {
                anchors.fill: parent
                visible: root.isDiscovering
            }
        }

        // Main body (empty/disabled state or device list)
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                visible: !BluetoothStatus.available || !BluetoothStatus.enabled || root.devices.length === 0
                spacing: 10

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: (!BluetoothStatus.available || !BluetoothStatus.enabled) ? "bluetooth_disabled" : "bluetooth_searching"
                    iconSize: 34
                    color: Appearance.colors.colSubtext
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: !BluetoothStatus.available
                        ? Translation.tr("No Bluetooth adapter found")
                        : (!BluetoothStatus.enabled
                            ? Translation.tr("Bluetooth is turned off")
                            : (root.isDiscovering ? Translation.tr("Searching for devices...") : Translation.tr("No Bluetooth devices found")))
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                }

                PillBtn {
                    visible: BluetoothStatus.available && !BluetoothStatus.enabled
                    Layout.alignment: Qt.AlignHCenter
                    implicitHeight: 30
                    radius: 15
                    label: Translation.tr("Turn Bluetooth On")
                    focused: !root.inHeader
                    primary: true
                    onClicked: BluetoothStatus.togglePower()
                }
            }

            ListView {
                id: devicesView
                anchors.fill: parent
                visible: BluetoothStatus.available && BluetoothStatus.enabled && root.devices.length > 0
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds

                model: ScriptModel { values: root.devices }

                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: devicesView.width
                        height: devicesView.height
                        radius: Appearance.rounding.small ?? 8
                    }
                }

                delegate: Rectangle {
                    id: btDelegate
                    required property BluetoothDevice modelData
                    required property int index

                    readonly property BluetoothDevice device: modelData
                    readonly property bool isConnected: BluetoothStatus.isConnected(device)
                    readonly property bool isSelected: !root.inHeader && root.selectedIndex === btDelegate.index
                    readonly property bool isExpanded: !!device && root.expandedDevice === device

                    width: ListView.view.width
                    height: btCol.implicitHeight + 14
                    radius: Appearance.rounding.small ?? 10
                    color: isSelected
                        ? ColorUtils.transparentize(Appearance.colors.colPrimaryContainer, 0.25)
                        : (isConnected
                            ? ColorUtils.transparentize(Appearance.colors.colSecondaryContainer, 0.55)
                            : (btRowMouse.containsMouse ? ColorUtils.transparentize(Appearance.colors.colLayer2, 0.5) : "transparent"))
                    border.width: isSelected ? 1 : 0
                    border.color: isSelected ? Appearance.colors.colPrimary : "transparent"

                    Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 120 } }

                    MouseArea {
                        id: btRowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.inHeader = false;
                            root.selectIndex(btDelegate.index);
                            root.expandedDevice = btDelegate.isExpanded ? null : btDelegate.device;
                            root.actionIndex = 0;
                            root.forceActiveFocus();
                        }
                    }

                    ColumnLayout {
                        id: btCol
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: 7
                            leftMargin: 10
                            rightMargin: 10
                        }
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            MaterialSymbol {
                                text: Icons.getBluetoothDeviceMaterialSymbol(btDelegate.device?.icon || "")
                                iconSize: 18
                                color: (btDelegate.isConnected || btDelegate.isSelected)
                                    ? Appearance.colors.colPrimary
                                    : Appearance.colors.colOnLayer0
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    text: btDelegate.device?.name || Translation.tr("Unknown device")
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    font.weight: (btDelegate.isConnected || btDelegate.isSelected) ? Font.DemiBold : Font.Normal
                                    color: Appearance.colors.colOnLayer0
                                }

                                StyledText {
                                    visible: (btDelegate.isConnected || btDelegate.device?.paired) ?? false
                                    Layout.fillWidth: true
                                    font.pixelSize: Appearance.font.pixelSize.smallest
                                    color: btDelegate.isConnected ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                                    elide: Text.ElideRight
                                    text: {
                                        if (!btDelegate.device?.paired && !btDelegate.isConnected) return "";
                                        let status = btDelegate.isConnected ? Translation.tr("Connected") : Translation.tr("Paired");
                                        if (btDelegate.device?.batteryAvailable && Number.isFinite(Number(btDelegate.device?.battery))) {
                                            status += ` • ${Math.round(Number(btDelegate.device.battery) * 100)}%`;
                                        }
                                        return status;
                                    }
                                }
                            }

                            MaterialSymbol {
                                text: btDelegate.isConnected && !btDelegate.isExpanded ? "check_circle" : "keyboard_arrow_down"
                                fill: btDelegate.isConnected && !btDelegate.isExpanded ? 1 : 0
                                iconSize: 16
                                color: btDelegate.isConnected ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                                rotation: btDelegate.isExpanded ? 180 : 0
                                Behavior on rotation { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                            }
                        }

                        // Expanded inline actions (Pair/Forget & Connect/Disconnect)
                        RowLayout {
                            visible: btDelegate.isExpanded
                            Layout.fillWidth: true
                            spacing: 6
                            Item { Layout.fillWidth: true }

                            PillBtn {
                                label: (btDelegate.device?.paired ?? false) ? Translation.tr("Forget") : Translation.tr("Pair")
                                danger: btDelegate.device?.paired ?? false
                                focused: btDelegate.isExpanded && root.actionIndex === 1
                                onClicked: {
                                    root.togglePair(btDelegate.device);
                                    root.expandedDevice = null;
                                    root.forceActiveFocus();
                                }
                            }

                            PillBtn {
                                label: btDelegate.isConnected ? Translation.tr("Disconnect") : Translation.tr("Connect")
                                primary: true
                                focused: btDelegate.isExpanded && root.actionIndex === 0
                                onClicked: {
                                    root.toggleConnect(btDelegate.device);
                                    root.expandedDevice = null;
                                    root.forceActiveFocus();
                                }
                            }
                        }
                    }
                }
            }
        }

        // Footer keybinding hint
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.expandedDevice !== null
                ? Translation.tr("←→ Action  •  Enter Confirm  •  Esc Collapse")
                : Translation.tr("↑↓ Select  •  Enter Actions  •  Space Toggle  •  T On/Off  •  Esc Back")
            font.pixelSize: Appearance.font.pixelSize.smallest - 1
            color: Appearance.colors.colSubtext
            opacity: 0.7
            elide: Text.ElideRight
        }
    }
}

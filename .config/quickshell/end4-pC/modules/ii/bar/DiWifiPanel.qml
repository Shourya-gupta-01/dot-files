import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import qs
import qs.services
import qs.services.network
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Dynamic Island Wi-Fi Subpanel: lists nearby access points with full keyboard
 * navigation (Arrows/HJKL/Tab, Enter/Space to connect or expand active actions,
 * inline password prompt, P to force password entry, T to toggle Wi-Fi, R/F5 to rescan).
 */
FocusScope {
    id: root
    focus: true

    // =========================================================================
    // Navigation & Selection State
    // =========================================================================
    property bool inHeader: false
    property int headerIndex: 0       // 0: power, 1: rescan, 2: back
    property int selectedIndex: 0
    property string selectedSsid: ""
    property string expandedActionSsid: ""
    property int actionButtonIndex: 0

    readonly property var networks: Network.friendlyWifiNetworks
    readonly property bool anyAskingPassword: root.networks.some(n => n.askingPassword)

    // =========================================================================
    // Helper Functions
    // =========================================================================

    function closePanel() {
        for (const n of root.networks) n.askingPassword = false;
        root.expandedActionSsid = "";
        GlobalStates.diSubpanel = "";
    }

    function selectIndex(idx) {
        const list = root.networks;
        if (list.length === 0) {
            root.selectedIndex = 0;
            root.selectedSsid = "";
            return;
        }
        const clamped = Math.max(0, Math.min(idx, list.length - 1));
        root.selectedIndex = clamped;
        root.selectedSsid = list[clamped]?.ssid ?? "";
        networksView.positionViewAtIndex(clamped, ListView.Contain);
    }

    // Preserve selection on the same SSID when scan results re-sort
    function syncSelectionToModel() {
        const list = root.networks;
        if (root.selectedSsid !== "") {
            const idx = list.findIndex(n => n.ssid === root.selectedSsid);
            if (idx >= 0) {
                root.selectIndex(idx);
                return;
            }
        }
        root.selectIndex(root.selectedIndex);
    }

    function activateNetwork(ap, forcePassword) {
        if (!ap) return;
        for (const n of root.networks) {
            if (n !== ap) n.askingPassword = false;
        }
        if (ap.active) {
            root.expandedActionSsid = (root.expandedActionSsid === ap.ssid) ? "" : ap.ssid;
            root.actionButtonIndex = 0;
            return;
        }
        root.expandedActionSsid = "";
        if (ap.isSecure && (forcePassword || !Network.hasSavedConnection(ap.ssid))) {
            ap.askingPassword = true;
            return;
        }
        Network.connectToWifiNetwork(ap);
    }

    function activeActionList(ap) {
        if (!ap?.active) return [];
        const actions = [
            { id: "disconnect", label: Translation.tr("Disconnect"), danger: false },
            { id: "forget",     label: Translation.tr("Forget"),     danger: true }
        ];
        // Offer captive-portal check for open networks
        if ((ap.security ?? "").trim().length === 0) {
            actions.push({ id: "portal", label: Translation.tr("Portal"), danger: false });
        }
        return actions;
    }

    function executeActiveAction(ap, actionId) {
        if (!ap) return;
        if (actionId === "disconnect") {
            Network.disconnectWifiNetwork();
        } else if (actionId === "forget") {
            Network.forgetWifiNetwork(ap);
        } else if (actionId === "portal") {
            Network.openPublicWifiPortal();
            GlobalStates.diQuickTogglesOpen = false;
        }
        root.expandedActionSsid = "";
    }

    // =========================================================================
    // Lifecycle & Service Connections
    // =========================================================================
    Component.onCompleted: {
        root.selectIndex(0);
        if (Network.wifiEnabled) Network.rescanWifi();
        Qt.callLater(() => root.forceActiveFocus());
    }

    Component.onDestruction: {
        for (const n of root.networks) n.askingPassword = false;
    }

    Connections {
        target: Network
        function onFriendlyWifiNetworksChanged() { root.syncSelectionToModel(); }
        function onWifiEnabledChanged() {
            if (Network.wifiEnabled) {
                Network.rescanWifi();
                root.inHeader = false;
                root.selectIndex(0);
                Qt.callLater(() => root.forceActiveFocus());
            } else {
                root.expandedActionSsid = "";
            }
        }
    }

    // =========================================================================
    // Keyboard Navigation
    // =========================================================================
    Keys.onPressed: (event) => {
        // Let the inline password FocusScope handle keys while prompting
        if (root.anyAskingPassword) return;

        if (event.key === Qt.Key_T) {
            event.accepted = true;
            Network.toggleWifi();
            return;
        }
        if (event.key === Qt.Key_R || event.key === Qt.Key_F5) {
            event.accepted = true;
            if (Network.wifiEnabled) Network.rescanWifi();
            return;
        }
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_Backspace) {
            event.accepted = true;
            if (root.expandedActionSsid !== "") root.expandedActionSsid = "";
            else root.closePanel();
            return;
        }

        const isUp = event.key === Qt.Key_Up || event.key === Qt.Key_K;
        const isDown = event.key === Qt.Key_Down || event.key === Qt.Key_J;
        const isLeft = event.key === Qt.Key_Left || event.key === Qt.Key_H;
        const isRight = event.key === Qt.Key_Right || event.key === Qt.Key_L;
        const isConfirm = event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space;

        // Disabled Wi-Fi state: toggle between header controls and Turn Wi-Fi On CTA
        if (!Network.wifiEnabled) {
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
                else Network.enableWifi(true);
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
                else if (root.networks.length > 0) { root.inHeader = false; root.selectIndex(0); }
                else root.headerIndex = 0;
            } else if (event.key === Qt.Key_Backtab) {
                event.accepted = true;
                if (root.headerIndex > 0) root.headerIndex--;
                else if (root.networks.length > 0) { root.inHeader = false; root.selectIndex(root.networks.length - 1); }
                else root.headerIndex = 2;
            } else if (isDown && root.networks.length > 0) {
                event.accepted = true;
                root.inHeader = false;
                root.selectIndex(root.selectedIndex);
            } else if (isConfirm) {
                event.accepted = true;
                if (root.headerIndex === 0) Network.toggleWifi();
                else if (root.headerIndex === 1) Network.rescanWifi();
                else root.closePanel();
            }
            return;
        }

        // Expanded actions for the currently connected network
        const currentAp = root.networks[root.selectedIndex];
        if (currentAp?.active && root.expandedActionSsid === currentAp.ssid) {
            const actions = root.activeActionList(currentAp);
            if (isLeft || event.key === Qt.Key_Backtab) {
                event.accepted = true;
                root.actionButtonIndex = (root.actionButtonIndex - 1 + actions.length) % actions.length;
                return;
            }
            if (isRight || event.key === Qt.Key_Tab) {
                event.accepted = true;
                root.actionButtonIndex = (root.actionButtonIndex + 1) % actions.length;
                return;
            }
            if (isConfirm) {
                event.accepted = true;
                root.executeActiveAction(currentAp, actions[root.actionButtonIndex].id);
                return;
            }
        }

        // Network list navigation
        if (isUp) {
            event.accepted = true;
            root.expandedActionSsid = "";
            if (root.networks.length === 0 || root.selectedIndex <= 0) {
                root.inHeader = true;
                root.headerIndex = 0;
            } else {
                root.selectIndex(root.selectedIndex - 1);
            }
        } else if (isDown) {
            event.accepted = true;
            root.expandedActionSsid = "";
            if (root.selectedIndex < root.networks.length - 1) root.selectIndex(root.selectedIndex + 1);
        } else if (event.key === Qt.Key_Tab) {
            event.accepted = true;
            root.expandedActionSsid = "";
            if (root.selectedIndex < root.networks.length - 1) root.selectIndex(root.selectedIndex + 1);
            else { root.inHeader = true; root.headerIndex = 0; }
        } else if (event.key === Qt.Key_Backtab) {
            event.accepted = true;
            root.expandedActionSsid = "";
            if (root.selectedIndex > 0) root.selectIndex(root.selectedIndex - 1);
            else { root.inHeader = true; root.headerIndex = 2; }
        } else if (event.key === Qt.Key_P) {
            event.accepted = true;
            if (currentAp?.isSecure && !currentAp.active) root.activateNetwork(currentAp, true);
        } else if (isConfirm) {
            event.accepted = true;
            if (currentAp) root.activateNetwork(currentAp, false);
            else Network.rescanWifi();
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
        property bool enabledLook: true
        signal clicked()

        implicitWidth: lbl.implicitWidth + 16
        implicitHeight: 24
        radius: 12
        color: focused
            ? (danger ? Appearance.colors.colError : Appearance.colors.colPrimary)
            : (primary && enabledLook
                ? Appearance.colors.colPrimaryContainer
                : ColorUtils.transparentize(Appearance.colors.colLayer2, 0.4))

        StyledText {
            id: lbl
            anchors.centerIn: parent
            text: btn.label
            font.pixelSize: Appearance.font.pixelSize.smallest
            font.weight: Font.Medium
            color: btn.focused
                ? (btn.danger ? Appearance.colors.colOnError : Appearance.colors.colOnPrimary)
                : (btn.danger
                    ? Appearance.colors.colError
                    : (btn.primary ? (btn.enabledLook ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colSubtext) : Appearance.colors.colOnLayer0))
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
        property color idleColor: Appearance.colors.colOnLayer0
        signal clicked()

        implicitWidth: 24
        implicitHeight: 24
        radius: 12
        color: focused
            ? Appearance.colors.colPrimary
            : (hMouse.containsMouse ? ColorUtils.transparentize(Appearance.colors.colLayer2, 0.3) : "transparent")

        MaterialSymbol {
            anchors.centerIn: parent
            text: hBtn.icon
            iconSize: 16
            color: hBtn.focused ? Appearance.colors.colOnPrimary : hBtn.idleColor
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

        // Header bar (title, connected SSID, power toggle, rescan, back)
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 28
            spacing: 6

            MaterialSymbol {
                text: Network.wifiEnabled ? (Network.materialSymbol || "wifi") : "wifi_off"
                iconSize: 18
                color: Network.wifiEnabled ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
            }

            StyledText {
                text: Translation.tr("Wi-Fi")
                font.pixelSize: Appearance.font.pixelSize.normal
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer0
            }

            StyledText {
                Layout.fillWidth: true
                text: (Network.wifiEnabled && Network.wifiStatus === "connected") ? Network.networkName : ""
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
                elide: Text.ElideRight
                textFormat: Text.PlainText
            }

            // Wi-Fi power pill
            Rectangle {
                id: powerBtn
                implicitWidth: powerRow.implicitWidth + 12
                implicitHeight: 24
                radius: 12
                readonly property bool isFocused: root.inHeader && root.headerIndex === 0

                color: isFocused
                    ? Appearance.colors.colPrimary
                    : (Network.wifiEnabled ? Appearance.colors.colSecondaryContainer : ColorUtils.transparentize(Appearance.colors.colLayer1, 0.4))
                border.width: isFocused ? 0 : 1
                border.color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.85)

                RowLayout {
                    id: powerRow
                    anchors.centerIn: parent
                    spacing: 4

                    MaterialSymbol {
                        text: Network.wifiEnabled ? "wifi" : "wifi_off"
                        iconSize: 14
                        color: powerBtn.isFocused
                            ? Appearance.colors.colOnPrimary
                            : (Network.wifiEnabled ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colSubtext)
                    }

                    StyledText {
                        text: Network.wifiEnabled ? Translation.tr("On") : Translation.tr("Off")
                        font.pixelSize: Appearance.font.pixelSize.smallest
                        font.weight: Font.Medium
                        color: powerBtn.isFocused
                            ? Appearance.colors.colOnPrimary
                            : (Network.wifiEnabled ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colSubtext)
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Network.toggleWifi();
                        root.forceActiveFocus();
                    }
                }
            }

            HeaderIconBtn {
                visible: Network.wifiEnabled
                icon: "refresh"
                focused: root.inHeader && root.headerIndex === 1
                onClicked: {
                    Network.rescanWifi();
                    root.forceActiveFocus();
                }
            }

            HeaderIconBtn {
                icon: "arrow_back"
                focused: root.inHeader && root.headerIndex === 2
                idleColor: Appearance.colors.colSubtext
                onClicked: root.closePanel()
            }
        }

        // Scan / connection progress bar
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 3

            Rectangle {
                anchors.fill: parent
                radius: 2
                color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.92)
                visible: !Network.wifiScanning && !Network.wifiConnecting
            }

            StyledIndeterminateProgressBar {
                anchors.fill: parent
                visible: Network.wifiScanning || Network.wifiConnecting
            }
        }

        // Main body (empty/disabled state or network list)
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                visible: !Network.wifiEnabled || root.networks.length === 0
                spacing: 10

                MaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    text: !Network.wifiEnabled ? "wifi_off" : "wifi_find"
                    iconSize: 34
                    color: Appearance.colors.colSubtext
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: !Network.wifiEnabled
                        ? Translation.tr("Wi-Fi is turned off")
                        : (Network.wifiScanning ? Translation.tr("Scanning for networks...") : Translation.tr("No networks found"))
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                }

                PillBtn {
                    visible: !Network.wifiEnabled
                    Layout.alignment: Qt.AlignHCenter
                    implicitHeight: 30
                    radius: 15
                    label: Translation.tr("Turn Wi-Fi On")
                    focused: !root.inHeader
                    primary: true
                    onClicked: Network.enableWifi(true)
                }
            }

            ListView {
                id: networksView
                anchors.fill: parent
                visible: Network.wifiEnabled && root.networks.length > 0
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds

                model: ScriptModel { values: root.networks }

                layer.enabled: true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: networksView.width
                        height: networksView.height
                        radius: Appearance.rounding.small ?? 8
                    }
                }

                delegate: Rectangle {
                    id: netDelegate
                    required property WifiAccessPoint modelData
                    required property int index

                    readonly property WifiAccessPoint wifiNetwork: modelData
                    readonly property bool isSelected: !root.inHeader && root.selectedIndex === netDelegate.index
                    readonly property bool isConnecting: !!wifiNetwork && Network.wifiConnectTarget === wifiNetwork && !wifiNetwork.active
                    readonly property bool isAskingPwd: wifiNetwork?.askingPassword ?? false
                    readonly property bool isExpandedActions: (wifiNetwork?.active ?? false) && root.expandedActionSsid === (wifiNetwork?.ssid ?? "")
                    readonly property bool hasError: Network.lastErrorSsid !== "" && Network.lastErrorSsid === (wifiNetwork?.ssid ?? "")

                    width: ListView.view.width
                    height: netCol.implicitHeight + 14
                    radius: Appearance.rounding.small ?? 10
                    color: isSelected
                        ? ColorUtils.transparentize(Appearance.colors.colPrimaryContainer, 0.25)
                        : (wifiNetwork?.active
                            ? ColorUtils.transparentize(Appearance.colors.colSecondaryContainer, 0.55)
                            : (rowMouse.containsMouse ? ColorUtils.transparentize(Appearance.colors.colLayer2, 0.5) : "transparent"))
                    border.width: isSelected ? 1 : 0
                    border.color: isSelected ? Appearance.colors.colPrimary : "transparent"

                    Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 120 } }

                    onIsAskingPwdChanged: {
                        if (isAskingPwd) {
                            root.inHeader = false;
                            root.selectIndex(netDelegate.index);
                            passwordPrompt.pwdFocusIndex = 0;
                            passwordPrompt.showPassword = false;
                            Qt.callLater(() => {
                                passwordInput.selectAll();
                                passwordInput.forceActiveFocus();
                            });
                        } else if (root.visible && !root.anyAskingPassword) {
                            Qt.callLater(() => root.forceActiveFocus());
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: !netDelegate.isAskingPwd
                        onClicked: {
                            root.inHeader = false;
                            root.selectIndex(netDelegate.index);
                            root.activateNetwork(netDelegate.wifiNetwork, false);
                            if (!netDelegate.wifiNetwork?.askingPassword) root.forceActiveFocus();
                        }
                    }

                    ColumnLayout {
                        id: netCol
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: 7
                            leftMargin: 10
                            rightMargin: 10
                        }
                        spacing: 6

                        // Network summary row
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            MaterialSymbol {
                                property int strength: netDelegate.wifiNetwork?.strength ?? 0
                                text: strength > 80 ? "signal_wifi_4_bar"
                                    : strength > 60 ? "network_wifi_3_bar"
                                    : strength > 40 ? "network_wifi_2_bar"
                                    : strength > 20 ? "network_wifi_1_bar"
                                    : "signal_wifi_0_bar"
                                iconSize: 18
                                color: (netDelegate.wifiNetwork?.active || netDelegate.isSelected)
                                    ? Appearance.colors.colPrimary
                                    : Appearance.colors.colOnLayer0
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                StyledText {
                                    Layout.fillWidth: true
                                    text: netDelegate.wifiNetwork?.ssid ?? Translation.tr("Unknown")
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    font.weight: (netDelegate.wifiNetwork?.active || netDelegate.isSelected) ? Font.DemiBold : Font.Normal
                                    color: Appearance.colors.colOnLayer0
                                }

                                StyledText {
                                    visible: netDelegate.wifiNetwork?.active || netDelegate.isConnecting || netDelegate.hasError
                                    Layout.fillWidth: true
                                    text: netDelegate.isConnecting
                                        ? Translation.tr("Connecting...")
                                        : (netDelegate.hasError ? Translation.tr("Connection failed — check password") : Translation.tr("Connected"))
                                    font.pixelSize: Appearance.font.pixelSize.smallest
                                    color: netDelegate.hasError
                                        ? Appearance.colors.colError
                                        : (netDelegate.wifiNetwork?.active ? Appearance.colors.colPrimary : Appearance.colors.colSubtext)
                                    elide: Text.ElideRight
                                }
                            }

                            MaterialSymbol {
                                visible: (netDelegate.wifiNetwork?.isSecure || netDelegate.wifiNetwork?.active || netDelegate.isConnecting) ?? false
                                text: netDelegate.wifiNetwork?.active ? "check_circle" : (netDelegate.isConnecting ? "sync" : "lock")
                                fill: netDelegate.wifiNetwork?.active ? 1 : 0
                                iconSize: 15
                                color: netDelegate.wifiNetwork?.active ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                            }
                        }

                        // Inline password prompt
                        FocusScope {
                            id: passwordPrompt
                            visible: netDelegate.isAskingPwd
                            Layout.fillWidth: true
                            implicitHeight: pwdCol.implicitHeight

                            property int pwdFocusIndex: 0   // 0: input, 1: eye, 2: cancel, 3: connect
                            property bool showPassword: false

                            function submitPassword() {
                                if (passwordInput.text.length === 0) return;
                                Network.changePassword(netDelegate.wifiNetwork, passwordInput.text);
                                root.forceActiveFocus();
                            }

                            function cancelPassword() {
                                if (netDelegate.wifiNetwork) netDelegate.wifiNetwork.askingPassword = false;
                                passwordInput.text = "";
                                root.forceActiveFocus();
                            }

                            function moveFocus(next) {
                                pwdFocusIndex = next;
                                if (next === 0) passwordInput.forceActiveFocus();
                                else passwordPrompt.forceActiveFocus();
                            }

                            Keys.onPressed: (event) => {
                                if (event.key === Qt.Key_Escape) {
                                    event.accepted = true;
                                    passwordPrompt.cancelPassword();
                                } else if (event.key === Qt.Key_Tab) {
                                    event.accepted = true;
                                    passwordPrompt.moveFocus((passwordPrompt.pwdFocusIndex + 1) % 4);
                                } else if (event.key === Qt.Key_Backtab) {
                                    event.accepted = true;
                                    passwordPrompt.moveFocus((passwordPrompt.pwdFocusIndex + 3) % 4);
                                } else if (passwordPrompt.pwdFocusIndex !== 0) {
                                    if (event.key === Qt.Key_Left || event.key === Qt.Key_H) {
                                        event.accepted = true;
                                        passwordPrompt.moveFocus(Math.max(0, passwordPrompt.pwdFocusIndex - 1));
                                    } else if (event.key === Qt.Key_Right || event.key === Qt.Key_L) {
                                        event.accepted = true;
                                        passwordPrompt.moveFocus(Math.min(3, passwordPrompt.pwdFocusIndex + 1));
                                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                                        event.accepted = true;
                                        if (passwordPrompt.pwdFocusIndex === 1) passwordPrompt.showPassword = !passwordPrompt.showPassword;
                                        else if (passwordPrompt.pwdFocusIndex === 2) passwordPrompt.cancelPassword();
                                        else if (passwordPrompt.pwdFocusIndex === 3) passwordPrompt.submitPassword();
                                    }
                                }
                            }

                            ColumnLayout {
                                id: pwdCol
                                anchors.fill: parent
                                spacing: 6

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 30
                                    radius: 8
                                    color: ColorUtils.transparentize(Appearance.colors.colLayer1, 0.2)
                                    border.width: 1
                                    border.color: passwordInput.activeFocus
                                        ? Appearance.colors.colPrimary
                                        : ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.75)

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 4
                                        spacing: 4

                                        Item {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true

                                            StyledText {
                                                anchors.fill: parent
                                                verticalAlignment: Text.AlignVCenter
                                                text: Translation.tr("Enter password...")
                                                color: Appearance.colors.colSubtext
                                                font.pixelSize: Appearance.font.pixelSize.smaller
                                                visible: passwordInput.text.length === 0 && !passwordInput.inputMethodComposing
                                            }

                                            StyledTextInput {
                                                id: passwordInput
                                                anchors.fill: parent
                                                verticalAlignment: TextInput.AlignVCenter
                                                font.pixelSize: Appearance.font.pixelSize.smaller
                                                color: Appearance.colors.colOnLayer0
                                                echoMode: passwordPrompt.showPassword ? TextInput.Normal : TextInput.Password
                                                inputMethodHints: Qt.ImhSensitiveData
                                                selectByMouse: true
                                                clip: true

                                                onActiveFocusChanged: if (activeFocus) passwordPrompt.pwdFocusIndex = 0
                                                onAccepted: passwordPrompt.submitPassword()

                                                Keys.onPressed: (event) => {
                                                    if (event.key === Qt.Key_Escape) {
                                                        event.accepted = true;
                                                        passwordPrompt.cancelPassword();
                                                    } else if (event.key === Qt.Key_Tab) {
                                                        event.accepted = true;
                                                        passwordPrompt.moveFocus(1);
                                                    } else if (event.key === Qt.Key_Backtab) {
                                                        event.accepted = true;
                                                        passwordPrompt.moveFocus(3);
                                                    }
                                                }
                                            }
                                        }

                                        Rectangle {
                                            id: eyeBtn
                                            implicitWidth: 22
                                            implicitHeight: 22
                                            radius: 11
                                            readonly property bool isFocused: !passwordInput.activeFocus && passwordPrompt.pwdFocusIndex === 1
                                            color: isFocused ? Appearance.colors.colPrimary : "transparent"

                                            MaterialSymbol {
                                                anchors.centerIn: parent
                                                text: passwordPrompt.showPassword ? "visibility_off" : "visibility"
                                                iconSize: 15
                                                color: eyeBtn.isFocused ? Appearance.colors.colOnPrimary : Appearance.colors.colSubtext
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    passwordPrompt.showPassword = !passwordPrompt.showPassword;
                                                    passwordInput.forceActiveFocus();
                                                }
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Item { Layout.fillWidth: true }

                                    PillBtn {
                                        label: Translation.tr("Cancel")
                                        focused: !passwordInput.activeFocus && passwordPrompt.pwdFocusIndex === 2
                                        onClicked: passwordPrompt.cancelPassword()
                                    }

                                    PillBtn {
                                        label: Translation.tr("Connect")
                                        focused: !passwordInput.activeFocus && passwordPrompt.pwdFocusIndex === 3
                                        primary: true
                                        enabledLook: passwordInput.text.length > 0
                                        onClicked: passwordPrompt.submitPassword()
                                    }
                                }
                            }
                        }

                        // Inline active network actions (Disconnect / Forget / Portal)
                        RowLayout {
                            visible: netDelegate.isExpandedActions
                            Layout.fillWidth: true
                            spacing: 6
                            Item { Layout.fillWidth: true }

                            Repeater {
                                model: root.activeActionList(netDelegate.wifiNetwork)
                                delegate: PillBtn {
                                    id: actionBtn
                                    required property var modelData
                                    required property int index

                                    label: modelData.label
                                    danger: modelData.danger
                                    focused: netDelegate.isExpandedActions && root.actionButtonIndex === actionBtn.index
                                    onClicked: root.executeActiveAction(netDelegate.wifiNetwork, actionBtn.modelData.id)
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
            text: root.anyAskingPassword
                ? Translation.tr("Enter Connect  •  Tab Switch  •  Esc Cancel")
                : Translation.tr("↑↓ Select  •  Enter Connect  •  P Password  •  T On/Off  •  Esc Back")
            font.pixelSize: Appearance.font.pixelSize.smallest - 1
            color: Appearance.colors.colSubtext
            opacity: 0.7
            elide: Text.ElideRight
        }
    }
}

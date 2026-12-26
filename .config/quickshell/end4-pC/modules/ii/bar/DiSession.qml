import QtQuick
import QtQuick.Layouts
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Dynamic Island Session Menu: compact Lock / Sleep / Reboot / Shutdown action strip
 * supporting both mouse interaction and keyboard navigation (Arrows, HJKL, Tab, Enter, Esc).
 */
FocusScope {
    id: diSessionRoot

    // =========================================================================
    // Properties & Action Model
    // =========================================================================
    required property Item di

    anchors.fill: parent
    focus: true

    property int focusedIndex: 0

    readonly property var actions: [
        { icon: "lock",               label: Translation.tr("Lock"),     action: () => Session.lock() },
        { icon: "dark_mode",          label: Translation.tr("Sleep"),    action: () => Session.suspend() },
        { icon: "restart_alt",        label: Translation.tr("Reboot"),   action: () => Session.reboot() },
        { icon: "power_settings_new", label: Translation.tr("Shutdown"), action: () => Session.poweroff() }
    ]

    // =========================================================================
    // Helper Functions
    // =========================================================================
    function confirmCurrent() {
        diSessionRoot.actions[diSessionRoot.focusedIndex].action();
        GlobalStates.diSessionOpen = false;
    }

    function close() {
        GlobalStates.diSessionOpen = false;
    }

    // =========================================================================
    // Focus & Lifecycle Management
    // =========================================================================
    onVisibleChanged: {
        if (visible) diSessionRoot.forceActiveFocus();
    }

    Component.onCompleted: {
        if (diSessionRoot.visible) diSessionRoot.forceActiveFocus();
    }

    Connections {
        target: diSessionRoot.Window.window
        function onActiveChanged() {
            if (diSessionRoot.Window.active && GlobalStates.diSessionOpen) {
                diSessionRoot.forceActiveFocus();
            }
        }
    }

    Connections {
        target: GlobalStates
        function onDiSessionOpenChanged() {
            if (GlobalStates.diSessionOpen) {
                diSessionRoot.focusedIndex = 0;
                Qt.callLater(() => diSessionRoot.forceActiveFocus());
            }
        }
    }

    // =========================================================================
    // Keyboard Navigation
    // =========================================================================
    Keys.onPressed: (event) => {
        switch (event.key) {
            case Qt.Key_Left:
            case Qt.Key_Up:
            case Qt.Key_Backtab:
            case Qt.Key_H:
                event.accepted = true;
                diSessionRoot.focusedIndex = (diSessionRoot.focusedIndex - 1 + diSessionRoot.actions.length) % diSessionRoot.actions.length;
                break;
            case Qt.Key_Right:
            case Qt.Key_Down:
            case Qt.Key_Tab:
            case Qt.Key_L:
                event.accepted = true;
                diSessionRoot.focusedIndex = (diSessionRoot.focusedIndex + 1) % diSessionRoot.actions.length;
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                event.accepted = true;
                diSessionRoot.confirmCurrent();
                break;
            case Qt.Key_Escape:
                event.accepted = true;
                diSessionRoot.close();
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
            model: diSessionRoot.actions
            delegate: Item {
                id: actionDelegate
                required property var modelData
                required property int index

                readonly property bool isFocused: diSessionRoot.focusedIndex === actionDelegate.index

                implicitWidth: 34
                implicitHeight: 34

                MaterialShapeWrappedMaterialSymbol {
                    anchors.fill: parent
                    wrappedShape: MaterialShape.Shape.Cookie12Sided
                    text: actionDelegate.modelData.icon
                    iconSize: 18
                    fill: actionDelegate.isFocused ? 1 : 0
                    padding: 4
                    color: actionDelegate.isFocused ? Appearance.colors.colPrimary : Appearance.colors.colLayer1
                    colSymbol: actionDelegate.isFocused ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1

                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on colSymbol { ColorAnimation { duration: 150 } }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: diSessionRoot.focusedIndex = actionDelegate.index
                    onClicked: {
                        diSessionRoot.focusedIndex = actionDelegate.index;
                        diSessionRoot.confirmCurrent();
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Dynamic Island Notification Pill: shows the latest popup notification
 * (app icon, summary, body, hover-revealed reply button / timestamp) and
 * switches seamlessly into an inline text-reply composer when `GlobalStates.diReplying`
 * is active.
 */
FocusScope {
    id: diNotifsRoot

    // =========================================================================
    // Properties & Active Notification Resolution
    // =========================================================================
    required property Item di

    anchors.fill: parent
    focus: true

    readonly property var notif: diNotifsRoot.di.latestNotification
    property var replyingNotif: null
    readonly property var activeNotif: GlobalStates.diReplying ? (replyingNotif ?? notif) : notif
    readonly property Item activeLeftIcon: (activeNotif?.appIcon ?? "") !== "" ? notifIcon : notifMaterialIcon

    // =========================================================================
    // Inline Reply Helpers
    // =========================================================================

    function ensureReplyTarget() {
        if (!replyingNotif) {
            const candidate = notif
                ?? (Notifications.popupList.length > 0
                    ? Notifications.popupList[Notifications.popupList.length - 1]
                    : (Notifications.list.length > 0 ? Notifications.list[Notifications.list.length - 1] : null));
            if (candidate) {
                replyingNotif = candidate;
                Notifications.cancelTimeout(candidate.notificationId);
            }
        }
        Qt.callLater(() => replyInput.forceActiveFocus());
    }

    function startReply() {
        if (!activeNotif) return;
        replyingNotif = activeNotif;
        Notifications.cancelTimeout(replyingNotif.notificationId);
        GlobalStates.diReplying = true;
        replyInput.text = "";
        Qt.callLater(() => replyInput.forceActiveFocus());
    }

    function submitReply() {
        const text = replyInput.text.trim();
        const target = replyingNotif ?? activeNotif ?? notif;
        if (text.length > 0 && target) {
            Notifications.sendReply(target.notificationId, text);
        }
        cancelReply();
    }

    function cancelReply() {
        GlobalStates.diReplying = false;
        replyingNotif = null;
        replyInput.text = "";
    }

    // =========================================================================
    // Lifecycle, Connections & Input Handling
    // =========================================================================
    Component.onCompleted: {
        if (GlobalStates.diReplying) {
            diNotifsRoot.ensureReplyTarget();
        }
    }

    Connections {
        target: GlobalStates
        function onDiReplyingChanged() {
            if (GlobalStates.diReplying) {
                diNotifsRoot.ensureReplyTarget();
            } else {
                replyingNotif = null;
                replyInput.text = "";
            }
        }
    }

    Keys.onPressed: (event) => {
        if (GlobalStates.diReplying) return;

        if (event.key === Qt.Key_R) {
            event.accepted = true;
            diNotifsRoot.startReply();
        } else if (event.key === Qt.Key_C && notif) {
            event.accepted = true;
            Notifications.discardNotification(notif.notificationId);
        } else if (event.key === Qt.Key_D) {
            event.accepted = true;
            Notifications.silent = !Notifications.silent;
            if (Notifications.silent) Notifications.timeoutAll();
        }
    }

    HoverHandler {
        id: notifHover
        // Pause auto-dismiss while the pointer is resting over the notification pill
        onHoveredChanged: {
            if (hovered && notif) {
                Notifications.cancelTimeout(notif.notificationId);
            }
        }
    }

    // =========================================================================
    // Left App Icon (Image when available, shaped fallback otherwise)
    // =========================================================================
    Image {
        id: notifIcon
        width: 20
        height: 20
        anchors {
            left: parent.left
            leftMargin: diNotifsRoot.di.isMaterial ? 4 : 10
            verticalCenter: parent.verticalCenter
        }
        source: SystemAppearance.iconPath(activeNotif?.appIcon ?? "", "notification-symbolic")
        visible: (activeNotif?.appIcon ?? "") !== ""
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }

    MaterialShapeWrappedMaterialSymbol {
        id: notifMaterialIcon
        anchors {
            left: parent.left
            leftMargin: diNotifsRoot.di.isMaterial ? 0 : 4
            verticalCenter: parent.verticalCenter
        }
        wrappedShape: MaterialShape.Shape.Cookie12Sided
        color: Appearance.colors.colPrimary
        colSymbol: Appearance.colors.colOnPrimary
        text: "notifications"
        iconSize: diNotifsRoot.di.isMaterial ? 20 : 14
        fill: 1
        padding: 4
        visible: (activeNotif?.appIcon ?? "") === ""
    }

    // =========================================================================
    // Normal Notification Display Mode
    // =========================================================================
    Item {
        id: normalModeContainer
        anchors {
            left: diNotifsRoot.activeLeftIcon.right
            leftMargin: diNotifsRoot.di.isMaterial ? 10 : 8
            right: parent.right
            rightMargin: 8
            top: parent.top
            bottom: parent.bottom
        }
        visible: !GlobalStates.diReplying

        ColumnLayout {
            id: notifTextColumn
            anchors {
                left: parent.left
                right: actionRow.left
                rightMargin: 6
                verticalCenter: parent.verticalCenter
            }
            spacing: diNotifsRoot.di.isMaterial ? -2 : -4

            StyledText {
                Layout.fillWidth: true
                text: (notif?.summary ?? "").replace(/\n/g, " ")
                font.pixelSize: Appearance.font.pixelSize.smaller
                font.weight: Font.DemiBold
                color: Appearance.colors.colOnLayer0
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
                maximumLineCount: 1
            }

            StyledText {
                Layout.fillWidth: true
                text: (notif?.body ?? "").replace(/\n/g, " ")
                font.pixelSize: Appearance.font.pixelSize.smallest
                color: Appearance.colors.colOnLayer0
                opacity: 0.7
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
                maximumLineCount: 1
            }
        }

        // Clicking the notification text opens inline reply directly
        MouseArea {
            anchors.fill: notifTextColumn
            cursorShape: Qt.PointingHandCursor
            hoverEnabled: true
            onClicked: diNotifsRoot.startReply()
        }

        RowLayout {
            id: actionRow
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            spacing: 4

            Rectangle {
                id: replyBtn
                implicitWidth: 22
                implicitHeight: 22
                radius: 11
                color: replyBtnArea.containsMouse
                    ? Appearance.colors.colPrimary
                    : ColorUtils.transparentize(Appearance.colors.colLayer1, 0.4)
                visible: notifHover.hovered || (notif?.hasInlineReply ?? false)

                Behavior on color { ColorAnimation { duration: 150 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "reply"
                    iconSize: 14
                    color: replyBtnArea.containsMouse ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer0
                }

                MouseArea {
                    id: replyBtnArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: diNotifsRoot.startReply()
                }
            }

            StyledText {
                id: nowLabel
                text: DateTime.time
                font.pixelSize: Appearance.font.pixelSize.small - 2
                color: Appearance.colors.colOnLayer0
                opacity: 0.8
                visible: !replyBtn.visible || !notifHover.hovered
            }
        }
    }

    // =========================================================================
    // Inline Reply Composer Mode
    // =========================================================================
    Item {
        id: replyModeContainer
        anchors {
            left: diNotifsRoot.activeLeftIcon.right
            leftMargin: diNotifsRoot.di.isMaterial ? 10 : 8
            right: parent.right
            rightMargin: 8
            top: parent.top
            bottom: parent.bottom
        }
        visible: GlobalStates.diReplying

        RowLayout {
            anchors.fill: parent
            spacing: 6

            // Input field container
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 24
                Layout.alignment: Qt.AlignVCenter
                radius: 12
                color: ColorUtils.transparentize(Appearance.colors.colLayer1, 0.3)
                border.width: 1
                border.color: replyInput.activeFocus
                    ? Appearance.colors.colPrimary
                    : ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.8)

                Behavior on border.color { ColorAnimation { duration: 150 } }

                Item {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8

                    StyledText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: activeNotif?.inlineReplyPlaceholder
                            || Translation.tr("Reply to %1...").arg(activeNotif?.summary || activeNotif?.appName || "message")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        elide: Text.ElideRight
                        visible: replyInput.text.length === 0 && !replyInput.inputMethodComposing
                    }

                    StyledTextInput {
                        id: replyInput
                        anchors.fill: parent
                        verticalAlignment: TextInput.AlignVCenter
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Appearance.colors.colOnLayer0
                        selectByMouse: true
                        clip: true

                        Connections {
                            target: replyInput.Window.window
                            function onActiveChanged() {
                                if (replyInput.Window.active && GlobalStates.diReplying) {
                                    replyInput.forceActiveFocus();
                                }
                            }
                        }

                        Keys.onPressed: (event) => {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                event.accepted = true;
                                diNotifsRoot.submitReply();
                            } else if (event.key === Qt.Key_Escape) {
                                event.accepted = true;
                                diNotifsRoot.cancelReply();
                            }
                        }
                    }
                }
            }

            // Send button
            Rectangle {
                id: sendBtn
                Layout.preferredWidth: 24
                Layout.preferredHeight: 24
                Layout.alignment: Qt.AlignVCenter
                radius: 12

                readonly property bool canSend: replyInput.text.trim().length > 0

                color: canSend
                    ? (sendMouseArea.containsMouse ? Appearance.colors.colPrimaryHover : Appearance.colors.colPrimary)
                    : ColorUtils.transparentize(Appearance.colors.colLayer1, 0.5)

                Behavior on color { ColorAnimation { duration: 150 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "send"
                    iconSize: 14
                    color: sendBtn.canSend ? Appearance.colors.colOnPrimary : Appearance.colors.colSubtext
                }

                MouseArea {
                    id: sendMouseArea
                    anchors.fill: parent
                    cursorShape: sendBtn.canSend ? Qt.PointingHandCursor : Qt.ArrowCursor
                    hoverEnabled: true
                    onClicked: {
                        if (sendBtn.canSend) diNotifsRoot.submitReply();
                    }
                }
            }

            // Cancel button
            Rectangle {
                id: cancelBtn
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                Layout.alignment: Qt.AlignVCenter
                radius: 11
                color: cancelMouseArea.containsMouse
                    ? ColorUtils.transparentize(Appearance.colors.colError, 0.8)
                    : "transparent"

                Behavior on color { ColorAnimation { duration: 150 } }

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "close"
                    iconSize: 14
                    color: cancelMouseArea.containsMouse ? Appearance.colors.colError : Appearance.colors.colSubtext
                }

                MouseArea {
                    id: cancelMouseArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: diNotifsRoot.cancelReply()
                }
            }
        }
    }
}

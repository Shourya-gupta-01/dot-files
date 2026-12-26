pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions
import qs
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

/**
 * Provides extra features not in Quickshell.Services.Notifications:
 *  - Persistent storage
 *  - Popup notifications with configurable timeout
 *  - Notification groups by app
 *  - Inline reply dispatch (native freedesktop protocol + Beeper/D-Bus helper script)
 */
Singleton {
    id: root

    // =========================================================================
    // Inline Models & Timer Components
    // =========================================================================
    component Notif: QtObject {
        id: wrapper
        required property int notificationId // Avoids colliding with QtObject's built-in `id`
        property Notification notification
        property list<var> actions: notification?.actions.map((action) => ({
            "identifier": action.identifier,
            "text": action.text,
        })) ?? []
        property bool popup: false
        property bool isTransient: notification?.hints.transient ?? false
        property string appIcon: notification?.appIcon ?? ""
        property string appName: notification?.appName ?? ""
        property string body: notification?.body ?? ""
        property string image: notification?.image ?? ""
        property string summary: notification?.summary ?? ""
        property double time
        property string urgency: notification?.urgency.toString() ?? "normal"
        property Timer timer
        property bool hasInlineReply: notification?.hasInlineReply ?? false
        property string inlineReplyPlaceholder: notification?.inlineReplyPlaceholder ?? ""

        onNotificationChanged: {
            if (notification === null) {
                root.discardNotification(notificationId);
            }
        }
    }

    component NotifTimer: Timer {
        required property int notificationId
        interval: Config?.options.notifications.timeout ?? 5000
        running: true

        onTriggered: () => {
            const index = root.list.findIndex((notif) => notif.notificationId === notificationId);
            // Already dismissed or discarded while the timer was running
            if (index === -1) {
                destroy();
                return;
            }
            const notifObject = root.list[index];
            print("[Notifications] Notification timer triggered for ID: " + notificationId + ", transient: " + notifObject?.isTransient);
            if (notifObject.isTransient) root.discardNotification(notificationId);
            else root.timeoutNotification(notificationId);
            destroy();
        }
    }

    Component { id: notifComponent; Notif {} }
    Component { id: notifTimerComponent; NotifTimer {} }

    // =========================================================================
    // State, Grouping & Signals
    // =========================================================================
    property bool silent: false
    property int unread: 0
    property var filePath: Directories.notificationsPath
    property list<Notif> list: []
    property var popupList: list.filter((notif) => notif.popup)
    property bool popupInhibited: (GlobalStates?.sidebarRightOpen ?? false)
        || (GlobalStates?.diQuickTogglesOpen ?? false)
        || silent
    property var latestTimeForApp: ({})

    property var groupsByAppName: groupsForList(root.list)
    property var popupGroupsByAppName: groupsForList(root.popupList)
    property list<string> appNameList: appNameListForGroups(root.groupsByAppName)
    property list<string> popupAppNameList: appNameListForGroups(root.popupGroupsByAppName)

    // Quickshell's notification IDs start at 1 on each run, while saved notifications
    // can already contain higher IDs; `idOffset` prevents ID collisions on reload.
    property int idOffset

    signal initDone()
    signal notify(notification: var)
    signal discard(id: int)
    signal discardAll()
    signal timeout(id: var)

    onListChanged: {
        // Track newest notification timestamp per app
        root.list.forEach((notif) => {
            if (!root.latestTimeForApp[notif.appName] || notif.time > root.latestTimeForApp[notif.appName]) {
                root.latestTimeForApp[notif.appName] = Math.max(root.latestTimeForApp[notif.appName] || 0, notif.time);
            }
        });
        // Prune apps with no remaining notifications
        Object.keys(root.latestTimeForApp).forEach((appName) => {
            if (!root.list.some((notif) => notif.appName === appName)) {
                delete root.latestTimeForApp[appName];
            }
        });
    }

    // =========================================================================
    // Serialization & Grouping Helpers
    // =========================================================================
    function notifToJSON(notif) {
        return {
            "notificationId": notif.notificationId,
            "actions": notif.actions,
            "appIcon": notif.appIcon,
            "appName": notif.appName,
            "body": notif.body,
            "image": notif.image,
            "summary": notif.summary,
            "time": notif.time,
            "urgency": notif.urgency,
            "hasInlineReply": notif.hasInlineReply,
            "inlineReplyPlaceholder": notif.inlineReplyPlaceholder,
        };
    }

    function notifToString(notif) {
        return JSON.stringify(notifToJSON(notif), null, 2);
    }

    function stringifyList(list) {
        return JSON.stringify(list.map((notif) => notifToJSON(notif)), null, 2);
    }

    function appNameListForGroups(groups) {
        return Object.keys(groups).sort((a, b) => groups[b].time - groups[a].time);
    }

    function groupsForList(list) {
        const groups = {};
        list.forEach((notif) => {
            if (!groups[notif.appName]) {
                groups[notif.appName] = {
                    appName: notif.appName,
                    appIcon: notif.appIcon,
                    notifications: [],
                    time: 0
                };
            }
            groups[notif.appName].notifications.push(notif);
            groups[notif.appName].time = latestTimeForApp[notif.appName] || notif.time;
        });
        return groups;
    }

    // =========================================================================
    // Notification Server
    // =========================================================================
    NotificationServer {
        id: notifServer
        actionsSupported: true
        inlineReplySupported: true
        bodyHyperlinksSupported: true
        bodyImagesSupported: true
        bodyMarkupSupported: true
        bodySupported: true
        imageSupported: true
        keepOnReload: false
        persistenceSupported: true

        onNotification: (notification) => {
            notification.tracked = true;
            const newNotifObject = notifComponent.createObject(root, {
                "notificationId": notification.id + root.idOffset,
                "notification": notification,
                "time": Date.now(),
            });
            root.list = [...root.list, newNotifObject];

            if (!root.popupInhibited) {
                newNotifObject.popup = true;
                if (notification.expireTimeout != 0) {
                    const configuredTimeout = Config?.options.notifications.timeout ?? 5000;
                    newNotifObject.timer = notifTimerComponent.createObject(root, {
                        "notificationId": newNotifObject.notificationId,
                        "interval": (notification.expireTimeout <= 0 || notification.expireTimeout > configuredTimeout)
                            ? configuredTimeout
                            : notification.expireTimeout,
                    });
                }
                root.unread++;
            }
            root.notify(newNotifObject);
            notifFileView.setText(stringifyList(root.list));
        }
    }

    // =========================================================================
    // Notification Actions & Inline Reply
    // =========================================================================
    function markAllRead() {
        root.unread = 0;
    }

    function discardNotification(id) {
        root.discardNotifications([id]);
    }

    function discardNotifications(ids) {
        console.log("[Notifications] Discarding notifications with IDs: " + ids.join(", "));
        const idSet = new Set(ids);
        // Assign a new array instead of splicing: on a list<> property, splice()
        // shifts the following elements one by one and emits listChanged for each,
        // re-running the grouping and every model bound to the list each time.
        const remaining = root.list.filter((notif) => !idSet.has(notif.notificationId));
        if (remaining.length !== root.list.length) {
            root.list = remaining;
            notifFileView.setText(stringifyList(root.list));
        }
        notifServer.trackedNotifications.values
            .filter((notif) => idSet.has(notif.id + root.idOffset))
            .forEach((notif) => notif.dismiss());
        ids.forEach((id) => root.discard(id));
    }

    function discardAllNotifications() {
        root.list = [];
        triggerListChange();
        notifFileView.setText(stringifyList(root.list));
        notifServer.trackedNotifications.values.forEach((notif) => notif.dismiss());
        root.discardAll();
    }

    function cancelTimeout(id) {
        const index = root.list.findIndex((notif) => notif.notificationId === id);
        if (root.list[index] != null && root.list[index].timer != null) {
            root.list[index].timer.stop();
        }
    }

    function timeoutNotification(id) {
        const index = root.list.findIndex((notif) => notif.notificationId === id);
        if (root.list[index] != null) {
            root.list[index].popup = false;
        }
        root.timeout(id);
    }

    function timeoutAll() {
        root.popupList.forEach((notif) => root.timeout(notif.notificationId));
        root.popupList.forEach((notif) => { notif.popup = false; });
    }

    function attemptInvokeAction(id, notifIdentifier) {
        console.log("[Notifications] Attempting to invoke action with identifier: " + notifIdentifier + " for notification ID: " + id);
        const notifServerIndex = notifServer.trackedNotifications.values.findIndex((notif) => notif.id + root.idOffset === id);
        console.log("Notification server index: " + notifServerIndex);
        if (notifServerIndex !== -1) {
            const notifServerNotif = notifServer.trackedNotifications.values[notifServerIndex];
            const action = notifServerNotif.actions.find((action) => action.identifier === notifIdentifier);
            if (action) {
                action.invoke();
            } else {
                console.warn("[Notifications] Action not found:", notifIdentifier);
            }
        } else {
            console.log("Notification not found in server: " + id);
        }
        root.discardNotification(id);
    }

    Process {
        id: replyScriptProc
        stdout: StdioCollector {
            onStreamFinished: console.log("[Notifications] reply script stdout:", text.trim())
        }
        stderr: StdioCollector {
            onStreamFinished: console.warn("[Notifications] reply script stderr:", text.trim())
        }
    }

    function sendReply(id, replyText) {
        console.log("[Notifications] Sending inline reply for ID: " + id + ", text: " + replyText);
        const notifServerIndex = notifServer.trackedNotifications.values.findIndex((notif) => notif.id + root.idOffset === id);
        const notifObject = root.list.find((notif) => notif.notificationId === id);

        let appName = notifObject?.appName ?? "";
        let summary = notifObject?.summary ?? "";
        let body = notifObject?.body ?? "";
        let serverNotifId = id;

        if (notifServerIndex !== -1) {
            const notifServerNotif = notifServer.trackedNotifications.values[notifServerIndex];
            serverNotifId = notifServerNotif.id;
            appName = appName || notifServerNotif.appName;
            summary = summary || notifServerNotif.summary;
            body = body || notifServerNotif.body;

            if (notifServerNotif.hasInlineReply) {
                notifServerNotif.sendInlineReply(replyText);
            } else {
                const replyAction = notifServerNotif.actions.find(a => a.identifier.toLowerCase().includes("reply"));
                if (replyAction) {
                    replyAction.invoke();
                }
            }
        }

        // Also run the Python helper to deliver replies to Beeper Desktop / D-Bus listeners
        replyScriptProc.command = [
            "python3",
            FileUtils.trimFileProtocol(`${Directories.scriptPath}/notifications/send_reply.py`),
            "--id", String(serverNotifId),
            "--app", appName,
            "--summary", summary,
            "--body", body,
            "--text", replyText
        ];
        replyScriptProc.running = false;
        replyScriptProc.running = true;

        root.discardNotification(id);
    }

    function triggerListChange() {
        root.list = root.list.slice(0);
    }

    function refresh() {
        notifFileView.reload();
    }

    // =========================================================================
    // Persistent Storage
    // =========================================================================
    Component.onCompleted: refresh()

    FileView {
        id: notifFileView
        path: Qt.resolvedUrl(filePath)
        onLoaded: {
            try {
                const fileContents = notifFileView.text();
                root.list = JSON.parse(fileContents).map((notif) => {
                    return notifComponent.createObject(root, {
                        "notificationId": notif.notificationId,
                        "actions": [], // Actions are meaningless once the original server/sender is gone
                        "appIcon": notif.appIcon,
                        "appName": notif.appName,
                        "body": notif.body,
                        "image": notif.image,
                        "summary": notif.summary,
                        "time": notif.time,
                        "urgency": notif.urgency,
                        "hasInlineReply": notif.hasInlineReply ?? false,
                        "inlineReplyPlaceholder": notif.inlineReplyPlaceholder ?? "",
                    });
                });

                let maxId = 0;
                root.list.forEach((notif) => {
                    maxId = Math.max(maxId, notif.notificationId);
                });

                root.idOffset = maxId;
                root.initDone();
            } catch (e) {
                console.error("[Notifications] Failed to parse notifications file, resetting:", e);
                root.list = [];
                notifFileView.setText(stringifyList(root.list));
                root.idOffset = 0;
                root.initDone();
            }
        }
        onLoadFailed: (error) => {
            if (error == FileViewError.FileNotFound) {
                console.log("[Notifications] File not found, creating new file.");
                root.list = [];
                notifFileView.setText(stringifyList(root.list));
            } else {
                console.log("[Notifications] Error loading file: " + error);
            }
        }
    }
}

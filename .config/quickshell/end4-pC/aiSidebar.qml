//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
//@ pragma Env QT_LOGGING_RULES=qt.text.font.db.info=false

import "modules/common"
import "services"
import "modules/ii/sidebarLeft"
import QtQuick
import Quickshell

/**
 * Standalone entry point for the Left AI Sidebar when launched independently
 * alongside Pinxie (`qs -p ~/.config/quickshell/end4-pC/aiSidebar.qml -d`).
 */
ShellRoot {
    id: root

    Component.onCompleted: {
        // Sync Material You theme tokens on startup
        MaterialThemeLoader.reapplyTheme();
    }

    LazyLoader {
        active: Config.ready
        component: SidebarLeft {}
    }
}

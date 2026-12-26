pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.modules.common
import qs.services

/**
 * Central reactive state store for shell panels, overlays, Dynamic Island modes,
 * frame hover tracking, and global compositor shortcuts.
 */
Singleton {
    id: root

    // =========================================================================
    // Signals
    // =========================================================================
    signal requestBluetoothDialog()
    signal centeredWallpaperThumpRequested()

    // =========================================================================
    // Bar & Dynamic Island State
    // =========================================================================
    property bool barOpen: true
    property bool barStyleEditorOpen: false
    property bool barCenterOnly: false
    property bool workspaceShowNumbers: false

    property bool diSessionOpen: false
    property bool diQuickTogglesOpen: false
    property bool diReplying: false
    property string diSubpanel: ""
    property var diNotificationCenterWindow: null

    readonly property bool dynamicIslandEnabled: Config.options.bar.layouts.leftLayout.includes("dynamicIsland")
        || Config.options.bar.layouts.middleLayout.includes("dynamicIsland")
        || Config.options.bar.layouts.rightLayout.includes("dynamicIsland")

    // =========================================================================
    // Sidebars, Popups & Overlays State
    // =========================================================================
    property bool sidebarLeftOpen: false
    property bool sidebarRightOpen: false
    property bool mediaControlsOpen: false
    property bool equalizerOpen: false
    property bool crosshairOpen: false
    property bool oskOpen: false
    property bool overlayOpen: false
    property bool overviewOpen: false
    property bool regionSelectorOpen: false
    property bool searchOpen: false
    property bool screenTranslatorOpen: false
    property bool sessionOpen: false
    property bool dropShelfOpen: false
    property real dropShelfX: 0
    property real dropShelfY: 0

    // OSD visibility & active indicator kind ("volume", "brightness", "gamma")
    property bool osdBrightnessOpen: false
    property bool osdVolumeOpen: false
    property string osdIndicatorType: "volume"

    // =========================================================================
    // Lock Screen, Super Key & Desktop State
    // =========================================================================
    property bool screenLocked: false
    property bool screenLockContainsCharacters: false
    property bool screenUnlockFailed: false
    property bool startupLockPending: true

    property bool superDown: false
    property bool superReleaseMightTrigger: true

    property bool desktopWidgetKeyboardFocus: false
    property bool desktopMenuOpen: false
    property var desktopMenuScreen: null
    property real desktopMenuX: 0
    property real desktopMenuY: 0

    property bool wallpaperSelectorOpen: false
    property string wallpaperSelectorTarget: "wallpaper"
    property list<real> visualizerPoints: []

    // =========================================================================
    // Settings, Dashboard & Frame Hover Tracking
    // =========================================================================
    property bool settingsOpen: false
    property var settingsTarget: null
    property Item currentPageInstance: null
    property int dashboardPage: 0
    property string dashboardGroup: ""
    property var frameHover: ({})

    // =========================================================================
    // Static Option Tables
    // =========================================================================

    // Shared by desktop (Background) and lock screen (LockSurface) scroll-to-cycle
    readonly property var centeredShapeOptions: [
        "Circle", "Square", "Slanted", "Arch", "Arrow", "SemiCircle", "Oval", "Pill",
        "Triangle", "Diamond", "ClamShell", "Pentagon", "Gem", "Sunny", "VerySunny",
        "Cookie4Sided", "Cookie6Sided", "Cookie7Sided", "Cookie9Sided", "Cookie12Sided",
        "Ghostish", "Clover4Leaf", "Clover8Leaf", "Burst", "SoftBurst", "Flower",
        "Puffy", "PuffyDiamond", "PixelCircle", "Bun", "Heart"
    ]

    readonly property var hotCornerOptions: [
        { displayName: Translation.tr("None"),               value: "none" },
        { displayName: Translation.tr("Left Sidebar"),       value: "sidebarLeftOpen" },
        { displayName: Translation.tr("Right Sidebar"),      value: "sidebarRightOpen" },
        { displayName: Translation.tr("Overview Launcher"),  value: "overviewOpen" },
        { displayName: Translation.tr("Wallpaper Selector"), value: "wallpaperSelectorOpen" },
        { displayName: Translation.tr("Media Controls"),     value: "mediaControlsOpen" },
        { displayName: Translation.tr("Overlay"),            value: "overlayOpen" },
        { displayName: Translation.tr("ScreenShot Region"),  value: "regionSelectorOpen" },
        { displayName: Translation.tr("Screen Translator"),  value: "screenTranslatorOpen" },
        { displayName: Translation.tr("On-screen Keyboard"), value: "oskOpen" },
        { displayName: Translation.tr("Session Menu"),       value: "sessionOpen" },
        { displayName: Translation.tr("Equalizer"),          value: "equalizerOpen" }
    ]

    // =========================================================================
    // Helper Functions
    // =========================================================================

    function openSettingsAt(pageId, label, section, subsection) {
        root.settingsOpen = true;
        Qt.callLater(() => {
            root.settingsTarget = {
                page: pageId,
                label: label ?? "",
                section: section ?? "",
                subsection: subsection ?? ""
            };
        });
    }

    function setFrameHover(screenName, side, hovered) {
        const key = `${screenName}:${side}`;
        if ((root.frameHover[key] ?? false) === hovered) return;
        const next = Object.assign({}, root.frameHover);
        next[key] = hovered;
        root.frameHover = next;
    }

    function isFrameHovered(screenName, side) {
        return root.frameHover[`${screenName}:${side}`] ?? false;
    }

    function cycleCenteredWallpaperShape(direction) {
        const opts = root.centeredShapeOptions;
        const idx = opts.indexOf(Config.options.background.centeredWallpaperShape);
        Config.options.background.centeredWallpaperShape = opts[(idx + direction + opts.length) % opts.length];
    }

    function toggleState(name) {
        if (!name || name === "none") return;
        root[name] = !root[name];
    }

    function refreshBar() {
        if (!root.barOpen) return;
        root.barOpen = false;
        barRefreshTimer.restart();
    }

    // =========================================================================
    // State Synchronization Handlers
    // =========================================================================

    onDiQuickTogglesOpenChanged: {
        GlobalStates.diSubpanel = "";
        if (GlobalStates.diQuickTogglesOpen) {
            GlobalStates.diSessionOpen = false;
            GlobalStates.diReplying = false;
            Notifications.timeoutAll();
            Notifications.markAllRead();
        }
    }

    onDiSessionOpenChanged: {
        if (GlobalStates.diSessionOpen) {
            GlobalStates.diQuickTogglesOpen = false;
            GlobalStates.diReplying = false;
        }
    }

    // Redirect legacy right-sidebar triggers into Dynamic Island Quick Toggles
    onSidebarRightOpenChanged: {
        if (GlobalStates.sidebarRightOpen) {
            GlobalStates.sidebarRightOpen = false;
            GlobalStates.diQuickTogglesOpen = true;
        }
    }

    // =========================================================================
    // Timers
    // =========================================================================

    Timer {
        interval: 3000
        running: true
        onTriggered: root.startupLockPending = false
    }

    Timer {
        id: barRefreshTimer
        interval: 200
        repeat: false
        onTriggered: root.barOpen = true
    }

    // =========================================================================
    // Global Shortcuts & IPC Handlers
    // =========================================================================

    CompositorGlobalShortcut {
        name: "workspaceNumber"
        description: "Hold to show workspace numbers, release to show icons"
        onPressed: { root.superDown = true }
        onReleased: { root.superDown = false }
    }

    CompositorGlobalShortcut {
        name: "centeredWallpaperToggle"
        description: "Toggles centered wallpaper"
        onPressed: {
            Config.options.background.centeredWallpaper = !Config.options.background.centeredWallpaper;
        }
    }

    IpcHandler {
        target: "background"
        function toggleCenteredWallpaper(): void {
            Config.options.background.centeredWallpaper = !Config.options.background.centeredWallpaper;
        }
    }
}

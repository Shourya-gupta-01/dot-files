-- =============================================================================
-- Hyprland General Settings, Gestures, Decorations & Animations
-- =============================================================================

-- =============================================================================
-- Fallback Monitor & Touchpad Gestures
-- =============================================================================
hl.monitor({
    output = "",
    mode = "1920x1080@120.00hz",
    position = "auto",
    scale = 1,
})

local gestures = {
    { fingers = 3, direction = "swipe",      action = "move" },
    { fingers = 3, direction = "pinch",      action = "fullscreen" },
    { fingers = 4, direction = "horizontal", action = "workspace" },
    {
        fingers = 4,
        direction = "up",
        action = function() hl.dispatch(hl.dsp.global("quickshell:overviewWorkspacesToggle")) end,
    },
    {
        fingers = 4,
        direction = "down",
        action = function() hl.dispatch(hl.dsp.global("quickshell:overviewWorkspacesToggle")) end,
    },
}

for _, gesture in ipairs(gestures) do
    hl.gesture(gesture)
end

-- =============================================================================
-- Core Behavior, Layout, Decoration & Input Configuration
-- =============================================================================
hl.config({
    gestures = {
        workspace_swipe_distance = 700,
        workspace_swipe_cancel_ratio = 0.2,
        workspace_swipe_min_speed_to_force = 5,
        workspace_swipe_direction_lock = true,
        workspace_swipe_direction_lock_threshold = 10,
        workspace_swipe_create_new = true,
    },

    general = {
        gaps_in = 4,
        gaps_out = 5,
        gaps_workspaces = 50,
        border_size = 1,
        col = {
            active_border = "rgba(0DB7D455)",
            inactive_border = "rgba(31313600)",
        },
        resize_on_border = true,
        no_focus_fallback = true,
        allow_tearing = true, -- Required for the `immediate` window rule to take effect
        snap = {
            enabled = true,
            window_gap = 4,
            monitor_gap = 5,
            respect_gaps = true,
        },
    },

    decoration = {
        rounding_power = 2.5, -- 2 = circular, higher = squircle
        rounding = 18,
        blur = {
            enabled = true,
            xray = true,
            special = false,
            new_optimizations = true,
            size = 10,
            passes = 3,
            brightness = 1,
            noise = 0.05,
            contrast = 0.89,
            vibrancy = 0.5,
            vibrancy_darkness = 0.5,
            popups = false,
            popups_ignorealpha = 0.6,
            input_methods = true,
            input_methods_ignorealpha = 0.8,
        },
        shadow = {
            enabled = true,
            range = 20,
            offset = { 0, 2 },
            render_power = 4,
            color = "rgba(00000020)",
        },
        dim_inactive = true,
        dim_strength = 0.05,
        dim_special = 0.2,
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
        smart_split = false,
        smart_resizing = false,
    },

    input = {
        kb_layout = "us",
        numlock_by_default = true,
        repeat_delay = 250,
        repeat_rate = 35,
        follow_mouse = 1,
        off_window_axis_events = 2,
        touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
            clickfinger_behavior = true,
            scroll_factor = 0.7,
        },
    },

    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        vrr = 0,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
        animate_manual_resizes = false,
        animate_mouse_windowdragging = false,
        enable_swallow = false,
        swallow_regex = "(foot|kitty|allacritty|Alacritty)",
        on_focus_under_fullscreen = 2,
        allow_session_lock_restore = true,
        session_lock_xray = true,
        initial_workspace_tracking = false,
        focus_on_activate = true,
    },

    binds = {
        scroll_event_delay = 0,
        hide_special_on_workspace_change = true,
    },

    cursor = {
        zoom_factor = 1,
        zoom_rigid = false,
        zoom_disable_aa = true,
        hotspot_padding = 1,
    },

    xwayland = {
        force_zero_scaling = true,
    },
})

-- =============================================================================
-- Bezier Curves & Animations
-- =============================================================================
local curves = {
    { "expressiveFastSpatial",    { { 0.42, 1.67 }, { 0.21, 0.90 } } },
    { "expressiveSlowSpatial",    { { 0.39, 1.29 }, { 0.35, 0.98 } } },
    { "expressiveDefaultSpatial", { { 0.38, 1.21 }, { 0.22, 1.00 } } },
    { "emphasizedDecel",          { { 0.05, 0.70 }, { 0.10, 1.00 } } },
    { "emphasizedAccel",          { { 0.30, 0.00 }, { 0.80, 0.15 } } },
    { "standardDecel",            { { 0.00, 0.00 }, { 0.00, 1.00 } } },
    { "menu_decel",               { { 0.10, 1.00 }, { 0.00, 1.00 } } },
    { "menu_accel",               { { 0.52, 0.03 }, { 0.72, 0.08 } } },
    { "stall",                    { { 1.00, -0.1 }, { 0.70, 0.85 } } },
}

for _, curve in ipairs(curves) do
    hl.curve(curve[1], { type = "bezier", points = curve[2] })
end

local animations = {
    -- Windows
    { leaf = "windowsIn",           enabled = true, speed = 3,   bezier = "emphasizedDecel", style = "popin 80%" },
    { leaf = "fadeIn",              enabled = true, speed = 3,   bezier = "emphasizedDecel" },
    { leaf = "windowsOut",          enabled = true, speed = 2,   bezier = "emphasizedDecel", style = "popin 90%" },
    { leaf = "fadeOut",             enabled = true, speed = 2,   bezier = "emphasizedDecel" },
    { leaf = "windowsMove",         enabled = true, speed = 3,   bezier = "emphasizedDecel", style = "slide" },
    { leaf = "border",              enabled = true, speed = 10,  bezier = "emphasizedDecel" },
    -- Layers & fades
    { leaf = "layersIn",            enabled = true, speed = 2.7, bezier = "emphasizedDecel", style = "popin 93%" },
    { leaf = "layersOut",           enabled = true, speed = 2.4, bezier = "menu_accel",      style = "popin 94%" },
    { leaf = "fadeLayersIn",        enabled = true, speed = 0.5, bezier = "menu_decel" },
    { leaf = "fadeLayersOut",       enabled = true, speed = 2.7, bezier = "stall" },
    -- Workspaces & zoom
    { leaf = "workspaces",          enabled = true, speed = 7,   bezier = "menu_decel",      style = "slide" },
    { leaf = "specialWorkspaceIn",  enabled = true, speed = 2.8, bezier = "emphasizedDecel", style = "slidevert" },
    { leaf = "specialWorkspaceOut", enabled = true, speed = 1.2, bezier = "emphasizedAccel", style = "slidevert" },
    { leaf = "zoomFactor",          enabled = true, speed = 3,   bezier = "standardDecel" },
}

for _, anim in ipairs(animations) do
    hl.animation(anim)
end

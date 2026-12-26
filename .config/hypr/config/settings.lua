-- =============================================================================
-- Pinxie Appearance, Input, Special Workspaces & Animations
-- =============================================================================

-- Read theme mode so light mode keeps windows opaque (avoids dark wallpaper bleed-through)
local lightMode = false
do
    local f = io.open(os.getenv("HOME") .. "/.config/cute/theme.json", "r")
    if f then
        lightMode = f:read("*a"):find('"mode"%s*:%s*"light"') ~= nil
        f:close()
    end
end
local winOpacity = lightMode and 1.0 or 0.9

-- =============================================================================
-- General, Decoration, Input & Misc
-- =============================================================================
hl.config({
    general = {
        border_size = 0,
        gaps_in = 4,
        gaps_out = 6,
        float_gaps = 6,
        resize_on_border = true,
        extend_border_grab_area = 30,
        snap = {
            enabled = true,
            window_gap = 12,
            monitor_gap = 12,
            respect_gaps = true,
        },
    },

    decoration = {
        rounding = 0,
        active_opacity = winOpacity,
        inactive_opacity = winOpacity,
        dim_special = 0.3,
        blur = {
            enabled = true,
            size = 6,
            passes = 2,
            new_optimizations = true,
            xray = true,
            special = true,
            ignore_opacity = false,
        },
        shadow = {
            enabled = false,
        },
    },

    input = {
        kb_layout = "us",
        accel_profile = "flat",
        touchpad = {
            natural_scroll = true,
            disable_while_typing = false,
        },
    },

    misc = {
        focus_on_activate = false,
        font_family = "JetBrains Mono",
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        vrr = 1,
        allow_session_lock_restore = true, -- Allows cute-lock to respawn if it ever crashes
    },
})

-- =============================================================================
-- Special Workspace Margins
-- =============================================================================
hl.workspace_rule({
    workspace = "s[true]",
    gaps_out = {
        top = 75,
        right = 225,
        bottom = 75,
        left = 225,
    },
})

-- =============================================================================
-- Bouncy Spring & Drip Animations
-- =============================================================================
-- Windows pop in with a spring bounce; closing fades fast into overview's
-- water-drip shader (~/.config/quickshell/overview/DripLayer.qml).
-- Note: hyprimate plugin was removed 2026-12-16 in favor of these native curves.
hl.curve("smooth", { type = "bezier", points = { { 0.22, 1.0 }, { 0.36, 1.0 } } })
hl.curve("pop",    { type = "spring", mass = 1, stiffness = 170, dampening = 13 }) -- Lower dampening = bouncier
hl.curve("nudge",  { type = "spring", mass = 1, stiffness = 210, dampening = 20 })
hl.curve("drip",   { type = "bezier", points = { { 0.3, 0.0 }, { 0.7, 0.6 } } })

local animations = {
    { leaf = "windowsIn",           enabled = true, speed = 4,   spring = "pop",    style = "popin 15%" },
    { leaf = "windowsOut",          enabled = true, speed = 1.4, bezier = "drip",   style = "popin 97%" },
    { leaf = "fadeIn",              enabled = true, speed = 4.5, bezier = "drip" },
    { leaf = "fadeOut",             enabled = true, speed = 1.4, bezier = "drip" },
    { leaf = "windowsMove",         enabled = true, speed = 4,   spring = "nudge" },
    { leaf = "layers",              enabled = true, speed = 3.5, bezier = "smooth", style = "fade" },
    { leaf = "fade",                enabled = true, speed = 3.5, bezier = "smooth" },
    { leaf = "workspaces",          enabled = true, speed = 4,   bezier = "smooth", style = "slide" },
    { leaf = "specialWorkspaceIn",  enabled = true, speed = 4,   bezier = "smooth", style = "slide bottom" },
    { leaf = "specialWorkspaceOut", enabled = true, speed = 4,   bezier = "smooth", style = "slide bottom" },
}

for _, anim in ipairs(animations) do
    hl.animation(anim)
end

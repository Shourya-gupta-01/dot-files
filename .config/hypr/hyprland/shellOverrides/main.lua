-- =============================================================================
-- Shell Appearance & Behavior Overrides
-- =============================================================================
-- Synced overrides applied on top of base Hyprland settings.

hl.config({
    decoration = {
        rounding = 22,
        active_opacity = 1,
        inactive_opacity = 0.9,
        blur = {
            enabled = true,
            size = 1,
            passes = 3,
        },
    },

    general = {
        border_size = 1,
        gaps_in = 2,
        gaps_out = 5,
        layout = "dwindle",
    },

    animations = {
        enabled = true,
    },

    input = {
        kb_layout = "us",
        numlock_by_default = true,
        repeat_delay = 250,
        repeat_rate = 35,
        follow_mouse = 1,
        touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
            clickfinger_behavior = false,
            scroll_factor = 1.1,
        },
    },

    misc = {
        focus_on_activate = false,
    },
    binds = {
        workspace_back_and_forth = false,
    },
    dwindle = {
        smart_split = false,
    },
})

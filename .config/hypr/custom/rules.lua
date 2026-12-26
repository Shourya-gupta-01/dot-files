-- =============================================================================
-- Custom Window & Layer Rules
-- =============================================================================

-- Re-enable blur for kitty terminal (translucent glass background)
hl.window_rule({ match = { class = "^(kitty)$" }, no_blur = false })

-- Floating audio visualizer bar pinned at bottom-center
local visualizer_match = { title = "^(audio-visualizer)$" }
hl.window_rule({ match = visualizer_match, float = true })
hl.window_rule({ match = visualizer_match, size = { "640", "150" } })
hl.window_rule({ match = visualizer_match, move = { "(monitor_w*0.5-320)", "(monitor_h-180)" } })
hl.window_rule({ match = visualizer_match, pin = true })
hl.window_rule({ match = visualizer_match, no_blur = false })
hl.window_rule({ match = visualizer_match, no_shadow = true })

-- Google Meet screen-sharing notification bar: float without stealing focus
local meet_bar_match = { class = "^(google-chrome)$", title = "^.* is sharing your screen.$" }
hl.window_rule({ match = meet_bar_match, float = true })
hl.window_rule({ match = meet_bar_match, pin = true })
hl.window_rule({ match = meet_bar_match, size = { "300", "50" } })
hl.window_rule({ match = meet_bar_match, move = { "(monitor_w*0.5-150)", "(monitor_h-80)" } })
hl.window_rule({ match = meet_bar_match, no_focus = true })

-- Detached Left Sidebar / AI Assistant window (SUPER + A)
local sidebar_match = { title = "^(illogical-impulse Sidebar)$" }
hl.window_rule({ match = sidebar_match, float = true })
hl.window_rule({ match = sidebar_match, center = true })
hl.window_rule({ match = sidebar_match, size = { "800", "650" } })

-- Floating Beeper chat client
hl.window_rule({
    name = "beeper-floating",
    match = { class = "^(Beeper)$" },
    float = true,
    size = "1000 600",
    center = true,
})

-- =============================================================================
-- Pinxie Floating Dialogs & Layer Rules
-- =============================================================================
hl.window_rule({
    name = "pinxie-burrow-picker",
    match = { title = "^Burrow · .*" },
    float = true,
    center = true,
    size = "1000 680",
})
hl.window_rule({
    name = "pinxie-sddm-greeter-preview",
    match = { class = "^sddm-greeter-qt6$" },
    float = true,
    center = true,
    opaque = true,
})
hl.window_rule({
    name = "pinxie-grub-preview-qemu",
    match = { class = "^qemu$" },
    float = true,
    center = true,
    size = "1200 780",
})

hl.layer_rule({
    name = "pinxie-overview-blur",
    match = { namespace = "^overview$" },
    blur = true,
    ignore_alpha = 0.2,
})
hl.layer_rule({
    name = "pinxie-dropterm",
    match = { namespace = "^kitty-quick-access$" },
    animation = "slide top",
    blur = true,
    ignore_alpha = 0.2,
})

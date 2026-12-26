-- =============================================================================
-- Hyprland Lua Entry Point (Pinxie Desktop + User Overrides)
-- =============================================================================

-- Core helpers & variables
require("hyprland.lib")
require("hyprland.variables")
require("config/variables")
require("config/env")
require("config/autostart")

-- User display configuration (1920x1080@120Hz scale 1)
if is_file_exists(HOME .. "/.config/hypr/monitors.lua") then
    require("monitors")
end

-- Pinxie appearance, input, workspace & animation settings
require("config/settings")

-- Keybindings and user overrides
require("hyprland.keybinds")
if is_file_exists(HOME .. "/.config/hypr/custom/keybinds.lua") then
    require("custom.keybinds")
end
if is_file_exists(HOME .. "/.config/hypr/custom/rules.lua") then
    require("custom.rules")
end
if is_file_exists(HOME .. "/.config/hypr/workspaces.lua") then
    require("workspaces")
end

-- =============================================================================
-- Pinxie Window & Layer Rules
-- =============================================================================
-- Force opaque rendering for media/chat apps so dark themes stay crisp
hl.window_rule({
    name = "opaque-apps",
    match = { class = "^(zen|vesktop|com\\.rtosta\\.zapzap|Spotify)$" },
    opaque = true,
})

-- Route messaging apps to dedicated special scratchpad workspaces
hl.window_rule({
    name = "zapzap-special",
    match = { class = "^(com\\.rtosta\\.zapzap|zapzap)$" },
    workspace = "special:z",
})
hl.window_rule({
    name = "vesktop-special",
    match = { class = "^vesktop$" },
    workspace = "special:a",
})

-- Floating dialogs & preview windows
hl.window_rule({
    name = "sddm-greeter-preview",
    match = { class = "^sddm-greeter-qt6$" },
    float = true,
    center = true,
    opaque = true,
})
hl.window_rule({
    name = "burrow-picker",
    match = { title = "^Burrow · .*" },
    float = true,
    center = true,
    size = "1000 680",
})
hl.window_rule({
    name = "grub-preview-qemu",
    match = { class = "^qemu$" },
    float = true,
    center = true,
    size = "1200 780",
})

-- Layer-shell blur & drop-down terminal animation
hl.layer_rule({
    name = "overview-blur",
    match = { namespace = "^overview$" },
    blur = true,
    ignore_alpha = 0.2,
})
hl.layer_rule({
    name = "dropterm",
    match = { namespace = "^kitty-quick-access$" },
    animation = "slide top",
    blur = true,
    ignore_alpha = 0.2,
})

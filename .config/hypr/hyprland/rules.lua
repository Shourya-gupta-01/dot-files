-- =============================================================================
-- Hyprland Window, Workspace & Layer Rules
-- =============================================================================

--- Float and center every matching window, with an optional `{ w, h }` size.
local function float_centered(match, size)
    hl.window_rule({ match = match, center = true })
    hl.window_rule({ match = match, float = true })
    if size then
        hl.window_rule({ match = match, size = size })
    end
end

-- =============================================================================
-- Blur & Shadow Defaults
-- =============================================================================
hl.window_rule({ match = { class = "^()$", title = "^()$" }, no_blur = true }) -- XWayland context menus
hl.window_rule({ match = { class = ".*" }, no_blur = true })                   -- Disable blur globally (overridden in custom/rules.lua)
hl.window_rule({ match = { float = 0 }, no_shadow = true })                    -- No shadows on tiled windows

-- =============================================================================
-- Floating Dialogs & Utility Windows
-- =============================================================================
local centered_dialogs = {
    { title = "^(Open File)(.*)$" },
    { title = "^(Select a File)(.*)$" },
    { title = "^(Open Folder)(.*)$" },
    { title = "^(Save As)(.*)$" },
    { title = "^(Library)(.*)$" },
    { title = "^(File Upload)(.*)$" },
    { title = "^(.*)(wants to save)$" },
    { title = "^(.*)(wants to open)$" },
}

for _, match in ipairs(centered_dialogs) do
    float_centered(match)
end

float_centered({ title = "^(Choose wallpaper)(.*)$" }, { "(monitor_w*0.60)", "(monitor_h*0.65)" })

local centered_sized_apps = {
    { match = { class = "^(pavucontrol)$" },                        size = { "(monitor_w*0.45)", "(monitor_h*0.45)" } },
    { match = { class = "^(org.pulseaudio.pavucontrol)$" },         size = { "(monitor_w*0.45)", "(monitor_h*0.45)" } },
    { match = { class = "^(nm-connection-editor)$" },               size = { "(monitor_w*0.45)", "(monitor_h*0.45)" } },
    { match = { class = "org.freedesktop.impl.portal.desktop.kde" }, size = { "(monitor_w*0.60)", "(monitor_h*0.65)" } },
}

for _, entry in ipairs(centered_sized_apps) do
    hl.window_rule({ match = entry.match, float = true })
    hl.window_rule({ match = entry.match, size = entry.size })
    if entry.match.class ~= "org.freedesktop.impl.portal.desktop.kde" then
        hl.window_rule({ match = entry.match, center = true })
    end
end

local simple_floating_windows = {
    { class = "^(blueberry\\.py)$" },
    { class = "^(guifetch)$" }, -- FlafyDev/guifetch
    { class = ".*plasmawindowed.*" },
    { class = "kcm_.*" },
    { class = ".*bluedevilwizard" },
    { title = ".*Welcome" },
    { title = "^(illogical-impulse Settings)$" },
    { title = ".*Shell conflicts.*" },
}

for _, match in ipairs(simple_floating_windows) do
    hl.window_rule({ match = match, float = true })
end

hl.window_rule({ match = { class = "^(Zotero)$" }, float = true })
hl.window_rule({ match = { class = "^(Zotero)$" }, size = { "(monitor_w*0.45)", "(monitor_h*0.45)" } })

-- =============================================================================
-- App-Specific Positioning, Tiling, PiP & Tearing
-- =============================================================================
-- Keep kde-material-you-colors' transient icon-refresh helper window out of sight
hl.window_rule({ match = { class = "^(plasma-changeicons)$" }, float = true })
hl.window_rule({ match = { class = "^(plasma-changeicons)$" }, no_initial_focus = true })
hl.window_rule({ match = { class = "^(plasma-changeicons)$" }, move = { 999999, 999999 } })

hl.window_rule({ match = { title = "^(Copying — Dolphin)$" }, move = { 40, 80 } })
hl.window_rule({ match = { class = "^dev\\.warp\\.Warp$" }, tile = true })

-- Picture-in-Picture overlay
local pip_match = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" }
hl.window_rule({ match = pip_match, float = true })
hl.window_rule({ match = pip_match, keep_aspect_ratio = true })
hl.window_rule({ match = pip_match, move = { "(monitor_w*0.73)", "(monitor_h*0.72)" } })
hl.window_rule({ match = pip_match, size = { "(monitor_w*0.25)", "(monitor_h*0.25)" } })
hl.window_rule({ match = pip_match, pin = true })

-- Immediate tearing for low-latency games
for _, match in ipairs({ { title = ".*\\.exe" }, { title = ".*minecraft.*" }, { class = "^(steam_app).*" } }) do
    hl.window_rule({ match = match, immediate = true })
end

-- Beeper & Spotify defaults
hl.window_rule({ match = { class = "Beeper" }, float = true })
hl.window_rule({ match = { class = "Beeper" }, size = "1000 600" })
hl.window_rule({ match = { class = "Beeper" }, center = true })
hl.window_rule({ match = { class = "Spotify" }, workspace = "special:special silent" })

-- Python Simulation
hl.window_rule({ match = { title = "MuJoCo.*" }, float = true })
hl.window_rule({ match = { title = "MuJoCo.*" }, size = "1000 600" })

-- =============================================================================
-- Workspace & Layer Rules
-- =============================================================================
hl.workspace_rule({ workspace = "special:special", gaps_out = 30 })

-- General layer-shell blur & animation rules
hl.layer_rule({ match = { namespace = ".*" }, xray = true })
for _, ns in ipairs({ "walker", "selection", "overview", "anyrun", "indicator.*", "osk", "hyprpicker", "noanim", "gtk4-layer-shell" }) do
    hl.layer_rule({ match = { namespace = ns }, no_anim = true })
end

hl.layer_rule({ match = { namespace = "gtk-layer-shell" }, blur = true })
hl.layer_rule({ match = { namespace = "gtk-layer-shell" }, ignore_alpha = 0 })
hl.layer_rule({ match = { namespace = "launcher" },        blur = true })
hl.layer_rule({ match = { namespace = "launcher" },        ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "notifications" },   blur = true })
hl.layer_rule({ match = { namespace = "notifications" },   ignore_alpha = 0.69 })
hl.layer_rule({ match = { namespace = "logout_dialog" },   blur = true }) -- wlogout

-- AGS legacy layers
hl.layer_rule({ match = { namespace = "sideleft.*" },  animation = "slide left" })
hl.layer_rule({ match = { namespace = "sideright.*" }, animation = "slide right" })
hl.layer_rule({ match = { namespace = "session[0-9]*" }, blur = true })
for _, ns in ipairs({ "bar[0-9]*", "barcorner.*", "dock[0-9]*", "indicator.*", "overview[0-9]*", "cheatsheet[0-9]*", "sideright[0-9]*", "sideleft[0-9]*", "osk[0-9]*" }) do
    hl.layer_rule({ match = { namespace = ns }, blur = true })
    hl.layer_rule({ match = { namespace = ns }, ignore_alpha = 0.6 })
end

-- Quickshell: illogical-impulse
hl.layer_rule({ match = { namespace = "quickshell:.*" }, blur_popups = true })
hl.layer_rule({ match = { namespace = "quickshell:.*" }, blur = true })
hl.layer_rule({ match = { namespace = "quickshell:.*" }, ignore_alpha = 0.79 })

local qs_layer_rules = {
    { match = { namespace = "quickshell:bar" },               animation = "slide" },
    { match = { namespace = "quickshell:actionCenter" },      no_anim = true },
    { match = { namespace = "quickshell:cheatsheet" },        animation = "slide bottom" },
    { match = { namespace = "quickshell:dock" },              animation = "slide bottom" },
    { match = { namespace = "quickshell:screenCorners" },     animation = "popin 120%" },
    { match = { namespace = "quickshell:lockWindowPusher" },  no_anim = true },
    { match = { namespace = "quickshell:notificationPopup" }, animation = "fade" },
    { match = { namespace = "quickshell:overlay" },           no_anim = true },
    { match = { namespace = "quickshell:overlay" },           ignore_alpha = 1 },
    { match = { namespace = "quickshell:overview" },          no_anim = true },
    { match = { namespace = "quickshell:osk" },               animation = "slide bottom" },
    { match = { namespace = "quickshell:polkit" },            no_anim = true },
    { match = { namespace = "quickshell:popup" },             xray = false },    -- Avoid tint artifacts on bar tooltips
    { match = { namespace = "quickshell:popup" },             ignore_alpha = 1 },
    { match = { namespace = "quickshell:mediaControls" },     ignore_alpha = 1 },
    { match = { namespace = "quickshell:reloadPopup" },       animation = "slide" },
    { match = { namespace = "quickshell:regionSelector" },    no_anim = true },
    { match = { namespace = "quickshell:screenshot" },        no_anim = true },
    { match = { namespace = "quickshell:session" },           blur = true },
    { match = { namespace = "quickshell:session" },           no_anim = true },
    { match = { namespace = "quickshell:session" },           ignore_alpha = 0 },
    { match = { namespace = "quickshell:sidebarRight" },      animation = "slide right" },
    { match = { namespace = "quickshell:sidebarLeft" },       animation = "slide left" },
    { match = { namespace = "quickshell:verticalBar" },       animation = "slide" },
    { match = { namespace = "quickshell:osk" },               order = -1 },
    -- Quickshell: waffles
    { match = { namespace = "quickshell:wallpaperSelector" },   animation = "slide top" },
    { match = { namespace = "quickshell:wNotificationCenter" }, no_anim = true },
    { match = { namespace = "quickshell:wOnScreenDisplay" },  no_anim = true },
    { match = { namespace = "quickshell:wStartMenu" },        no_anim = true },
    { match = { namespace = "quickshell:wTaskView" },         ignore_alpha = 0 },
    { match = { namespace = "quickshell:wTaskView" },         no_anim = true },
}

for _, rule in ipairs(qs_layer_rules) do
    hl.layer_rule(rule)
end

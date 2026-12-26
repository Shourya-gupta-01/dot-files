-- =============================================================================
-- Hyprland Keybindings & Submaps (Pinxie Desktop + Quickshell)
-- =============================================================================

require("hyprland.lib")
require("hyprland.variables")
if is_file_exists(HOME .. "/.config/hypr/custom/variables.lua") then
    require("custom.variables")
end

local qsScripts   = "$HOME/.config/quickshell/$qsConfig/scripts"
local hyprScripts = "$HOME/.config/hypr/hyprland/scripts"
local qsIpcCall   = "qs -c $qsConfig ipc call"
local qsIsAlive   = qsIpcCall .. " TEST_ALIVE"
local pinxieCam   = "$HOME/.local/bin/cute-cam "
local overviewIpc = "qs -c overview ipc call "

-- =============================================================================
-- Pinxie Overlays, Panels & Desktop Tools
-- =============================================================================
hl.bind("SUPER + SPACE",  hl.dsp.exec_cmd(overviewIpc .. "launcher toggle"),       { description = "Pinxie: Toggle launcher" })
hl.bind("SUPER + Tab",    hl.dsp.exec_cmd(overviewIpc .. "overview toggle"),       { description = "Pinxie: Toggle overview" })
hl.bind("SUPER + V",      hl.dsp.exec_cmd("$HOME/.local/bin/cute-clip toggle"),    { description = "Pinxie: Toggle clipboard" })
hl.bind("SUPER + Period", hl.dsp.exec_cmd(overviewIpc .. "emoji toggle"),          { description = "Pinxie: Toggle emoji picker" })

-- Standalone AI sidebar (end4-pC)
hl.bind("SUPER + A",       hl.dsp.global("quickshell:sidebarLeftToggle"), { description = "Shell: Toggle AI assistant" })
hl.bind("SUPER + ALT + A", hl.dsp.global("quickshell:sidebarLeftToggleDetach"))

-- Overview panels & tools
hl.bind("SUPER + ALT + C",             hl.dsp.exec_cmd(overviewIpc .. "panel toggle calendar"),  { description = "Pinxie: Toggle calendar panel" })
hl.bind("SUPER + O",                   hl.dsp.exec_cmd(overviewIpc .. "bar quiet"),              { description = "Pinxie: Toggle DND" })
hl.bind("SUPER + N",                   hl.dsp.exec_cmd(overviewIpc .. "panel toggle network"),   { description = "Pinxie: Toggle network panel" })
hl.bind("SUPER + Slash",               hl.dsp.exec_cmd(overviewIpc .. "keys toggle"),            { description = "Pinxie: Toggle shortcuts" })
hl.bind("SUPER + K",                   hl.dsp.exec_cmd(overviewIpc .. "tools toggle calculator"),{ description = "Pinxie: Toggle calculator" })
hl.bind("SUPER + M",                   hl.dsp.exec_cmd(overviewIpc .. "panel toggle music"),     { description = "Pinxie: Toggle music panel" })
hl.bind("SUPER + G",                   hl.dsp.exec_cmd("qs -c meter ipc call meter toggleAll"),   { description = "Pinxie: Toggle desktop widgets" })
hl.bind("SUPER + Z",                   hl.dsp.exec_cmd(overviewIpc .. "panel toggle system"),    { description = "Pinxie: Toggle system/power panel" })
hl.bind("SUPER + J",                   hl.dsp.exec_cmd(overviewIpc .. "bar autohide"),           { description = "Pinxie: Toggle bar autohide" })
hl.bind("SUPER + ALT + B",             hl.dsp.exec_cmd(overviewIpc .. "bar autohide"),           { description = "Pinxie: Toggle bar autohide" })
hl.bind("CTRL + ALT + Delete",         hl.dsp.exec_cmd(overviewIpc .. "panel toggle system"))
hl.bind("SHIFT + SUPER + ALT + Slash", hl.dsp.exec_cmd(overviewIpc .. "workshop toggle ''"))
hl.bind("SUPER + comma",               hl.dsp.exec_cmd(overviewIpc .. "workshop toggle ''"),     { description = "Pinxie: Workshop settings" })
hl.bind("SUPER + escape",              hl.dsp.exec_cmd(overviewIpc .. "workshop toggle ''"),     { description = "Pinxie: Toggle workshop settings" })
hl.bind("SUPER + SHIFT + J",           hl.dsp.exec_cmd(overviewIpc .. "tools toggle notes"),     { description = "Pinxie: Notes" })
hl.bind("SUPER + SHIFT + Z",           hl.dsp.exec_cmd(overviewIpc .. "tools toggle timer"),     { description = "Pinxie: Timer" })
hl.bind("SUPER + SHIFT + D",           hl.dsp.exec_cmd(overviewIpc .. "tools toggle draw"),      { description = "Pinxie: Draw" })

-- =============================================================================
-- Hardware Keys (Brightness, Volume & Caps Lock OSD)
-- =============================================================================
local volUpCmd   = "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+; " .. overviewIpc .. "osd sound volume"
local volDownCmd = "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-; " .. overviewIpc .. "osd sound volume"

hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("$HOME/.local/bin/cute-light up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("$HOME/.local/bin/cute-light down"), { locked = true, repeating = true })
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(volUpCmd),                           { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(volDownCmd),                         { locked = true, repeating = true })

hl.bind("SUPER + ALT + mouse_up",    hl.dsp.exec_cmd(volUpCmd),                           { repeating = true })
hl.bind("SUPER + ALT + mouse_down",  hl.dsp.exec_cmd(volDownCmd),                         { repeating = true })
hl.bind("SUPER + CTRL + mouse_up",   hl.dsp.exec_cmd("$HOME/.local/bin/cute-light up"),   { repeating = true })
hl.bind("SUPER + CTRL + mouse_down", hl.dsp.exec_cmd("$HOME/.local/bin/cute-light down"), { repeating = true })
hl.bind("Caps_Lock",                 hl.dsp.exec_cmd(overviewIpc .. "osd caps"),          { non_consuming = true, release = true, locked = true })

-- =============================================================================
-- Wallpaper, Theme & Shell Lifecycle
-- =============================================================================
hl.bind("CTRL + SUPER + T",         hl.dsp.exec_cmd(overviewIpc .. "walls toggle"),       { description = "Pinxie: Wallpaper picker" })
hl.bind("CTRL + SUPER + ALT + T",   hl.dsp.global("quickshell:wallpaperSelectorRandom"),  { description = "Shell: Random wallpaper" })
hl.bind("CTRL + SUPER + SHIFT + D", hl.dsp.global("quickshell:toggleLightDark"),          { description = "Shell: Toggle light/dark mode" })
hl.bind("CTRL + SUPER + P",         hl.dsp.global("quickshell:panelFamilyCycle"),         { description = "Shell: Cycle panel family" })
hl.bind("SUPER + CTRL + ALT + R",   hl.dsp.exec_cmd("$HOME/.local/bin/cute-shell-restart"), { description = "Pinxie: Restart overview shell" })
hl.bind("CTRL + SUPER + R", hl.dsp.exec_cmd(
    "killall ydotool qs quickshell; "
    .. "$HOME/.local/bin/cute-start >/dev/null 2>&1; "
    .. "setsid qs -c meter -d >/dev/null 2>&1 & "
    .. "setsid qs -c overview -d >/dev/null 2>&1 & "
    .. "$HOME/.local/bin/cute-wall start >/dev/null 2>&1 & "
    .. "setsid qs -p $HOME/.config/quickshell/end4-pC/aiSidebar.qml -d >/dev/null 2>&1 &"
), { description = "Pinxie: Restart shells" })

-- =============================================================================
-- Utilities (Screenshots, OCR, QR, Color Picker, Recording, Screenshare, AI)
-- =============================================================================
-- CuteCam screenshots, OCR, QR & color picker
hl.bind("Print",                          hl.dsp.exec_cmd(pinxieCam .. "photo"),     { locked = true, description = "Pinxie: Screenshot" })
hl.bind("SUPER + SHIFT + S",              hl.dsp.exec_cmd(pinxieCam .. "photo"),     { locked = true, description = "Pinxie: Screenshot region" })
hl.bind("SUPER + CTRL + SHIFT + S",       hl.dsp.exec_cmd(pinxieCam .. "edit"),      { locked = true, description = "Pinxie: Screenshot & edit" })
hl.bind("SUPER + ALT + SHIFT + S",        hl.dsp.exec_cmd(pinxieCam .. "full"),      { locked = true, description = "Pinxie: Screenshot full" })
hl.bind("SUPER + CTRL + ALT + SHIFT + S", hl.dsp.exec_cmd(pinxieCam .. "full-edit"), { locked = true, description = "Pinxie: Screenshot full & edit" })
hl.bind("SUPER + SHIFT + Q",              hl.dsp.exec_cmd(pinxieCam .. "qr"),        { description = "Pinxie: QR code scanner" })
hl.bind("SUPER + SHIFT + X",              hl.dsp.exec_cmd(pinxieCam .. "ocr"),       { description = "Pinxie: OCR >> clipboard" })
hl.bind("SUPER + SHIFT + C",              hl.dsp.exec_cmd(pinxieCam .. "color"),     { description = "Pinxie: Pick color" })

-- Fullscreen screenshot to ~/Pictures/Screenshots + clipboard
local grimhyprctl = "grim -o \"$(hyprctl activeworkspace -j | jq -r '.monitor')\""
hl.bind("CTRL + Print", hl.dsp.exec_cmd(
    "mkdir -p $(xdg-user-dir PICTURES)/Screenshots && "
    .. grimhyprctl .. " $(xdg-user-dir PICTURES)/Screenshots/Screenshot_\"$(date '+%Y-%m-%d_%H.%M.%S')\".png"
), { locked = true, non_consuming = true, description = "Utilities: Screenshot >> clipboard & file" })
hl.bind("CTRL + Print", hl.dsp.exec_cmd(grimhyprctl .. " - | wl-copy"), { locked = true, non_consuming = true })

-- Google Lens region search & screen translate
hl.bind("SUPER + SHIFT + A", hl.dsp.global("quickshell:regionSearch"), { description = "Utilities: Google Lens" })
hl.bind("SUPER + SHIFT + A", hl.dsp.exec_cmd(qsIsAlive .. " || pidof slurp || " .. hyprScripts .. "/snip_to_search.sh"))
hl.bind("SUPER + SHIFT + T", hl.dsp.global("quickshell:screenTranslate"), { description = "Utilities: Translate screen content" })

-- Prompt share-picker to ask for a specific window on the next screenshare
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd(
    "touch \"$XDG_RUNTIME_DIR/share-picker-ask\" && notify-send -a Screenshare \"Next screenshare: pick a window\" \"The share picker will ask (60 s)\""
), { description = "Pinxie: Screenshare window picker" })

-- Screen recording
hl.bind("SUPER + SHIFT + R",       hl.dsp.global("quickshell:regionRecord"),                        { locked = true, description = "Utilities: Record region (no sound)" })
hl.bind("SUPER + SHIFT + R",       hl.dsp.exec_cmd(qsIsAlive .. " || " .. qsScripts .. "/videos/record.sh"), { locked = true })
hl.bind("SUPER + ALT + R",         hl.dsp.global("quickshell:regionRecord"),                        { locked = true })
hl.bind("SUPER + ALT + R",         hl.dsp.exec_cmd(qsIsAlive .. " || " .. qsScripts .. "/videos/record.sh"), { locked = true })
hl.bind("CTRL + ALT + R",          hl.dsp.exec_cmd(qsScripts .. "/videos/record.sh --fullscreen"),  { locked = true })
hl.bind("SUPER + SHIFT + ALT + R", hl.dsp.exec_cmd(qsScripts .. "/videos/record.sh --fullscreen --sound"), { locked = true, description = "Utilities: Record screen (with sound)" })

-- AI summary of primary selection (requires a running Ollama model)
hl.bind("SUPER + SHIFT + ALT + mouse:273", hl.dsp.exec_cmd(hyprScripts .. "/ai/primary-buffer-query.sh"), { description = "Utilities: Generate AI summary for selected text" })

-- =============================================================================
-- Screen Zoom
-- =============================================================================
local function adjust_zoom(delta)
    local next_zoom = math.max(1.0, math.min(3.0, hl.get_config("cursor:zoom_factor") + delta))
    hl.config({ cursor = { zoom_factor = next_zoom } })
end

hl.bind("SUPER + Minus",   function() adjust_zoom(-0.3) end, { repeating = true, description = "Screen: Zoom out" })
hl.bind("SUPER + Equal",   function() adjust_zoom(0.3)  end, { repeating = true, description = "Screen: Zoom in" })
hl.bind("SUPER + code:82", function() adjust_zoom(-0.3) end, { repeating = true }) -- Keypad Minus
hl.bind("SUPER + code:86", function() adjust_zoom(0.3)  end, { repeating = true }) -- Keypad Plus

-- =============================================================================
-- Media & Audio Controls
-- =============================================================================
local mediaNextCommand = "playerctl next || playerctl position `bc <<< \"100 * $(playerctl metadata mpris:length) / 1000000 / 100\"`"

hl.bind("SUPER + SHIFT + N",               hl.dsp.exec_cmd(mediaNextCommand),               { locked = true, description = "Media: Next track" })
hl.bind("XF86AudioNext",                   hl.dsp.exec_cmd("playerctl --player=spotify next"),     { locked = true, description = "Spotify: Next track" })
hl.bind("XF86AudioPrev",                   hl.dsp.exec_cmd("playerctl --player=spotify previous"), { locked = true, description = "Spotify: Previous track" })
hl.bind("SUPER + SHIFT + ALT + mouse:275", hl.dsp.exec_cmd("playerctl previous"))
hl.bind("SUPER + SHIFT + ALT + mouse:276", hl.dsp.exec_cmd(mediaNextCommand))
hl.bind("SUPER + SHIFT + B",               hl.dsp.exec_cmd("playerctld unshift"),           { locked = true, description = "Media: Previous Player" })
hl.bind("SUPER + SHIFT + P",               hl.dsp.exec_cmd("playerctld shift"),             { locked = true, description = "Media: Next Player" })
hl.bind("XF86AudioPlay",                   hl.dsp.exec_cmd("playerctl play-pause"),         { locked = true, description = "Spotify: Play/Pause" })
hl.bind("XF86AudioPause",                  hl.dsp.exec_cmd("playerctl play-pause"),         { locked = true })
hl.bind("XF86AudioMute",                   hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SINK@ toggle"),   { locked = true })
hl.bind("SUPER + SHIFT + M",               hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SINK@ toggle"),   { locked = true, description = "Media: Toggle mute" })
hl.bind("ALT + XF86AudioMute",             hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute",                hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { locked = true })
hl.bind("SUPER + ALT + M",                 hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_SOURCE@ toggle"), { locked = true, description = "Media: Toggle mic" })

-- Quick Alt media playback & seeking
hl.bind("ALT + SPACE",       hl.dsp.exec_cmd("playerctl play-pause"),  { locked = true })
hl.bind("ALT + SHIFT + Left",  hl.dsp.exec_cmd("playerctl position 5-"), { locked = true, repeating = true })
hl.bind("ALT + SHIFT + Right", hl.dsp.exec_cmd("playerctl position 5+"), { locked = true, repeating = true })
hl.bind("ALT + SHIFT + Up",    hl.dsp.exec_cmd("playerctl previous"),    { locked = true })
hl.bind("ALT + SHIFT + Down",  hl.dsp.exec_cmd("playerctl next"),        { locked = true })

-- =============================================================================
-- Window Management
-- =============================================================================
-- Mouse move / resize / float toggle
hl.bind("SUPER + mouse:272",       hl.dsp.window.drag(),                      { mouse = true, description = "Window: Move" })
hl.bind("SUPER + mouse:274",       hl.dsp.window.drag(),                      { mouse = true })
hl.bind("SUPER + mouse:273",       hl.dsp.window.resize(),                    { mouse = true, description = "Window: Resize" })
hl.bind("SUPER + ALT + mouse:272", hl.dsp.window.float({ action = "toggle" }),{ description = "Pinxie: Float/Tile click" })

-- Focus & move by direction
local directions = {
    { key = "Left",  dir = "l" },
    { key = "Right", dir = "r" },
    { key = "Up",    dir = "u" },
    { key = "Down",  dir = "d" },
}
for _, d in ipairs(directions) do
    hl.bind("SUPER + " .. d.key, hl.dsp.focus({ direction = d.dir }), { description = "Window: Focus " .. d.key })
end
hl.bind("SUPER + BracketLeft",  hl.dsp.focus({ direction = "l" }))
hl.bind("SUPER + BracketRight", hl.dsp.focus({ direction = "r" }))

for _, d in ipairs(directions) do
    hl.bind("SUPER + SHIFT + " .. d.key, hl.dsp.window.move({ direction = d.dir }), { description = "Window: Move " .. d.key })
end

-- Keyboard incremental resize
hl.bind("SUPER + CTRL + Left",  hl.dsp.window.resize({ x = -50, y = 0,   relative = true }), { repeating = true })
hl.bind("SUPER + CTRL + Right", hl.dsp.window.resize({ x = 50,  y = 0,   relative = true }), { repeating = true })
hl.bind("SUPER + CTRL + Up",    hl.dsp.window.resize({ x = 0,   y = -50, relative = true }), { repeating = true })
hl.bind("SUPER + CTRL + Down",  hl.dsp.window.resize({ x = 0,   y = 50,  relative = true }), { repeating = true })

-- Close / kill (Alt+F4 reminds to use Super+Q unless inside VM submap)
hl.bind("ALT + F4", function()
    hl.exec_cmd("notify-send \"Wrong close keybind\" \"Super+Q to close. Use Alt+F4 for Windows VMs\" -a Hyprland")
end, { non_consuming = true })
hl.bind("SUPER + Q",               hl.dsp.window.close(),          { description = "Window: Close" })
hl.bind("SUPER + SHIFT + ALT + Q", hl.dsp.exec_cmd("hyprctl kill"), { description = "Window: Forcefully zap a window" })

-- Split ratio, float, maximize, fullscreen, pin & per-class opacity toggle
hl.bind("SUPER + Semicolon",        hl.dsp.layout("splitratio -0.1"), { repeating = true })
hl.bind("SUPER + Apostrophe",       hl.dsp.layout("splitratio +0.1"), { repeating = true })
hl.bind("SUPER + ALT + Space",      hl.dsp.window.float({ action = "toggle" }), { description = "Window: Float/Tile" })
hl.bind("SUPER + D",                hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), { description = "Window: Maximize" })
hl.bind("SUPER + ALT + G",          hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }), { description = "Pinxie: Maximize" })
hl.bind("SUPER + F",                hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { description = "Window: Fullscreen" })
hl.bind("SUPER + ALT + F",          hl.dsp.window.fullscreen_state({ internal = 0, client = 3, action = "toggle" }), { description = "Window: Fullscreen spoof" })
hl.bind("SUPER + P",                hl.dsp.window.pin(), { description = "Window: Pin" })
hl.bind("CTRL + SUPER + Backslash", hl.dsp.window.resize({ x = 640, y = 480, "exact" }))

local pinxie_solid_classes = {}
hl.bind("SUPER + ALT + T", function()
    local win = hl.get_active_window()
    if not win then return end
    local cls = win.class
    pinxie_solid_classes[cls] = not pinxie_solid_classes[cls]
    hl.dispatch(hl.dsp.window.set_prop({
        prop = "opaque",
        value = pinxie_solid_classes[cls] and "1" or "0",
    }))
end, { description = "Pinxie: Toggle window opacity" })

-- Send window to workspace (top-row digits & numpad)
local number_keycodes = { 10, 11, 12, 13, 14, 15, 16, 17, 18, 19 }
local numpad_keycodes = { 87, 88, 89, 83, 84, 85, 79, 80, 81, 90 }

for i = 1, 10 do
    hl.bind("SUPER + ALT + " .. (i % 10), function()
        hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i), follow = false }))
    end, { description = "Window: Send to workspace " .. i })

    hl.bind("SUPER + ALT + code:" .. numpad_keycodes[i], function()
        hl.dispatch(hl.dsp.window.move({ workspace = workspace_in_group(i), follow = false }))
    end)
end

-- Send window to relative workspace (scroll / PageUp / PageDown / arrows)
for _, pair in ipairs({
    { "SUPER + SHIFT + mouse_down",   "r-1" },
    { "SUPER + SHIFT + mouse_up",     "r+1" },
    { "SUPER + ALT + mouse_down",     "r-1" },
    { "SUPER + ALT + mouse_up",       "r+1" },
    { "SUPER + ALT + Page_down",      "r+1" },
    { "SUPER + ALT + Page_up",        "r-1" },
    { "CTRL + SUPER + SHIFT + Right", "r+1" },
    { "CTRL + SUPER + SHIFT + Left",  "r-1" },
}) do
    hl.bind(pair[1], hl.dsp.window.move({ workspace = pair[2] }))
end
hl.bind("SUPER + SHIFT + Page_Up",   hl.dsp.window.move({ workspace = "r-1" }), { description = "Window: Send to workspace left" })
hl.bind("SUPER + SHIFT + Page_Down", hl.dsp.window.move({ workspace = "r+1" }), { description = "Window: Send to workspace right" })

hl.bind("SUPER + ALT + S",  hl.dsp.window.move({ workspace = "special:special", follow = false }), { description = "Window: Send to scratchpad" })
hl.bind("CTRL + SUPER + S", hl.dsp.workspace.toggle_special("special"))

-- =============================================================================
-- Workspace Navigation & Special Scratchpads
-- =============================================================================
for i = 1, 10 do
    hl.bind("SUPER + " .. (i % 10), function()
        hl.dispatch(hl.dsp.focus({ workspace = workspace_in_group(i) }))
    end, { description = "Workspace: Focus " .. i })

    -- Raw keycodes keep workspace switching reliable across non-US keyboard layouts
    hl.bind("SUPER + code:" .. number_keycodes[i], function()
        hl.dispatch(hl.dsp.focus({ workspace = workspace_in_group(i) }))
    end)
    hl.bind("SUPER + code:" .. numpad_keycodes[i], function()
        hl.dispatch(hl.dsp.focus({ workspace = workspace_in_group(i) }))
    end)
end

hl.bind("SUPER + grave",             hl.dsp.focus({ workspace = "previous" }), { description = "Pinxie: Previous workspace" })
hl.bind("CTRL + SUPER + Left",       hl.dsp.focus({ workspace = "r-1" }),      { description = "Workspace: Focus left" })
hl.bind("CTRL + SUPER + Right",      hl.dsp.focus({ workspace = "r+1" }),      { description = "Workspace: Focus right" })
hl.bind("CTRL + SUPER + ALT + Left", hl.dsp.focus({ workspace = "m-1" }))
hl.bind("CTRL + SUPER + ALT + Right",hl.dsp.focus({ workspace = "m+1" }))

for _, pair in ipairs({
    { "SUPER + Page_Down",           "r+1" },
    { "SUPER + Page_Up",             "r-1" },
    { "CTRL + SUPER + Page_Down",    "r+1" },
    { "CTRL + SUPER + Page_Up",      "r-1" },
    { "SUPER + mouse_up",            "+1" },
    { "SUPER + mouse_down",          "-1" },
    { "CTRL + SUPER + mouse_up",     "r+1" },
    { "CTRL + SUPER + mouse_down",   "r-1" },
    { "CTRL + SUPER + BracketLeft",  "-1" },
    { "CTRL + SUPER + BracketRight", "+1" },
    { "CTRL + SUPER + Up",           "r-5" },
    { "CTRL + SUPER + Down",         "r+5" },
}) do
    hl.bind(pair[1], hl.dsp.focus({ workspace = pair[2] }))
end

hl.bind("SUPER + S",         hl.dsp.workspace.toggle_special("special"), { description = "Workspace: Toggle scratchpad" })
hl.bind("SUPER + mouse:275", hl.dsp.workspace.toggle_special("special"))

-- Pinxie special scratchpads (a / z / x); keep SUPER+ALT+A untouched for sidebarLeftToggleDetach
for _, key in ipairs({ "A", "Z", "X" }) do
    local name = key:lower()
    hl.bind("ALT + " .. key, hl.dsp.workspace.toggle_special(name))
    if key ~= "A" then
        hl.bind("SUPER + ALT + " .. key, hl.dsp.window.move({ workspace = "special:" .. name }))
    end
end

-- =============================================================================
-- Submaps (Virtual Machine Passthrough & Notification Quick Actions)
-- =============================================================================
hl.define_submap("virtual-machine", function()
    hl.bind("SUPER + ALT + F1", function()
        local current_submap = hl.get_current_submap()
        if current_submap == "virtual-machine" then
            hl.dispatch(hl.dsp.exec_cmd("notify-send 'Exited Virtual Machine submap' 'Keybinds re-enabled' -a 'Hyprland'"))
            hl.dispatch(hl.dsp.submap("reset"))
        elseif current_submap == "" then
            hl.dispatch(hl.dsp.exec_cmd("notify-send 'Entered Virtual Machine submap' 'Keybinds disabled. hit SUPER+ALT+F1 to escape' -a 'Hyprland'"))
            hl.dispatch(hl.dsp.submap("virtual-machine"))
        end
    end, { submap_universal = true })
end)

-- Activated automatically by Bar.qml while a notification popup is visible
hl.define_submap("notif-reply", function()
    local notif_actions = {
        { keys = { "r", "SHIFT + R" }, ipc = "reply" },
        { keys = { "c", "SHIFT + C" }, ipc = "clear" },
        { keys = { "d", "SHIFT + D" }, ipc = "toggleDnd" },
    }
    for _, entry in ipairs(notif_actions) do
        for _, key in ipairs(entry.keys) do
            hl.bind(key, function()
                hl.dispatch(hl.dsp.exec_cmd("qs -c end4-pC ipc call notifActions " .. entry.ipc))
                hl.dispatch(hl.dsp.submap("reset"))
            end)
        end
    end

    hl.bind("Escape", function()
        hl.dispatch(hl.dsp.submap("reset"))
    end)
    hl.bind("catchall", function()
        hl.dispatch(hl.dsp.submap("reset"))
    end, { transparent = true })
end)

-- =============================================================================
-- Notification Testing Helpers
-- =============================================================================
hl.bind("SUPER + ALT + F11", hl.dsp.exec_cmd(
    "bash -c 'RANDOM_IMAGE=$(find ~/Pictures -type f | shuf -n 1); ACTION=$(notify-send \"Test notification with body image\" \"This notification should contain your user account <b>image</b> and <a href=\\\"https://discord.com/app\\\">Discord</a> <b>icon</b>. Oh and here is a random image in your Pictures folder: <img src=\\\"$RANDOM_IMAGE\\\" alt=\\\"Testing image\\\"/>\" -a \"Hyprland\" -p -h \"string:image-path:/var/lib/AccountsService/icons/$USER\" -t 6000 -i \"discord\" -A \"openImage=Profile image\" -A \"action2=Open the random image\" -A \"action3=Useless button\"); [[ $ACTION == *openImage ]] && xdg-open \"/var/lib/AccountsService/icons/$USER\"; [[ $ACTION == *action2 ]] && xdg-open \"$RANDOM_IMAGE\"'"
)) -- # [hidden]

hl.bind("SUPER + ALT + F12", hl.dsp.exec_cmd(
    "bash -c 'RANDOM_IMAGE=$(find ~/Pictures -type f | shuf -n 1); ACTION=$(notify-send \"Test notification\" \"This notification should contain a random image in your <b>Pictures</b> folder and <a href=\\\"https://discord.com/app\\\">Discord</a> <b>icon</b>.\n<i>Flick right to dismiss!</i>\" -a \"Discord (fake)\" -p -h \"string:image-path:$RANDOM_IMAGE\" -t 6000 -i \"discord\" -A \"openImage=Profile image\" -A \"action2=Useless button\"); [[ $ACTION == *openImage ]] && xdg-open \"/var/lib/AccountsService/icons/$USER\"'"
)) -- # [hidden]

hl.bind("SUPER + ALT + Equal", hl.dsp.exec_cmd(
    "notify-send 'Urgent notification' 'Ah hell no' -u critical -a 'Hyprland keybind'"
)) -- # [hidden]

-- =============================================================================
-- Session, Power & Applications
-- =============================================================================
hl.bind("SUPER + L",                         hl.dsp.exec_cmd("$HOME/.local/bin/cute-lock"),               { locked = true, description = "Pinxie: Lock" })
hl.bind("SUPER + SHIFT + L",                 hl.dsp.exec_cmd("systemctl suspend || loginctl suspend"),    { locked = true, description = "Session: Sleep" })
hl.bind("CTRL + SHIFT + ALT + SUPER + Delete", hl.dsp.exec_cmd("systemctl poweroff || loginctl poweroff"),{ description = "Session: Shut down" }) -- # [hidden]

hl.bind("SUPER + T",                      hl.dsp.exec_cmd(terminal))
hl.bind("CTRL + ALT + T",                 hl.dsp.exec_cmd(terminal))
hl.bind("SUPER + Return",                 hl.dsp.exec_cmd(terminal),               { description = "Pinxie: Terminal" })
hl.bind("SUPER + E",                      hl.dsp.exec_cmd("$HOME/.local/bin/burrow"), { description = "Pinxie: Burrow file manager" })
hl.bind("SUPER + B",                      hl.dsp.exec_cmd(browser),                { description = "App: Browser" })
hl.bind("SUPER + W",                      hl.dsp.exec_cmd(beeper),                 { description = "App: Beeper" })
hl.bind("SUPER + C",                      hl.dsp.exec_cmd(codeEditor),             { description = "App: Code editor" })
hl.bind("CTRL + SUPER + SHIFT + ALT + W", hl.dsp.exec_cmd(officeSoftware),         { description = "App: Office software" })
hl.bind("SUPER + X",                      hl.dsp.exec_cmd(textEditor),             { description = "App: Text editor" })
hl.bind("CTRL + SUPER + V",               hl.dsp.exec_cmd(volumeMixer),            { description = "App: Volume mixer" })
hl.bind("SUPER + I",                      hl.dsp.exec_cmd(settingsApp),            { description = "App: Settings app" })

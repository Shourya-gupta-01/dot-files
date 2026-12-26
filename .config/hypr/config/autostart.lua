-- =============================================================================
-- Pinxie Autostart Services & Shells
-- =============================================================================
-- Runs once on Hyprland startup (`hyprland.start`).

-- Mesa-only EGL + tuned jemalloc keep Quickshell RAM usage low on AMD GPUs
local qs_mesa_env = "env MALLOC_CONF=background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0,narenas:2 "
    .. "__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json "

hl.on("hyprland.start", function()
    -- Lock screen immediately on boot/login (SDDM autologin stays enabled) and start desktop helpers
    hl.exec_cmd("~/.local/bin/cute-lock")
    hl.exec_cmd("~/.local/bin/cute-start") -- Equalizer, sleep timers, battery notes, night light, weather

    -- Quickshell layers: desktop skins (meter), workspace/bar overview, and live wallpaper
    hl.exec_cmd(qs_mesa_env .. "qs -c meter -d")
    hl.exec_cmd(qs_mesa_env .. "qs -c overview -d")
    hl.exec_cmd("~/.local/bin/cute-wall start")

    -- Standalone end4-pC AI sidebar daemon
    hl.exec_cmd("qs -p $HOME/.config/quickshell/end4-pC/aiSidebar.qml -d")

    -- Disabled: power-hz.sh hardcodes 2880x1800@scale 2 (this display is 1920x1080@120Hz scale 1)
    -- hl.exec_cmd("~/.local/bin/power-hz.sh")

    -- Cursor theme for Hyprland and GTK/GNOME apps
    hl.exec_cmd("hyprctl setcursor Bibata-Modern-Classic 24")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Classic'")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size 24")

    -- Touchpad continuous edge-scroll daemon
    hl.exec_cmd("python3 $HOME/.config/hypr/custom/scripts/touchpad_edge_scroll.py")

    -- Restore focus-mode state if the laptop shut down while focus mode was active
    -- (hyprimate plugin removed; custom spring animations live in config/settings.lua)
    hl.exec_cmd("sleep 10; ~/.local/bin/focus-mode restore")
end)

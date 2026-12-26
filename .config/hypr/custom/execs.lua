-- =============================================================================
-- Custom Autostart Applications & Services (Legacy Hook)
-- =============================================================================
-- Note: active startup commands now live in `config/autostart.lua`; this file
-- is kept tidy in case it is sourced directly.

hl.on("hyprland.start", function()
    -- Continuous touchpad edge auto-scroll daemon
    hl.exec_cmd("python3 $HOME/.config/hypr/custom/scripts/touchpad_edge_scroll.py")

    -- Pinxie overview shell with Mesa-only EGL and tuned jemalloc
    hl.exec_cmd(
        "env MALLOC_CONF=background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0,narenas:2 "
        .. "__EGL_VENDOR_LIBRARY_FILENAMES=/usr/share/glvnd/egl_vendor.d/50_mesa.json qs -c overview -d"
    )
end)

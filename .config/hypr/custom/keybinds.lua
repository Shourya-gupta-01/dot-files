-- =============================================================================
-- Custom User Keybinds
-- =============================================================================

hl.bind("CTRL+SUPER+ALT+Slash", hl.dsp.exec_cmd("xdg-open ~/.config/hypr/custom/keybinds.lua"), { description = "Edit user keybinds" })

-- Free bracket-left shortcuts used by other apps
hl.unbind("SUPER + BracketLeft")
hl.unbind("CTRL + SUPER + BracketLeft")

-- Toggle Pinxie equalizer, showcase mode & mood check-in
hl.bind("SUPER + SHIFT + E", hl.dsp.exec_cmd("qs -c overview ipc call panel equalizer"), { description = "Pinxie: Toggle equalizer" })
hl.bind("SUPER + R",         hl.dsp.exec_cmd("$HOME/.local/bin/cute-showcase toggle"),   { description = "Pinxie: Toggle showcase mode" })
hl.bind("SUPER + ALT + E",   hl.dsp.exec_cmd("qs -c overview ipc call mood toggle"),     { description = "Pinxie: Toggle mood check-in" })

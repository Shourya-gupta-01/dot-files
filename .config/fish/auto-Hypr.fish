# Automatically launch Hyprland when logging in on tty1 without an active display
if test -z "$DISPLAY"; and test "$XDG_VTNR" -eq 1
    mkdir -p ~/.cache
    exec start-hyprland > ~/.cache/hyprland.log 2>&1
end

# Automatically launch Hyprland when logging in on tty1 without an active display
if [ -z "$DISPLAY" ] && [ "$XDG_VTNR" -eq 1 ]; then
    mkdir -p ~/.cache
    exec start-hyprland > ~/.cache/hyprland.log 2>&1
fi

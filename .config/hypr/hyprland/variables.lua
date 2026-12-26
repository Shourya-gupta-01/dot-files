-- =============================================================================
-- Default Application & Workspace Variables
-- =============================================================================
-- Copy any overrides to ~/.config/hypr/custom/variables.lua to make changes in a
-- dotfiles-update-friendly manner.

local launch = "~/.config/hypr/hyprland/scripts/launch_first_available.sh "

-- Active Quickshell configuration folder under ~/.config/quickshell/
hl.env("qsConfig", "end4-pC")

-- Default applications (each picks the first installed candidate)
terminal       = launch .. "'foot' 'kitty -1' 'alacritty' 'wezterm' 'konsole' 'kgx' 'uxterm' 'xterm'"
fileManager    = launch .. "'dolphin' 'nautilus' 'nemo' 'thunar' 'kitty -1 fish -c yazi'"
browser        = launch .. "'google-chrome-stable' 'zen-browser' 'firefox' 'brave' 'chromium' 'microsoft-edge-stable' 'opera' 'librewolf'"
beeper         = launch .. "'beeper'"
codeEditor     = launch .. "'windsurf' 'antigravity' 'code' 'codium' 'cursor' 'zed' 'zedit' 'zeditor' 'kate' 'gnome-text-editor' 'emacs' 'command -v nvim && kitty -1 nvim' 'command -v micro && kitty -1 micro'"
officeSoftware = launch .. "'wps' 'onlyoffice-desktopeditors' 'libreoffice'"
textEditor     = launch .. "'kate' 'gnome-text-editor' 'emacs'"
volumeMixer    = launch .. "'pavucontrol-qt' 'pavucontrol'"
settingsApp    = "XDG_CURRENT_DESKTOP=gnome " .. launch .. "'qs -p ~/.config/quickshell/$qsConfig/settings.qml' 'systemsettings' 'gnome-control-center' 'better-control'"
taskManager    = launch .. "'gnome-system-monitor' 'plasma-systemmonitor --page-name Processes' 'command -v btop && kitty -1 fish -c btop'"

-- Number of workspaces per group (used by workspace_in_group)
workspaceGroupSize = 10

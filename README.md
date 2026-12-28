# Dotfiles

Personal Linux desktop & terminal dotfiles (Hyprland, Quickshell, Cute/Pinxie rice, Illogical-Impulse, Fish, Kitty, Neovim, and theming/app configs), sanitized for public GitHub hosting.

## Preview

- [Desktop Showcase Recording (1080p MP4)](assets/demo.mp4)

## Included Configurations (`.config/`)

- **Window Manager & Shell UI**: `hypr/`, `quickshell/`, `cute/`, `illogical-impulse/`, `burrow/`, `fuzzel/`, `wlogout/`, `xdg-desktop-portal/`, `systemd/user/`
- **Terminal & Shells**: `fish/`, `zshrc.d/`, `kitty/`, `starship.toml`, `btop/`, `cava/`, `visualizer/`
- **Theming & Appearance**: `matugen/`, `fontconfig/`, `gtk-3.0/`, `gtk-4.0/`, `Kvantum/`, `kde-material-you-colors/`, `darklyrc`
- **Applications**: `nvim/`, `lazygit/`, `lazydocker/`, `mpv/`, `spicetify/`, `xournalpp/`, `chrome-flags.conf`, `code-flags.conf`, `thorium-flags.conf`, `mimeapps.list`

## Privacy & Sanitization

To ensure no confidential or machine-specific data is published:
- **Excluded completely**: `gh/` (GitHub CLI auth/hosts), browser profiles (`google-chrome/`, `BraveSoftware/`, `mozilla/`), chat/IDE/app state (`discord/`, `BeeperTexts/`, `Antigravity/`, `Antigravity IDE/`, `obsidian/`, `spotify/`, `docker-secrets-engine/`, `Docker Desktop/`), `quickshell/.venv/`, nested `.git/` directories (`nvim`, `quickshell/end4-pc`, `quickshell/end4-pC`), `illogical-impulse/installed_listfile`, logs, `.bak`/temp files, and `systemd/user/*.wants` symlinks.
- **Sanitized**:
  - `.config/cute/place.json`: city and coordinates replaced with neutral placeholders (`YOUR_CITY`, `0.0`).
  - `.config/quickshell/overview/CalendarPanel.qml`: fallback `locCity` replaced with `YOUR_CITY`.
  - `.config/quickshell/wall/DayNight.qml`: fallback `lat`/`lon` coordinates reset to `0.0`.
  - `.config/quickshell/end4-pC/services/Weather.qml` & `.config/quickshell/end4-pc/services/Weather.qml`: hardcoded `defaultApiKey` cleared (configure your OpenWeatherMap key via keyring instead).
  - `.config/illogical-impulse/config.json`: `bar.weather.city` cleared.
  - `.config/burrow/state.json`: `lastDirs`, `pins`, `tagged`, and `servers` cleared.

## Installation

Preview changes first with `--dry-run`:

```bash
./install.sh --dry-run
```

Apply symlinks into `~/.config` (existing targets are backed up automatically):

```bash
./install.sh
```

## Pushing to GitHub

1. Create an empty repository on GitHub (e.g. `dotfiles`).
2. Add the remote and push:

```bash
git remote add origin https://github.com/<your-username>/dotfiles.git
git branch -M main
git push -u origin main
```

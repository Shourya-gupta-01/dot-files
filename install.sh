#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_CONFIG_DIR="$REPO_DIR/.config"
TARGET_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
DRY_RUN=0

usage() {
    cat <<EOF
Usage: $(basename "$0") [--dry-run] [--help]

Symlinks every entry in $SRC_CONFIG_DIR into $TARGET_CONFIG_DIR.
Existing files or directories that do not already point to this repo are
backed up to $TARGET_CONFIG_DIR/.dotfiles-backup-<timestamp>/.
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run|-n)
            DRY_RUN=1
            shift
            ;;
        --help|-h)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

if [[ ! -d "$SRC_CONFIG_DIR" ]]; then
    echo "Error: $SRC_CONFIG_DIR does not exist." >&2
    exit 1
fi

BACKUP_DIR="$TARGET_CONFIG_DIR/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
backed_up=0

run() {
    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "[dry-run] $*"
    else
        "$@"
    fi
}

run mkdir -p "$TARGET_CONFIG_DIR"

shopt -s dotglob nullglob
for src in "$SRC_CONFIG_DIR"/*; do
    name="$(basename "$src")"
    dest="$TARGET_CONFIG_DIR/$name"

    if [[ -L "$dest" && "$(readlink -f "$dest")" == "$(readlink -f "$src")" ]]; then
        echo "OK (already linked): $dest"
        continue
    fi

    if [[ -e "$dest" || -L "$dest" ]]; then
        if [[ "$backed_up" -eq 0 ]]; then
            run mkdir -p "$BACKUP_DIR"
            backed_up=1
        fi
        echo "Backup: $dest -> $BACKUP_DIR/$name"
        run mv "$dest" "$BACKUP_DIR/$name"
    fi

    echo "Link:   $dest -> $src"
    run ln -s "$src" "$dest"
done
shopt -u dotglob nullglob

echo
echo "Done."
if [[ "$backed_up" -eq 1 ]]; then
    echo "Backups saved to: $BACKUP_DIR"
fi
echo "Reminders:"
echo "  - Set your weather city/coordinates in $TARGET_CONFIG_DIR/cute/place.json and $TARGET_CONFIG_DIR/illogical-impulse/config.json"
echo "  - Optionally enable user systemd units: systemctl --user enable --now cute-romaji.service cute-showcase.service kbd-palette.service"

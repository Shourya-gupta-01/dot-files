#!/usr/bin/env bash
# Capture a screen region, upload temporarily, and open Google Lens reverse image search.

set -euo pipefail

TMP_IMG="$(mktemp --tmpdir="${XDG_RUNTIME_DIR:-/tmp}" snip_search.XXXXXX.png)"
trap 'rm -f "$TMP_IMG"' EXIT
grim -g "$(slurp)" "$TMP_IMG"
image_link=$(curl -sF "files[]=@${TMP_IMG}" 'https://uguu.se/upload' | jq -r '.files[0].url')
xdg-open "https://lens.google.com/uploadbyurl?url=${image_link}"

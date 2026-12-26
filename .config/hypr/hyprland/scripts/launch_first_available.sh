#!/usr/bin/env bash
# Launch the first command in "$@" whose binary exists in PATH, then exit.

for cmd in "$@"; do
    [[ -z "$cmd" ]] && continue
    eval "command -v ${cmd%% *}" >/dev/null 2>&1 || continue
    eval "$cmd" &
    exit 0
done

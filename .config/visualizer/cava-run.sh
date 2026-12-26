#!/usr/bin/env bash
# Launch cava with raw ASCII stdout output for the audio visualizer widget.
# Uses a temporary config file cleaned up on exit, then execs cava directly.

CFG=$(mktemp /tmp/viz_cava_XXXXXX.ini)
trap 'rm -f "$CFG"' EXIT

cat > "$CFG" << 'CAVA'
[general]
bars = 40
framerate = 60
sensitivity = 100
lower_cutoff_freq = 20
higher_cutoff_freq = 20000

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100
bar_delimiter = 32
frame_delimiter = 10
CAVA

exec cava -p "$CFG"

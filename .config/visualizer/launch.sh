#!/usr/bin/env bash
# Restart the floating audio visualizer widget in the background.

pkill -f "python3.*visualizer.py" 2>/dev/null
sleep 0.2
python3 ~/.config/visualizer/visualizer.py &

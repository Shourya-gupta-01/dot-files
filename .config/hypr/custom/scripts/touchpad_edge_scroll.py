#!/usr/bin/env python3
"""
Touchpad Continuous Edge Scroll Daemon for Linux / Hyprland.

When finger(s) rest within the configured top or bottom edge band of the
touchpad, this daemon emits smooth virtual scroll-wheel events via `/dev/uinput`
until the finger lifts or leaves the edge zone.
"""

import fcntl
import os
import re
import select
import signal
import struct
import sys
import threading
import time

# =============================================================================
# Configuration
# =============================================================================
EDGE_THRESHOLD_PERCENT = 2     # Top/bottom % of touchpad height treated as edge
SCROLL_INTERVAL_SEC = 0.03     # ~33 scroll ticks/second for fluid scrolling
SCROLL_AMOUNT = 1              # Scroll step per tick
NATURAL_SCROLL = True          # True: bottom edge scrolls down, top edge scrolls up
REQUIRE_TWO_FINGERS = False    # False: trigger on 1+ fingers; True: require 2+ fingers

# =============================================================================
# Linux Input / uinput Constants
# =============================================================================
EV_SYN = 0x00
EV_KEY = 0x01
EV_REL = 0x02
EV_ABS = 0x03

REL_WHEEL = 0x08
REL_WHEEL_HI_RES = 0x0B
SYN_REPORT = 0x00

ABS_Y = 0x01
ABS_MT_SLOT = 0x2F
ABS_MT_POSITION_Y = 0x36
ABS_MT_TRACKING_ID = 0x39

BTN_TOUCH = 0x14A
BTN_TOOL_DOUBLETAP = 0x14D

UI_SET_EVBIT = 0x40045564
UI_SET_RELBIT = 0x40045566
UI_DEV_SETUP = 0x405C5503
UI_DEV_CREATE = 0x5501
UI_DEV_DESTROY = 0x5502

EVENT_STRUCT_FMT = "qqHHi"
EVENT_SIZE = struct.calcsize(EVENT_STRUCT_FMT)

running = True


def _eviocgabs(axis: int) -> int:
    return 0x80184540 + axis


def _signal_handler(signum: int, frame: object) -> None:
    global running
    running = False


signal.signal(signal.SIGINT, _signal_handler)
signal.signal(signal.SIGTERM, _signal_handler)


# =============================================================================
# Device Discovery & Virtual Wheel Setup
# =============================================================================

def find_touchpad_device() -> tuple[str | None, str | None]:
    """Locate the first touchpad `/dev/input/event*` device from `/proc/bus/input/devices`."""
    try:
        with open("/proc/bus/input/devices", "r", encoding="utf-8") as f:
            lines = f.readlines()

        current_name = ""
        for line in lines:
            if "Name=" in line:
                current_name = line.strip()
            if "Handlers=" in line and (
                "touchpad" in current_name.lower() or "synaptics" in current_name.lower()
            ):
                for ev in re.findall(r"event\d+", line):
                    dev_path = f"/dev/input/{ev}"
                    if os.path.exists(dev_path):
                        return dev_path, current_name
    except Exception as exc:
        print(f"Error searching input devices: {exc}", file=sys.stderr)
    return None, None


def get_abs_limits(fd: int, axis: int) -> tuple[int, int]:
    """Query `(min, max)` bounds for an absolute axis via `EVIOCGABS`."""
    try:
        buf = bytearray(24)
        fcntl.ioctl(fd, _eviocgabs(axis), buf)
        _, min_val, max_val, _, _, _ = struct.unpack("iiiiii", buf)
        return min_val, max_val
    except Exception:
        return 0, 1000


def create_uinput_device() -> int:
    """Create and register a virtual mouse-wheel uinput device."""
    uinput_fd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
    fcntl.ioctl(uinput_fd, UI_SET_EVBIT, EV_SYN)
    fcntl.ioctl(uinput_fd, UI_SET_EVBIT, EV_REL)
    fcntl.ioctl(uinput_fd, UI_SET_RELBIT, REL_WHEEL)
    fcntl.ioctl(uinput_fd, UI_SET_RELBIT, REL_WHEEL_HI_RES)

    device_name = b"TouchpadEdgeScrollWheel".ljust(80, b"\x00")
    setup_struct = struct.pack("HHHH80sI", 0x03, 0x1234, 0x5679, 0x01, device_name, 0)
    fcntl.ioctl(uinput_fd, UI_DEV_SETUP, setup_struct)
    fcntl.ioctl(uinput_fd, UI_DEV_CREATE)
    return uinput_fd


def send_scroll(uinput_fd: int, direction: int) -> None:
    """Emit a paired standard + hi-res vertical wheel event (`1` = up, `-1` = down)."""
    events = (
        struct.pack(EVENT_STRUCT_FMT, 0, 0, EV_REL, REL_WHEEL, direction),
        struct.pack(EVENT_STRUCT_FMT, 0, 0, EV_REL, REL_WHEEL_HI_RES, direction * 120),
        struct.pack(EVENT_STRUCT_FMT, 0, 0, EV_SYN, SYN_REPORT, 0),
    )
    os.write(uinput_fd, b"".join(events))


# =============================================================================
# Touch State & Edge Evaluation
# =============================================================================

def _compute_scroll_direction(
    slots: dict[int, dict[str, int]],
    is_touch: bool,
    is_doubletap: bool,
    min_y: int,
    max_y: int,
    top_edge_limit: float,
    bottom_edge_limit: float,
) -> int:
    """Return `1` (up), `-1` (down), or `0` (idle) based on active edge touches."""
    active_touches = [s for s in slots.values() if s.get("tracking_id", -1) >= 0]
    finger_count = len(active_touches)

    if REQUIRE_TWO_FINGERS:
        should_check = is_doubletap or finger_count >= 2
    else:
        should_check = is_touch or finger_count >= 1

    if not (should_check and (active_touches or is_touch)):
        return 0

    midpoint_y = (min_y + max_y) / 2
    for touch in active_touches:
        y = touch.get("y", midpoint_y)
        if y <= top_edge_limit:
            return 1 if NATURAL_SCROLL else -1
        if y >= bottom_edge_limit:
            return -1 if NATURAL_SCROLL else 1
    return 0


# =============================================================================
# Main Daemon Loop
# =============================================================================

def main() -> None:
    dev_path, dev_name = find_touchpad_device()
    if not dev_path:
        print("Error: Could not find a touchpad input device.", file=sys.stderr)
        sys.exit(1)

    print(f"Opening touchpad: {dev_name} ({dev_path})")
    try:
        pad_fd = os.open(dev_path, os.O_RDONLY | os.O_NONBLOCK)
    except PermissionError:
        print(
            f"Error: Permission denied reading {dev_path}. Ensure your user is in the 'input' group.",
            file=sys.stderr,
        )
        sys.exit(1)

    min_y, max_y = get_abs_limits(pad_fd, ABS_MT_POSITION_Y)
    if max_y <= min_y:
        min_y, max_y = get_abs_limits(pad_fd, ABS_Y)

    y_range = max_y - min_y
    top_edge_limit = min_y + (y_range * EDGE_THRESHOLD_PERCENT / 100.0)
    bottom_edge_limit = max_y - (y_range * EDGE_THRESHOLD_PERCENT / 100.0)
    print(
        f"Touchpad Y range: [{min_y} - {max_y}] | "
        f"Top edge: <= {top_edge_limit:.0f} | Bottom edge: >= {bottom_edge_limit:.0f}"
    )

    uinput_fd = create_uinput_device()
    print("Virtual scroll device created successfully.")

    current_slot = 0
    slots: dict[int, dict[str, int]] = {}
    is_doubletap = False
    is_touch = False

    active_scroll_dir = 0
    lock = threading.Lock()

    def scroll_worker() -> None:
        while running:
            with lock:
                s_dir = active_scroll_dir
            if s_dir != 0:
                send_scroll(uinput_fd, s_dir)
            time.sleep(SCROLL_INTERVAL_SEC)

    worker = threading.Thread(target=scroll_worker, daemon=True)
    worker.start()

    read_buf = bytearray()
    print("Daemon running. Move finger to the top/bottom edge of the touchpad to trigger endless scroll.")

    try:
        while running:
            readable, _, _ = select.select([pad_fd], [], [], 0.1)
            if not readable:
                continue

            try:
                chunk = os.read(pad_fd, 1024)
                if not chunk:
                    break
                read_buf.extend(chunk)
            except (BlockingIOError, InterruptedError):
                continue

            while len(read_buf) >= EVENT_SIZE:
                ev_data = read_buf[:EVENT_SIZE]
                read_buf = read_buf[EVENT_SIZE:]
                _, _, ev_type, ev_code, ev_val = struct.unpack(EVENT_STRUCT_FMT, ev_data)

                if ev_type == EV_KEY:
                    if ev_code == BTN_TOUCH:
                        is_touch = bool(ev_val)
                    elif ev_code == BTN_TOOL_DOUBLETAP:
                        is_doubletap = bool(ev_val)

                elif ev_type == EV_ABS:
                    if ev_code == ABS_MT_SLOT:
                        current_slot = ev_val
                    elif ev_code == ABS_MT_TRACKING_ID:
                        slots.setdefault(current_slot, {"tracking_id": -1, "x": 0, "y": 0})["tracking_id"] = ev_val
                    elif ev_code == ABS_MT_POSITION_Y:
                        slots.setdefault(current_slot, {"tracking_id": 0, "x": 0, "y": 0})["y"] = ev_val
                    elif ev_code == ABS_Y:
                        slots.setdefault(0, {"tracking_id": 0, "x": 0, "y": 0})["y"] = ev_val

                elif ev_type == EV_SYN and ev_code == SYN_REPORT:
                    new_dir = _compute_scroll_direction(
                        slots, is_touch, is_doubletap, min_y, max_y, top_edge_limit, bottom_edge_limit
                    )
                    with lock:
                        active_scroll_dir = new_dir

    finally:
        with lock:
            active_scroll_dir = 0
        time.sleep(0.05)
        try:
            fcntl.ioctl(uinput_fd, UI_DEV_DESTROY)
            os.close(uinput_fd)
        except Exception:
            pass
        os.close(pad_fd)
        print("Daemon stopped cleanly.")


if __name__ == "__main__":
    main()

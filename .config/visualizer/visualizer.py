#!/usr/bin/env python3
"""
Audio Visualizer Widget — Hyprland / ii.

Renders real-time PipeWire spectrum bars from `cava` inside a transparent
GTK3 + Cairo frosted-glass dock window.
"""

import colorsys
import math
import os
import signal
import subprocess
import sys
import tempfile
import threading

import cairo
import gi

gi.require_version("Gtk", "3.0")
from gi.repository import Gdk, GLib, Gtk

# =============================================================================
# Visual & Animation Configuration
# =============================================================================
BARS = 40            # Number of frequency bars
WIDTH = 640          # Window width (px)
HEIGHT = 150         # Window height (px)
FRAMERATE = 60       # Target FPS
CORNER_RADIUS = 18   # Rounded-corner radius (px)
INNER_PAD = 14       # Padding inside glass container (px)
BAR_GAP_RATIO = 0.22 # Gap between bars as a fraction of bar slot width

# Bar smoothing & peak-dot physics
RISE_SPEED = 0.30    # Lerp factor going UP   (0..1, higher = snappier)
FALL_SPEED = 0.18    # Lerp factor going DOWN (lower = smoother decay)
PEAK_HOLD = 50       # Frames to hold peak dot before dropping
PEAK_DROP = 0.012    # Peak dot drop per frame (0..1 normalized height)

# Palette
BG_COLOR = (0.04, 0.02, 0.12, 0.68)  # Frosted-glass dark-purple background
BORDER_ALPHA = 0.10                  # Highlight border opacity

# Bar gradient hues (HSV 0..1)
HUE_LEFT_TOP = 0.80  # Violet (top of bars)
HUE_LEFT_BOT = 0.65  # Blue-violet (base of bars)
HUE_SWEEP = 0.14     # Hue shift from leftmost to rightmost bar

# =============================================================================
# Cava Configuration Template
# =============================================================================
CAVA_CONFIG = """\
[general]
bars = {bars}
framerate = {fps}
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
"""


# =============================================================================
# Audio Visualizer Window
# =============================================================================
class AudioVisualizer(Gtk.Window):
    """Transparent GTK3 dock window that animates frequency bars from cava."""

    def __init__(self) -> None:
        super().__init__(type=Gtk.WindowType.TOPLEVEL)

        self._raw = [0.0] * BARS
        self._smooth = [0.0] * BARS
        self._peak = [0.0] * BARS
        self._hold = [0] * BARS
        self._lock = threading.Lock()

        self._setup_window()
        self._start_cava()
        GLib.timeout_add(1000 // FRAMERATE, self._tick)
        self.show_all()

    # -------------------------------------------------------------------------
    # Window & Cava Process Setup
    # -------------------------------------------------------------------------
    def _setup_window(self) -> None:
        self.set_title("audio-visualizer")
        self.set_decorated(False)
        self.set_resizable(False)
        self.set_default_size(WIDTH, HEIGHT)
        self.set_keep_below(True)
        self.set_skip_taskbar_hint(True)
        self.set_skip_pager_hint(True)
        self.set_app_paintable(True)
        self.set_type_hint(Gdk.WindowTypeHint.DOCK)

        screen = self.get_screen()
        visual = screen.get_rgba_visual()
        if visual and screen.is_composited():
            self.set_visual(visual)
        else:
            print("[visualizer] Warning: compositor not detected.", file=sys.stderr)

        self._da = Gtk.DrawingArea()
        self._da.connect("draw", self._on_draw)
        self.add(self._da)
        self.connect("destroy", self._cleanup)
        self.connect("key-press-event", self._on_key)

    def _start_cava(self) -> None:
        cfg = CAVA_CONFIG.format(bars=BARS, fps=FRAMERATE)
        tmp = tempfile.NamedTemporaryFile(
            mode="w", suffix=".ini", prefix="viz_cava_", delete=False
        )
        tmp.write(cfg)
        tmp.close()
        self._cava_cfg = tmp.name

        try:
            self._cava = subprocess.Popen(
                ["cava", "-p", self._cava_cfg],
                stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL,
                text=True,
                bufsize=1,
            )
        except FileNotFoundError:
            print("[visualizer] ERROR: 'cava' not found. Install: yay -S cava", file=sys.stderr)
            sys.exit(1)

        threading.Thread(target=self._cava_reader, daemon=True).start()

    # -------------------------------------------------------------------------
    # Audio Sampling & Frame Smoothing
    # -------------------------------------------------------------------------
    def _cava_reader(self) -> None:
        if self._cava.stdout is None:
            return
        for line in self._cava.stdout:
            line = line.strip()
            if not line:
                continue
            try:
                vals = [int(v) / 100.0 for v in line.split()]
                if len(vals) == BARS:
                    with self._lock:
                        self._raw = vals
            except (ValueError, IndexError):
                pass

    def _tick(self) -> bool:
        with self._lock:
            raw = list(self._raw)

        for i in range(BARS):
            target = raw[i]
            cur = self._smooth[i]
            speed = RISE_SPEED if target > cur else FALL_SPEED
            self._smooth[i] = cur + (target - cur) * speed

            if self._smooth[i] >= self._peak[i]:
                self._peak[i] = self._smooth[i]
                self._hold[i] = PEAK_HOLD
            elif self._hold[i] > 0:
                self._hold[i] -= 1
            else:
                self._peak[i] = max(0.0, self._peak[i] - PEAK_DROP)

        self._da.queue_draw()
        return True

    # -------------------------------------------------------------------------
    # Cairo Drawing Helpers
    # -------------------------------------------------------------------------
    @staticmethod
    def _rounded_rect(cr: cairo.Context, x: float, y: float, w: float, h: float, r: float) -> None:
        r = min(r, w / 2, h / 2)
        cr.new_path()
        cr.arc(x + r,     y + r,     r, math.pi,       1.5 * math.pi)
        cr.arc(x + w - r, y + r,     r, 1.5 * math.pi, 2.0 * math.pi)
        cr.arc(x + w - r, y + h - r, r, 0,             0.5 * math.pi)
        cr.arc(x + r,     y + h - r, r, 0.5 * math.pi, math.pi)
        cr.close_path()

    @staticmethod
    def _hue_rgb(hue: float, sat: float = 0.85, val: float = 1.0) -> tuple[float, float, float]:
        return colorsys.hsv_to_rgb(hue % 1.0, sat, val)

    def _draw_background(self, cr: cairo.Context, width: int, height: int) -> None:
        self._rounded_rect(cr, 0, 0, width, height, CORNER_RADIUS)
        cr.set_source_rgba(*BG_COLOR)
        cr.fill_preserve()

        cr.set_line_width(1.2)
        grad_border = cairo.LinearGradient(0, 0, width, height)
        grad_border.add_color_stop_rgba(0.0, 1, 1, 1, BORDER_ALPHA * 2.0)
        grad_border.add_color_stop_rgba(0.5, 1, 1, 1, BORDER_ALPHA * 0.5)
        grad_border.add_color_stop_rgba(1.0, 1, 1, 1, BORDER_ALPHA * 0.2)
        cr.set_source(grad_border)
        cr.stroke()

    def _draw_bars(self, cr: cairo.Context, width: int, height: int) -> None:
        usable_w = width - INNER_PAD * 2
        usable_h = height - INNER_PAD * 2
        slot = usable_w / BARS
        gap = slot * BAR_GAP_RATIO
        bar_w = slot - gap

        smooth = list(self._smooth)
        peaks = list(self._peak)

        for i, val in enumerate(smooth):
            t = i / max(1, BARS - 1)
            x = INNER_PAD + i * slot + gap / 2
            bh = max(2.0, val * usable_h)
            by = INNER_PAD + usable_h - bh

            r_t, g_t, b_t = self._hue_rgb(HUE_LEFT_TOP + t * HUE_SWEEP, 0.80, 1.00)
            r_b, g_b, b_b = self._hue_rgb(HUE_LEFT_BOT + t * HUE_SWEEP, 1.00, 0.55)
            alpha_scale = 0.4 + val * 0.6

            # Outer & inner glow halos
            for glow_exp, glow_a in ((bar_w * 0.55, 0.14), (bar_w * 0.25, 0.22)):
                gw = bar_w + glow_exp * 2
                gx = x - glow_exp
                glow = cairo.LinearGradient(gx, by, gx, by + bh)
                glow.add_color_stop_rgba(0.0, r_t, g_t, b_t, glow_a * alpha_scale)
                glow.add_color_stop_rgba(1.0, r_b, g_b, b_b, 0.0)
                cr.set_source(glow)
                self._rounded_rect(cr, gx, by, gw, bh, bar_w / 2)
                cr.fill()

            # Main vertical gradient bar
            bar_grad = cairo.LinearGradient(x, by, x, by + bh)
            bar_grad.add_color_stop_rgba(0.00, r_t, g_t, b_t, 0.95 * alpha_scale)
            bar_grad.add_color_stop_rgba(0.55, r_t, g_t, b_t, 0.82 * alpha_scale)
            bar_grad.add_color_stop_rgba(1.00, r_b, g_b, b_b, 0.55 * alpha_scale)
            cr.set_source(bar_grad)
            self._rounded_rect(cr, x, by, bar_w, bh, min(bar_w / 2, 5))
            cr.fill()

            # Bright top cap
            cap_h = min(bh, bar_w * 0.6)
            cr.set_source_rgba(r_t, g_t, b_t, 0.55 * alpha_scale)
            self._rounded_rect(cr, x, by, bar_w, cap_h, min(bar_w / 2, 5))
            cr.fill()

            # Floating peak dot
            pv = peaks[i]
            if pv > 0.03:
                py = INNER_PAD + usable_h - pv * usable_h - 2
                dot_alpha = min(1.0, pv * 2) * 0.90
                cr.set_source_rgba(r_t, g_t, b_t, dot_alpha)
                self._rounded_rect(cr, x, py, bar_w, 2.5, 1.2)
                cr.fill()

    def _on_draw(self, widget: Gtk.DrawingArea, cr: cairo.Context) -> bool:
        width = widget.get_allocated_width()
        height = widget.get_allocated_height()

        cr.set_operator(cairo.OPERATOR_CLEAR)
        cr.paint()
        cr.set_operator(cairo.OPERATOR_OVER)

        self._draw_background(cr, width, height)
        self._draw_bars(cr, width, height)
        return False

    # -------------------------------------------------------------------------
    # Input & Cleanup
    # -------------------------------------------------------------------------
    def _on_key(self, widget: Gtk.Widget, event: Gdk.EventKey) -> None:
        if event.keyval in (Gdk.KEY_q, Gdk.KEY_Escape):
            self._cleanup()

    def _cleanup(self, *_: object) -> None:
        if hasattr(self, "_cava"):
            try:
                self._cava.terminate()
            except Exception:
                pass
        if hasattr(self, "_cava_cfg"):
            try:
                os.unlink(self._cava_cfg)
            except Exception:
                pass
        Gtk.main_quit()


def main() -> None:
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    AudioVisualizer()
    Gtk.main()


if __name__ == "__main__":
    main()

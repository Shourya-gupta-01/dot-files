#version 440
// Day/night grading for wallpaper-wallsflow-com.mp4 (pixel art window scene).
// Sky is re-coloured with a gradient map (keeps the cloud shapes), the city gets daylight or goes dark with
// its lights on, the room is lit by the window by day and by the monitor/phone at night.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 vidScale;
    vec4 zen;        // sky top
    vec4 hor;        // sky near the horizon
    vec4 cShade;     // cloud shadow side
    vec4 cLit;       // cloud lit side
    vec4 skyMul;     // rgb multiplier on the original sky, a = origW (how much of the original sky)
    vec4 cityMul;    // rgb, a = desaturation
    vec4 intMul;     // rgb, a = desaturation
    vec4 winAdd;     // rgb added where daylight falls, a = how much the window light boosts
    vec4 misc;       // x = city lights on, y = monitor glow, z = stars, w = window activity (by hour)
    vec4 clock;      // desk clock digits HHMM, x < 0 = keep the clock as drawn in the video
    vec4 blinds;     // x = how far the window blinds are down (0 open .. 1 closed, focus mode), y = time in seconds (rain), z = focus pose on, w = hand frame 0..9 (6-9 = putting the phone down)
    vec4 weather;    // x = rain 0..1, y = clouds 0..1, z = fog 0..1, w = lightning flash 0..1 (real weather, cute-weather)
    vec4 acTemp;     // x = live temperature C, y > 0.5 enables live AC readout
};
layout(binding = 1) uniform sampler2D src;
layout(binding = 2) uniform sampler2D mask;    // nearest: r sky, g outside, b lights
layout(binding = 3) uniform sampler2D light;   // linear: r daylight, g monitor glow, b city bloom
layout(binding = 4) uniform sampler2D pose;    // nearest, 400x2250: the girl with her phone put down (focus mode), ten frames stacked; a = replace

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// 3x5 pixel digits, one bit per pixel, top-left first
float glyph(float d) {
    if (d < 0.5) return 31599.0;
    if (d < 1.5) return 11415.0;
    if (d < 2.5) return 29671.0;
    if (d < 3.5) return 29647.0;
    if (d < 4.5) return 23497.0;
    if (d < 5.5) return 31183.0;
    if (d < 6.5) return 31215.0;
    if (d < 7.5) return 29257.0;
    if (d < 8.5) return 31727.0;
    return 31695.0;
}
float digitPx(float d, vec2 q) {   // q = pixel inside the 3x5 box
    if (q.x < 0.0 || q.x > 2.0 || q.y < 0.0 || q.y > 4.0) return 0.0;
    float bit = 14.0 - (q.y * 3.0 + q.x);
    return mod(floor(glyph(d) / floor(exp2(bit) + 0.5)), 2.0);
}
// The little clock on the desk, redrawn with the real time. a = native art pixel (400x225).
// The case is 3 px wider than in the video so any HH:MM fits; the right half sits 1 px higher (perspective).
void deskClock(vec2 a, inout vec3 c, inout float lb) {
    if (a.x < 173.0 || a.x > 195.0 || a.y < 154.0 || a.y > 164.0) return;
    if (a.x < 176.0) {                                        // wider case: rim, side, shelf highlight
        c = a.y < 155.0 ? vec3(0.455, 0.322, 0.353) : (a.y < 164.0 ? vec3(0.204, 0.165, 0.173) : vec3(0.643, 0.302, 0.396));
        lb = 0.0;
        return;
    }
    float top = a.x < 188.0 ? 155.0 : 154.0;
    float bot = a.x < 187.0 ? 162.0 : (a.x < 193.0 ? 161.0 : 160.0);
    if (a.x < 177.0 || a.y < top || a.y > bot) return;
    float y = a.y - (a.x < 188.0 ? 156.0 : 155.0);
    float on = digitPx(clock.x, vec2(a.x - 178.0, y)) + digitPx(clock.y, vec2(a.x - 182.0, y))
             + digitPx(clock.z, vec2(a.x - 188.0, y)) + digitPx(clock.w, vec2(a.x - 192.0, y));
    if (a.x == 186.0 && (a.y == 157.0 || a.y == 159.0)) on = 1.0;
    c = on > 0.5 ? vec3(0.345, 0.451, 0.718) : vec3(0.067, 0.067, 0.075);
    lb = on > 0.5 ? 1.0 : 0.0;
}

// Live outdoor temperature on the AC unit display (top-left), replacing the static 25°C.
void acDisplay(vec2 a, inout vec3 c, inout float lb) {
    if (a.x < 91.0 || a.x > 103.0 || a.y < 4.0 || a.y > 11.0) return;
    float baseY = 5.0 + floor((a.x - 91.0) / 4.0);
    if (a.y < baseY || a.y > baseY + 4.0) return;
    float dy = a.y - baseY;
    float t = clamp(floor(acTemp.x + 0.5), -9.0, 99.0);
    float absT = abs(t);
    float tens = floor(absT / 10.0);
    float ones = mod(absT, 10.0);
    float on = 0.0;
    if (a.x <= 93.0) {
        if (t < 0.0) on = (dy == 2.0 && a.x >= 91.0 && a.x <= 93.0) ? 1.0 : 0.0;
        else if (tens >= 1.0) on = digitPx(tens, vec2(a.x - 91.0, dy));
    } else if (a.x >= 95.0 && a.x <= 97.0) {
        on = digitPx(ones, vec2(a.x - 95.0, dy));
    } else if (a.x == 99.0 && dy == 0.0) {
        on = 1.0;
    } else if (a.x >= 101.0 && a.x <= 103.0) {
        float dx = a.x - 101.0;
        on = (dy == 0.0 || dy == 4.0 || dx == 0.0) ? 1.0 : 0.0;
    }
    c = on > 0.5 ? vec3(0.204, 0.373, 0.608) : vec3(0.204, 0.165, 0.200);
    lb = on > 0.5 ? 1.0 : 0.0;
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec3 c = texture(src, uv).rgb;
    vec2 vp = 0.5 + (uv - 0.5) * vidScale;
    vec3 m = texture(mask, vp).rgb;
    vec3 L = texture(light, vp).rgb;
    float lb = m.b;
    bool posed = false;
    if (blinds.z > 0.5) {
        vec4 p = texture(pose, vec2(vp.x, (vp.y + floor(blinds.w + 0.5)) / 10.0));
        if (p.a > 0.5) { c = p.rgb; posed = true; }
    }
    if (clock.x >= 0.0) deskClock(floor(vp * vec2(400.0, 225.0)), c, lb);
    if (acTemp.y > 0.5) acDisplay(floor(vp * vec2(400.0, 225.0)), c, lb);
    float l = dot(c, vec3(0.3, 0.59, 0.11));
    float lights = misc.x;
    vec3 col;

    if (m.r > 0.5) {
        float t = clamp((c.r - 0.40) / 0.47, 0.0, 1.0);
        float gy = floor(clamp((vp.y - 0.04) / 0.6, 0.0, 1.0) * 6.0) / 5.0;   // banded like pixel-art skies
        vec3 base = mix(zen.rgb, hor.rgb, gy);
        vec3 cloud = mix(cShade.rgb, cLit.rgb, smoothstep(0.3, 1.0, t));
        vec3 g = mix(base, cloud, smoothstep(0.12, 0.45, t));
        col = mix(g, c * skyMul.rgb, skyMul.a);
        vec2 cell = floor(vp * vec2(400.0, 225.0));
        float hs = hash(cell);
        if (hs > 0.992 && t < 0.2 && gy < 0.75)
            col += misc.z * (1.0 - weather.y) * (0.35 + 0.65 * fract(hs * 37.0)) * vec3(0.9, 0.9, 1.0) * (1.0 - gy);
        float sl = dot(col, vec3(0.3, 0.59, 0.11));                                          // clouds: a flatter, greyer, dimmer sky
        col = mix(col, vec3(sl) * vec3(0.86, 0.88, 0.96) * 0.85, weather.y * 0.65);
    } else if (m.g > 0.5) {
        vec3 f = mix(c, vec3(l), cityMul.a) * cityMul.rgb;
        col = f;
        if (lb > 0.95) {
            bool warmWin = c.r > c.b + 0.25 && c.g > c.b + 0.05;
            vec3 off = warmWin ? mix(vec3(l * 0.5), vec3(0.30, 0.34, 0.44), 0.5) * cityMul.rgb : f;
            col = mix(off, c * 1.08, lights);
        } else if (lb > 0.07 && lb < 0.5) {
            float th = (lb * 255.0 - 20.0) / 100.0;
            float pick = fract(th * 7.3);
            vec3 wc = pick < 0.45 ? vec3(0.96, 0.62, 0.36) : (pick < 0.8 ? vec3(0.96, 0.80, 0.50) : vec3(0.92, 0.86, 0.70));
            if (th < lights * misc.w) col = wc;
        }
        col += L.b * vec3(1.0, 0.62, 0.45) * lights * 0.30;
        col *= 1.0 - weather.y * 0.18;
    } else {
        vec2 a = floor(vp * vec2(400.0, 225.0));
        bool girlOnShelf = (a.x >= 352.0 && a.x <= 356.0 && a.y >= 87.0)
                        || (a.x >= 337.0 && a.x <= 356.0 && a.y >= 91.0)
                        || (a.x >= 331.0 && a.x <= 356.0 && a.y >= 96.0)
                        || (a.x >= 331.0 && a.y >= 116.0)
                        || (a.x >= 357.0 && a.y >= 98.0)
                        || (!posed && ((a.x <= 305.0 && a.y >= 125.0)
                                    || (a.y >= 135.0 && a.x <= 305.0 + (a.y - 135.0))
                                    || (a.y >= 139.0 && a.x >= 330.0 - (a.y - 139.0))));
        bool onShelf = a.x >= 299.0 && a.x <= 376.0 && a.y >= 81.0 && a.y <= 145.0 && !girlOnShelf;
        if (onShelf) {
            vec3 ci = mix(c, vec3(l), intMul.a * 0.5);
            vec3 baseShelf = max(intMul.rgb, vec3(0.58, 0.54, 0.62));
            col = ci * baseShelf * (1.0 + winAdd.a * L.r) + winAdd.rgb * L.r;
            vec3 mon = vec3(0.45, 0.65, 1.5);
            col += ci * L.g * mon * misc.y + L.g * L.g * mon * misc.y * 0.04;

            // Showcase LED lighting inside the upper (y 84..112) and lower (y 118..143) display bays
            bool inBay = a.x >= 302.0 && a.x <= 356.0 && ((a.y >= 84.0 && a.y <= 112.0) || (a.y >= 118.0 && a.y <= 143.0));
            bool onTrim = (a.x >= 299.0 && a.x <= 359.0) && !inBay;
            float lampPow = 0.45 + 0.55 * max(lights, misc.y);
            if (inBay) {
                float topY = a.y <= 112.0 ? 84.0 : 118.0;
                float dy = a.y - topY;
                float edgeX = 1.0 - smoothstep(18.0, 27.0, abs(a.x - 329.0));
                float falloff = exp(-dy * 0.095) * (0.55 + 0.45 * edgeX);
                vec3 warm = vec3(1.0, 0.85, 0.64);
                bool stripPx = dy < 0.5 && a.x >= 304.0 && a.x <= 354.0;
                col += ci * warm * (0.95 * falloff * lampPow) + warm * (0.14 * falloff * lampPow);
                if (stripPx) col = mix(col, vec3(1.0, 0.93, 0.80), 0.72 * lampPow);
            } else if (onTrim) {
                col += ci * vec3(1.0, 0.84, 0.62) * (0.22 * lampPow);
            }

            bool phone = !posed && lb > 0.5 && lb < 0.7 && c.b > c.r + 0.12 && c.b > 0.45;
            if (lb > 0.95 || phone) col = c;
            col *= 1.0 - weather.y * 0.08 * (1.0 - misc.y);
        } else {
            col = c;
        }
    }
    // outside the window: fog, rain and lightning
    if (m.r > 0.5 || m.g > 0.5) {
        vec3 haze = mix(hor.rgb, vec3(0.75, 0.76, 0.82), 0.5) * (0.55 + 0.45 * (1.0 - misc.x * 0.5));
        float far = m.r > 0.5 ? 1.0 : 0.75;
        col = mix(col, haze, weather.z * 0.6 * far);
        col += weather.w * vec3(0.55, 0.58, 0.75) * (m.r > 0.5 ? 0.9 : 0.45);
        if (weather.x > 0.01) {
            vec2 a = floor(vp * vec2(400.0, 225.0));
            float lane = a.x + floor(a.y / 6.0);                     // drops fall slightly slanted
            float h1 = hash(vec2(lane, 7.0)), sp = 0.8 + 0.5 * h1;
            float cyc = a.y / 225.0 * 3.0 - blinds.y * sp * 1.4 + h1 * 10.0;      // three drops per column, each its own speed
            float on = step(1.0 - weather.x * 0.45, hash(vec2(lane, floor(cyc))));
            if (on > 0.5 && fract(cyc) < 0.05) col = mix(col, vec3(0.72, 0.80, 0.95), 0.5);
        }
    }
    // window blinds (focus mode): slats inside the window, following its perspective (top edge slopes, bottom is flat)
    if (blinds.x > 0.001 && (m.r > 0.5 || m.g > 0.5)) {
        vec2 a = floor(vp * vec2(400.0, 225.0));
        float top = 0.2267 * a.x - 17.37 - 1.0, bot = 150.0 - 0.03 * a.x;
        float v = (a.y - top) / max(1.0, bot - top);
        if (v < blinds.x) {
            float n = 26.0, k = fract(v * n), edge = (blinds.x - v) * n;
            vec3 slat = k < 0.72 ? vec3(0.93, 0.80, 0.85) : (k < 0.86 ? vec3(0.80, 0.62, 0.71) : vec3(0.62, 0.45, 0.56));
            if (edge < 1.0) slat = vec3(0.86, 0.66, 0.76);                       // the bottom rail
            vec3 room = slat * intMul.rgb * 1.08;                                 // lit like the room around it
            room += c * 0.10 * (1.0 - smoothstep(0.6, 0.72, k));                  // a little of the outside glows through the slats
            col = mix(col, room, 0.97);
        }
    }
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0) * qt_Opacity;
}

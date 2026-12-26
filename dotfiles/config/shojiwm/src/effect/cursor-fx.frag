uniform float cursor_mode;
uniform vec2 cursor_origin;
uniform vec2 cursor_extent;
uniform vec2 cursor_pos;
uniform vec2 cursor_raw;
uniform float cursor_hot;
// Hover state weights (0..1, eased) from the cursor shape the client asks for.
uniform float cursor_click;
uniform float cursor_grab;
uniform float cursor_press;
uniform float cursor_resize;
uniform float cursor_split;
uniform float cursor_text;
uniform float cursor_off;
uniform vec2 cursor_axis;

float fx_smin(float a, float b, float k) {
    float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
    return mix(b, a, h) - k * h * (1.0 - h);
}
float fx_box(vec2 p, vec2 c, vec2 hs, float r) {
    vec2 q = abs(p - c) - hs + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
float fx_seg(vec2 p, vec2 a, vec2 b, float r) {
    vec2 pa = p - a, ba = b - a;
    float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * h) - r;
}
float fx_ell(vec2 p, vec2 c, vec2 ax, vec2 ab) {
    vec2 d = p - c;
    vec2 q = vec2(dot(d, ax), dot(d, vec2(-ax.y, ax.x))) / ab;
    return (length(q) - 1.0) * min(ab.x, ab.y);
}
// A shape fades out by shrinking as its weight drops.
float fx_on(float sd, float w) { return sd + (1.0 - w) * 9.0; }
float fx_ibeam(vec2 p, vec2 c, float h, float w) {
    float s = h * 0.42;
    return min(fx_seg(p, c - vec2(0.0, h), c + vec2(0.0, h), w),
               min(fx_seg(p, c + vec2(-s, -h), c + vec2(s, -h), w), fx_seg(p, c + vec2(-s, h), c + vec2(s, h), w)));
}
float fx_chev(vec2 p, vec2 tip, vec2 ax, float s, float w) {
    vec2 n = vec2(-ax.y, ax.x);
    return min(fx_seg(p, tip, tip - ax * s + n * s, w), fx_seg(p, tip, tip - ax * s - n * s, w));
}
float fx_arrows(vec2 p, vec2 c, vec2 ax, float len, float w) {
    vec2 a = c - ax * len, b = c + ax * len;
    return min(fx_seg(p, a, b, w), min(fx_chev(p, b, ax, 4.5, w), fx_chev(p, a, -ax, 4.5, w)));
}

vec4 shader_main(EffectContext effect) {
    vec4 base = texture2D(tex, effect.texture_uv);
    if (cursor_mode < 0.5) return base;
    vec2 p = cursor_origin + effect.texture_uv * cursor_extent;
    vec2 ax = cursor_axis;
    float press = cursor_press;
    vec3 grey = vec3(0.55, 0.56, 0.62);
    vec3 color;
    float sd;
    float alpha = 1.0;
    float glow;
    // Second layer: a crisp dot or sign drawn over the body.
    float sd2 = 1e3;
    vec3 color2 = vec3(1.0);
    if (cursor_mode < 1.5) {
        // Liquid drop: the lagging body is pulled toward the real pointer.
        float a = length(p - cursor_pos) - 13.0;
        float b = length(p - cursor_raw) - 4.0;
        sd = fx_smin(b, a, 14.0);
        color = mix(vec3(1.0, 0.6, 0.84), vec3(0.48, 0.36, 1.0), clamp(length(p - cursor_raw) / 28.0, 0.0, 1.0));
        alpha = 0.85;
        // Clickable: spreads into a soft pad under the pointer, the dot stays on the hotspot.
        sd = mix(sd, fx_box(p, cursor_pos, vec2(16.0), 11.0), cursor_click);
        alpha = mix(alpha, 0.3, cursor_click);
        sd2 = fx_on(length(p - cursor_raw) - 3.5, cursor_click);
        color2 = vec3(1.0, 0.78, 0.92);
        // Draggable: opens into a paw of four droplets that close while held.
        float sats = 1e3;
        float dist = mix(20.0, 9.0, press);
        for (int i = 0; i < 4; i++) {
            float an = 0.785 + float(i) * 1.5708;
            sats = min(sats, length(p - cursor_pos - dist * vec2(cos(an), sin(an))) - 4.0);
        }
        sd = mix(sd, fx_smin(fx_smin(length(p - cursor_pos) - mix(14.0, 10.0, press), sats, 7.0), b, 10.0), cursor_grab);
        // Resize and splitters: a dumbbell along the drag axis, near the hotspot.
        vec2 cr = mix(cursor_pos, cursor_raw, 0.7);
        float bell = fx_smin(fx_seg(p, cr - ax * 13.0, cr + ax * 13.0, 2.5),
                             min(length(p - cr - ax * 15.0) - 6.0, length(p - cr + ax * 15.0) - 6.0), 5.0);
        sd = mix(sd, bell, clamp(cursor_resize + cursor_split, 0.0, 1.0));
        // Text: an I-beam exactly on the hotspot, selection needs precision.
        sd = mix(sd, fx_ibeam(p, cursor_raw, 11.0, 1.6), cursor_text);
        sd = mix(sd, length(p - mix(cursor_pos, cursor_raw, 0.5)) - 7.0, cursor_off);
        color = mix(color, grey, cursor_off);
        alpha *= mix(1.0, 0.6, cursor_off);
        glow = exp(-max(sd, 0.0) / 9.0) * 0.4;
    } else {
        // Ring: widens and turns mint over windows and panels.
        // A dot on the real pointer keeps clicks precise inside the lagging ring.
        float rr = mix(15.0, 30.0, cursor_hot);
        vec2 d = p - cursor_pos;
        float ring = abs(length(d) - rr) - 1.2;
        float dot_sd = length(p - cursor_raw) - 3.0;
        // Clickable: a frame around a pad under the pointer.
        sd = mix(ring, abs(fx_box(p, cursor_pos, vec2(18.0), 12.0)) - 1.3, cursor_click);
        // Draggable: four corner brackets that pull in while held.
        float s = mix(15.0, 10.0, press);
        float brackets = max(abs(fx_box(p, cursor_pos, vec2(s), 4.0)) - 1.4, s * 0.45 - min(abs(d.x), abs(d.y)));
        sd = mix(sd, brackets, cursor_grab);
        // Window edges: an ellipse along the axis with arrows at its ends.
        vec2 cr = mix(cursor_pos, cursor_raw, 0.7);
        float ellipse = min(abs(fx_ell(p, cr, ax, vec2(20.0, 9.0))) - 1.2,
                            min(fx_chev(p, cr + ax * 28.0, ax, 5.0, 1.2), fx_chev(p, cr - ax * 28.0, -ax, 5.0, 1.2)));
        sd = mix(sd, ellipse, cursor_resize);
        sd = mix(sd, fx_ibeam(p, cursor_raw, 11.0, 1.2), cursor_text);
        float ang = atan(d.y, d.x);
        sd = mix(sd, max(ring, (abs(fract(ang / 6.2832 * 14.0) - 0.5) - 0.22) * rr * 0.45), cursor_off);
        // Splitters keep the ring and swap the dot for a double arrow.
        sd2 = min(fx_on(dot_sd, 1.0 - max(cursor_text, cursor_split)), fx_on(fx_arrows(p, cursor_raw, ax, 7.0, 1.2), cursor_split));
        color = mix(mix(vec3(1.0), vec3(0.49, 1.0, 0.77), cursor_hot), grey, cursor_off);
        color2 = color;
        glow = exp(-max(sd, 0.0) / 6.0) * 0.25;
    }
    float fill = 1.0 - smoothstep(-0.8, 0.8, sd);
    float a = clamp(fill + glow * (1.0 - fill), 0.0, 1.0) * alpha;
    float a2 = 1.0 - smoothstep(-0.8, 0.8, sd2);
    vec3 rgb = base.rgb * (1.0 - a) + color * a * base.a;
    rgb = rgb * (1.0 - a2) + color2 * a2 * base.a;
    return vec4(rgb, base.a);
}

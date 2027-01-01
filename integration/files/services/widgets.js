.pragma library

// Pure helpers of the desktop widgets (tests/host.test.js runs them in node).
// Colors are { r, g, b } with 0-1 channels, as QML colors are

function _linear(v) {
    return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
}

function luminance(c) {
    return 0.2126 * _linear(c.r) + 0.7152 * _linear(c.g) + 0.0722 * _linear(c.b);
}

function contrast(a, b) {
    const x = luminance(a), y = luminance(b);
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
}

// `a` with a share `t` of `b`
function mix(a, b, t) {
    return {
        r: a.r + (b.r - a.r) * t,
        g: a.g + (b.g - a.g) * t,
        b: a.b + (b.b - a.b) * t
    };
}

const WHITE = { r: 1, g: 1, b: 1 };
const BLACK = { r: 0, g: 0, b: 0 };

// The lowest contrast of `ink` on `surface` at `alpha`, whatever the
// wallpaper behind it: the extremes are pure black and pure white
function worstContrast(ink, surface, alpha) {
    return Math.min(contrast(ink, mix(BLACK, surface, alpha)), contrast(ink, mix(WHITE, surface, alpha)));
}

// `ink` itself when it reads on the surface, else the closest shade towards
// the theme's text, then towards black or white, that does. A theme made by
// the user can hold any colors
function readable(ink, text, surface, alpha, target) {
    if (worstContrast(ink, surface, alpha) >= target)
        return ink;
    const end = worstContrast(WHITE, surface, alpha) >= worstContrast(BLACK, surface, alpha) ? WHITE : BLACK;
    for (const goal of [text, end]) {
        for (let t = 0.1; t < 1.001; t += 0.1) {
            const c = mix(ink, goal, Math.min(1, t));
            if (worstContrast(c, surface, alpha) >= target)
                return c;
        }
    }
    return end;
}

function _overlaps(a, b, gap) {
    return a.x < b.x + b.w + gap && b.x < a.x + a.w + gap && a.y < b.y + b.h + gap && b.y < a.y + a.h + gap;
}

// Top-left corner for a w×h widget in a W×H area, clear of `taken` ({ x, y,
// w, h }): down the left edge (or the right one), then the next column. The
// middle when nothing is free: it can be dragged from there
function findSpot(w, h, side, taken, W, H, margin, gap) {
    const columns = [margin].concat(taken.map(t => side === "right" ? W - t.x + gap : t.x + t.w + gap)).sort((a, b) => a - b);
    for (const column of columns) {
        const x = side === "right" ? W - column - w : column;
        if (x < margin || x + w > W - margin)
            continue;
        const rows = [margin].concat(taken.map(t => t.y + t.h + gap)).sort((a, b) => a - b);
        for (const y of rows) {
            if (y + h <= H - margin && !taken.some(t => _overlaps({ x: x, y: y, w: w, h: h }, t, gap - 1)))
                return { x: x, y: y };
        }
    }
    return { x: Math.max(0, Math.round((W - w) / 2)), y: Math.max(0, Math.round((H - h) / 2)) };
}

// Positions are stored as a share (0-1) of the room left by the widget, so
// they stay on screen on any monitor and at any size
function toShare(pos, size, room) {
    const free = room - size;
    return free <= 0 ? 0 : Math.max(0, Math.min(1, pos / free));
}

function fromShare(share, size, room) {
    const s = Number(share);
    return Math.round(Math.max(0, room - size) * (s >= 0 && s <= 1 ? s : 0));
}

// Snaps `pos` to the margin, the edges of the others and the middle
function snap(pos, size, room, edges, margin, gap, reach) {
    const targets = [margin, room - margin - size, (room - size) / 2];
    for (const e of edges)
        targets.push(e.from, e.to - size, e.to + gap, e.from - gap - size);
    let best = pos, distance = reach;
    for (const t of targets) {
        if (t >= 0 && t + size <= room && Math.abs(t - pos) < distance) {
            best = t;
            distance = Math.abs(t - pos);
        }
    }
    return Math.round(Math.max(0, Math.min(Math.max(0, room - size), best)));
}

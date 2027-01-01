// node --test tests/host.test.js
"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const os = require("node:os");
const vm = require("node:vm");

const lib = {};
vm.runInNewContext(fs.readFileSync(path.join(__dirname, "../integration/files/services/widgets.js"), "utf8").replace(/^\.pragma.*$/m, ""), lib);
const hex = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });

const themes = {
    "made up: saturated": { background: "#ff0055", text: "#ff8800", subtext: "#cc2200", accent: "#ff00ff", error: "#ff0000", warning: "#ffaa00", success: "#00ff00" },
    "made up: pale": { background: "#fffbe8", text: "#d8c890", subtext: "#eee0b0", accent: "#ffe066", error: "#ffb0b0", warning: "#fff0a0", success: "#c0ffc0" },
    "made up: grey": { background: "#777777", text: "#888888", subtext: "#808080", accent: "#7a7a7a", error: "#907070", warning: "#909070", success: "#709070" }
};
for (const dir of [path.join(process.env.DOTS ?? path.join(os.homedir(), ".lyne-dots"), ".data/themes"), path.join(os.homedir(), ".local/themes")]) {
    if (!fs.existsSync(dir)) continue;
    for (const f of fs.readdirSync(dir).filter(f => f.endsWith(".json"))) {
        const theme = JSON.parse(fs.readFileSync(path.join(dir, f), "utf8"));
        themes[f] = theme.palette;
    }
}

test("text reads on the card in every theme, over any wallpaper", t => {
    let fixed = 0;
    for (const [name, p] of Object.entries(themes)) {
        for (const [key, target] of [["text", 4.5], ["subtext", 4.5], ["error", 4.5], ["accent", 4.5], ["accent", 3], ["warning", 3], ["success", 3]]) {
            const ink = lib.readable(hex(p[key]), hex(p.text), hex(p.background), 0.88, target);
            const got = lib.worstContrast(ink, hex(p.background), 0.88);
            const best = Math.max(lib.worstContrast({ r: 0, g: 0, b: 0 }, hex(p.background), 0.88), lib.worstContrast({ r: 1, g: 1, b: 1 }, hex(p.background), 0.88));
            assert.ok(got >= Math.min(target, best) - 1e-6, `${name} ${key}: ${got.toFixed(2)}`);
            if (Math.abs(ink.r - hex(p[key]).r) + Math.abs(ink.g - hex(p[key]).g) + Math.abs(ink.b - hex(p[key]).b) > 0.001) fixed++;
        }
    }
    t.diagnostic(`${Object.keys(themes).length} themes, ${fixed} colors adjusted`);
});

test("spots don't overlap and stay on screen", () => {
    const sizes = [[300, 140, "left"], [300, 170, "left"], [300, 230, "left"], [300, 170, "right"], [300, 130, "right"], [420, 110, "right"]];
    const taken = [];
    for (const [w, h, side] of sizes) {
        const s = lib.findSpot(w, h, side, taken, 1366, 735, 16, 8);
        assert.ok(s.x >= 0 && s.y >= 0 && s.x + w <= 1366 && s.y + h <= 735);
        for (const o of taken)
            assert.ok(s.x >= o.x + o.w || o.x >= s.x + w || s.y >= o.y + o.h || o.y >= s.y + h);
        taken.push({ x: s.x, y: s.y, w, h });
    }
});

test("a full screen still gives a place on it", () => {
    const s = lib.findSpot(300, 200, "left", [{ x: 0, y: 0, w: 800, h: 600 }], 800, 600, 16, 8);
    assert.deepEqual({ ...s }, { x: 250, y: 200 });
});

test("positions survive another monitor and bad values", () => {
    assert.equal(lib.fromShare(lib.toShare(1000, 300, 1366), 300, 1366), 1000);
    assert.equal(lib.fromShare(1, 300, 800), 500);
    for (const bad of [-3, 7, NaN, undefined, "x"]) assert.equal(lib.fromShare(bad, 300, 800), 0);
    assert.equal(lib.toShare(50, 900, 800), 0);
});

test("dragging snaps to neighbours only when close", () => {
    const edges = [{ from: 16, to: 316 }];
    assert.equal(lib.snap(321, 200, 1366, edges, 16, 8, 8), 324);
    assert.equal(lib.snap(400, 200, 1366, edges, 16, 8, 8), 400);
    assert.equal(lib.snap(-20, 200, 1366, [], 16, 8, 8), 0);
});

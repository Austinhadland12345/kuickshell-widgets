#!/usr/bin/env python3
"""Draws docs/banner.svg: WIDGETS in a terminal window, in the block letters
of the desktop's startup banner (fastfetch/startup.sh in lyne-dots). The blocks
are shapes, so it looks the same without any font installed."""
from pathlib import Path

WORD = "WIDGETS"
LETTERS = {
    "K": ("█▄▀", "█ █"), "U": ("█ █", "█▄█"), "I": ("█", "█"),
    "C": ("█▀▀", "█▄▄"), "S": ("█▀▀", "▄▄█"), "H": ("█ █", "█▀█"),
    "W": ("█ █ █", "█▄█▄█"), "D": ("█▀▄", "█▄▀"), "G": ("█▀▀", "█▄█"), "T": ("▀█▀", " █ "),
    "E": ("█▀▀", "██▄"), "L": ("█  ", "█▄▄"),
}
ACCENT, BACK, BAR, TEXT, MUTED = "#c18adb", "#1d1523", "#2a1f33", "#e6d9ee", "#8d7a9b"
CELL, ROW = 22, 44  # a character cell
WIDTH, HEIGHT = 1000, 300

rows = [" ".join(LETTERS[c][r] for c in WORD) for r in (0, 1)]
left = (WIDTH - len(rows[0]) * CELL) / 2
top = 132
path = ""
for r, row in enumerate(rows):
    for c, block in enumerate(row):
        if block == " ":
            continue
        x, y = left + c * CELL, top + r * ROW + (ROW / 2 if block == "▄" else 0)
        height = ROW if block == "█" else ROW / 2
        path += f"M{x:g} {y:g}h{CELL}v{height:g}h-{CELL}z"

mono = 'font-family="ui-monospace,SFMono-Regular,Menlo,Consolas,monospace"'
svg = f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {HEIGHT}" role="img" aria-label="Kuickshell widgets">
<rect x="1" y="1" width="{WIDTH - 2}" height="{HEIGHT - 2}" rx="14" fill="{BACK}" stroke="{ACCENT}" stroke-width="2"/>
<path d="M2 42V15A13 13 0 0 1 15 2H{WIDTH - 15}A13 13 0 0 1 {WIDTH - 2} 15V42Z" fill="{BAR}"/>
<circle cx="26" cy="22" r="6" fill="#f7768e"/><circle cx="46" cy="22" r="6" fill="#e0af68"/><circle cx="66" cy="22" r="6" fill="#9ece6a"/>
<text x="{WIDTH / 2:g}" y="27" text-anchor="middle" {mono} font-size="14" fill="{MUTED}">kitty</text>
<text x="32" y="84" {mono} font-size="18" fill="{TEXT}"><tspan fill="{ACCENT}">~ $</tspan> kuickshell-widgets install --all</text>
<path d="{path}" fill="{ACCENT}" shape-rendering="crispEdges"/>
<text x="32" y="268" {mono} font-size="18" fill="{ACCENT}">~ $</text>
<rect x="74" y="252" width="11" height="21" fill="{TEXT}"><animate attributeName="opacity" values="1;1;0;0" keyTimes="0;0.5;0.5;1" dur="1.2s" repeatCount="indefinite"/></rect>
</svg>
"""
out = Path(__file__).resolve().parent.parent / "docs/banner.svg"
out.write_text(svg)
print(out.name, len(svg), "bytes")

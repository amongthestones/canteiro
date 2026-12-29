"""Makes Resources/AppIcon.icon, the app icon in Icon Composer's format: a
wall with one stone in the yellow of the lichen that grows on granite, and a
tau cut through it, as masons signed the stones they dressed.

    python3 scripts/make-icon.py

Open the result in Icon Composer to preview it; package-app.sh compiles it.
"""
import json, os

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Resources", "AppIcon.icon")
assets = os.path.join(out, "Assets")
os.makedirs(assets, exist_ok=True)

GRANITE, PALE, LICHEN = "#2F3437", "#ECEDEA", "#E0AC2B"

# Each stone is four uneven corners, clockwise from the top left.
WALL = [
    [(196, 214), (410, 208), (404, 372), (200, 376)],
    [(452, 207), (828, 214), (822, 370), (446, 373)],
    [(198, 420), (376, 417), (384, 806), (204, 800)],
]
MARKED = [(426, 416), (826, 419), (820, 802), (432, 808)]


def tau(cx, cy, s):
    """The tau's outline, from the arms of Monforte de Lemos: the crossbar's
    top dips, the arms widen to straight-cut ends, the stem to a curved foot."""
    def p(x, y):
        return f"{cx + (x - 480) * s:.1f},{cy + (y - 822) * s:.1f}"
    return (f"M{p(350, 694)}Q{p(480, 730)} {p(610, 694)}L{p(610, 782)}"
            f"Q{p(540, 764)} {p(514, 764)}Q{p(518, 860)} {p(542, 950)}"
            f"Q{p(481, 930)} {p(418, 950)}Q{p(442, 860)} {p(446, 764)}"
            f"Q{p(420, 764)} {p(350, 782)}Z")


def outline(stone, r=20):
    """A stone's outline, with its corners rounded a little."""
    d = ""
    for i, (x, y) in enumerate(stone):
        def toward(other):
            ox, oy = other
            n = ((ox - x) ** 2 + (oy - y) ** 2) ** 0.5
            return f"{x + (ox - x) * r / n:.1f},{y + (oy - y) * r / n:.1f}"
        d += f"{'L' if d else 'M'}{toward(stone[i - 1])}Q{x},{y} {toward(stone[(i + 1) % 4])}"
    return d + "Z"


def write(name, paths, color):
    shapes = "\n".join(f'<path d="{d}" fill="{color}" fill-rule="evenodd"/>' for d in paths)
    with open(os.path.join(assets, name), "w") as f:
        f.write('<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" '
                f'viewBox="0 0 1024 1024">\n{shapes}\n</svg>\n')


def srgb(hex_color):
    parts = [int(hex_color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return "srgb:" + ",".join(f"{p:.5f}" for p in parts + [1])


write("wall.svg", map(outline, WALL), PALE)
write("marked-stone.svg", [outline(MARKED) + tau(625, 612, 1.16)], LICHEN)


def fills(**colors):
    """Colors for the dark and tinted styles. Left to itself, macOS makes the
    wall too dim in dark and the marked stone the dimmest one in tinted."""
    return [{"appearance": a, "value": {"solid": srgb(c)}} for a, c in colors.items()]


icon = {
    "fill-specializations": [{"value": {"solid": srgb(GRANITE)}}] + fills(dark="#1D2022"),
    "groups": [{
        "layers": [
            {"image-name": "marked-stone.svg", "name": "marked stone", "glass": True,
             "fill-specializations": fills(dark=LICHEN, tinted="#FFFFFF")},
            {"image-name": "wall.svg", "name": "wall", "glass": True,
             "fill-specializations": fills(dark="#D9DBD6", tinted="#A6A6A6")},
        ],
        "shadow": {"kind": "neutral", "opacity": 0.4},
        "translucency": {"enabled": False, "value": 0},
        "specular": True,
    }],
    "supported-platforms": {"squares": "shared"},
}
with open(os.path.join(out, "icon.json"), "w") as f:
    json.dump(icon, f, indent=2)
print("Wrote", os.path.normpath(out))

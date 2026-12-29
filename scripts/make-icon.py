"""Makes Resources/AppIcon.icon, the app icon in Icon Composer's format: a
dry stone wall that is also a paragraph, in dark granite on the yellow of the
lichen that grows on it, with the stone being laid in a paler cut.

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
    [(210, 250), (478, 242), (470, 398), (214, 402)],
    [(520, 241), (814, 250), (808, 396), (512, 399)],
    [(212, 446), (604, 442), (612, 590), (206, 594)],
    [(648, 441), (770, 446), (764, 588), (654, 591)],
    [(208, 638), (396, 635), (388, 786), (214, 780)],
]
NEXT = [[(434, 635), (640, 639), (634, 780), (428, 787)]]


def write(name, stones, color):
    # The stroke, in the fill's color, rounds the corners a little.
    paths = "\n".join(
        f'<path d="M{"L".join(f"{x},{y}" for x, y in s)}Z" fill="{color}" '
        f'stroke="{color}" stroke-width="20" stroke-linejoin="round"/>'
        for s in stones)
    with open(os.path.join(assets, name), "w") as f:
        f.write('<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" '
                f'viewBox="0 0 1024 1024">\n{paths}\n</svg>\n')


def srgb(hex_color):
    parts = [int(hex_color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return "srgb:" + ",".join(f"{p:.5f}" for p in parts + [1])


write("wall.svg", WALL, GRANITE)
write("next-stone.svg", NEXT, PALE)


def fills(**colors):
    """Colors for the dark and tinted styles. In dark the stones take
    the yellow, since granite ones would disappear on a dark background."""
    return [{"appearance": a, "value": {"solid": srgb(c)}} for a, c in colors.items()]


icon = {
    "fill-specializations": [{"value": {"solid": srgb(LICHEN)}}] + fills(dark="#1D2022"),
    "groups": [{
        "layers": [
            {"image-name": "next-stone.svg", "name": "next stone", "glass": True,
             "fill-specializations": fills(dark=PALE, tinted="#FFFFFF")},
            {"image-name": "wall.svg", "name": "wall", "glass": True,
             "fill-specializations": fills(dark=LICHEN, tinted="#A6A6A6")},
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

#!/usr/bin/env python3
"""Build every CIRCUITS icon from one geometry: python3 godot/icons/build.py
Needs: pip install cairosvg pillow. Writes the SVGs next to this file and the
PNG/ICO/ICNS files Godot's exporters and the site read. Edit the geometry here, not the outputs."""
import io
import shutil
from pathlib import Path

import cairosvg
from PIL import Image

HERE = Path(__file__).resolve().parent
GODOT = HERE.parent
SITE = GODOT.parent / "site" / "assets"

BONE, GREEN, INK = "#ece6da", "#5cb85c", "#0b0f0c"
DEFS = f"""<defs>
<linearGradient id="bone" gradientUnits="userSpaceOnUse" x1="0" y1="480" x2="0" y2="880"><stop offset="0" stop-color="#f8f4ea"/><stop offset=".55" stop-color="#ddd6c8"/><stop offset="1" stop-color="#989287"/></linearGradient>
<linearGradient id="led" gradientUnits="userSpaceOnUse" x1="0" y1="150" x2="0" y2="520"><stop offset="0" stop-color="#c9ffb4"/><stop offset=".45" stop-color="#6fdb5e"/><stop offset="1" stop-color="#2c9a3a"/></linearGradient>
<radialGradient id="bg" cx=".5" cy=".4" r=".78"><stop offset="0" stop-color="#16231a"/><stop offset=".6" stop-color="#090d0a"/><stop offset="1" stop-color="#000"/></radialGradient>
<radialGradient id="glow" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="{GREEN}" stop-opacity=".6"/><stop offset="1" stop-color="{GREEN}" stop-opacity="0"/></radialGradient>
<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#6f7a70"/><stop offset="1" stop-color="#20261f"/></linearGradient>
</defs>"""
# All geometry is on a 1024 grid, motif centred on (512, 512).
TILE = ('<rect x="32" y="32" width="960" height="960" rx="216" fill="url(#bg)"/>'
        '<rect x="38" y="38" width="948" height="948" rx="210" fill="none" stroke="url(#rim)" stroke-width="12"/>')
GLOW = '<circle cx="512" cy="320" r="300" fill="url(#glow)"/>'
COLS = [287 + 150 * i for i in range(4)]  # breadboard tie points, 150 apart
ROWS = (725, 809)
LEGS = COLS[1:3]  # the LED straddles the two middle columns


def board(fill, hole=INK):
    """The breadboard: a slab with two rows of four tie points."""
    s = f'<rect x="202" y="659" width="620" height="212" rx="36" fill="{fill}"/>'
    for y in ROWS:
        for x in COLS:
            s += f'<rect x="{x - 35}" y="{y - 35}" width="70" height="70" rx="14" fill="{hole}"/>'
    return s


def legs(fill, gap=INK):
    """Two leads from the LED's flange down into the top row; the dark edge keeps them off the slab."""
    return "".join(f'<rect x="{x - 24}" y="470" width="48" height="{ROWS[0] - 470 + 24}" rx="14" fill="{fill}" '
                   f'stroke="{gap}" stroke-width="16"/>' for x in LEGS)


def lamp(fill, detail=True, shine="#f1ffe9", dark="#1d7a2c"):
    """The LED: a 5 mm dome on its flange. The anvil, post and highlight only show from about 96 px."""
    s = (f'<path d="M382 470V283A130 130 0 0 1 642 283V470Z" fill="{fill}"/>'
         f'<rect x="346" y="452" width="332" height="66" rx="20" fill="{fill}"/>')
    if detail:
        s += (f'<path d="M{LEGS[0] - 20} 452V372H{LEGS[0] + 62}L{LEGS[0] + 20} 414V452Z" fill="{dark}" opacity=".55"/>'
              f'<path d="M{LEGS[1] - 20} 452V330H{LEGS[1] + 20}V452Z" fill="{dark}" opacity=".55"/>'
              f'<path d="M426 400V290A86 86 0 0 1 468 216" stroke="{shine}" stroke-width="30" stroke-linecap="round" fill="none" opacity=".9"/>')
    return s


def motif():
    return board("url(#bone)") + legs("url(#bone)") + lamp("url(#led)")


def mono():
    """White-on-black luminance art; main() turns luminance into alpha (Android themed icons read alpha only)."""
    return ('<rect width="1024" height="1024" fill="#000"/>' + board("#fff", hole="#000") + legs("#fff", gap="#000")
            + lamp("#fff", detail=False))


def flat():
    """The favicon: no gradients or detail, so it stays crisp at 16 px."""
    return ('<rect x="32" y="32" width="960" height="960" rx="216" fill="#0a0e0b"/>'
            + scaled(board(BONE, hole="#0a0e0b") + legs(BONE, gap="#0a0e0b") + lamp(GREEN, detail=False), 1.1))


def svg(body, size=1024, defs=True):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {size} {size}" width="{size}" height="{size}">'
            f'{DEFS if defs else ""}{body}</svg>\n')


def scaled(body, k, size=1024):
    """Scale a 1024-grid body by k about its centre and recentre it on a size x size canvas."""
    c = size / 2
    return f'<g transform="translate({c} {c}) scale({k}) translate(-512 -512)">{body}</g>'


# Adaptive layers are 432 px; launchers only guarantee the central 66% (a 285 px circle).
# The motif's farthest point (a lower corner of the breadboard) is 475 grid units from centre; it is
# fitted to 66%: the corners are rounded, so they and the dome stay just inside a circular mask.
SAFE = 0.66 * 432 / 2 / 475
FILES = {
    "icon.svg": svg(TILE + GLOW + motif()),
    "adaptive_foreground.svg": svg(scaled(motif(), SAFE, 432), 432),
    "adaptive_background.svg": svg('<rect width="432" height="432" fill="url(#bg)"/>' + scaled(GLOW, SAFE * 1.25, 432), 432),
    "adaptive_monochrome.svg": svg('<rect width="432" height="432" fill="#000"/>' + scaled(mono(), SAFE, 432), 432, defs=False),
    "favicon.svg": svg(flat(), defs=False),
}


def png(name, size):
    data = cairosvg.svg2png(bytestring=FILES[name].encode(), output_width=size, output_height=size)
    return Image.open(io.BytesIO(data)).convert("RGBA")


def main():
    for name, text in FILES.items():
        (HERE / name).write_text(text)
    for d in (HERE / "android", HERE / "png", SITE):
        d.mkdir(parents=True, exist_ok=True)
    # project.godot config/icon and the macOS preset read res://icon.svg, one folder up.
    shutil.copyfile(HERE / "icon.svg", GODOT / "icon.svg")
    master = png("icon.svg", 1024)
    # Small sizes are rendered from the vector, not downsampled, so edges stay crisp.
    ico = [png("icon.svg", s) for s in (256, 128, 64, 48, 32, 24, 16)]
    ico[0].save(HERE / "icon.ico", format="ICO", append_images=ico[1:], sizes=[(i.width, i.height) for i in ico])
    master.save(HERE / "icon.icns")
    for s in (48, 96, 192, 256, 512, 1024):
        png("icon.svg", s).save(HERE / "png" / f"icon_{s}.png", optimize=True)
    png("icon.svg", 192).save(HERE / "android" / "main_192x192.png", optimize=True)
    png("adaptive_foreground.svg", 432).save(HERE / "android" / "adaptive_foreground_432x432.png", optimize=True)
    png("adaptive_background.svg", 432).convert("RGB").save(HERE / "android" / "adaptive_background_432x432.png", optimize=True)
    white = Image.new("RGBA", (432, 432), (255, 255, 255, 0))
    white.putalpha(png("adaptive_monochrome.svg", 432).convert("L"))
    white.save(HERE / "android" / "adaptive_monochrome_432x432.png", optimize=True)
    shutil.copyfile(HERE / "favicon.svg", SITE / "favicon.svg")
    png("icon.svg", 180).save(SITE / "icon-180.png", optimize=True)


if __name__ == "__main__":
    main()

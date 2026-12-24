"""The views out of CIRCUITS' windows that are painted by code: python views.py OUTDIR -> neon.jpg (a night market street in the rain), orbit.jpg (the Earth's
limb from a station). valley.jpg and garden.jpg are photographs of GRID's own scenes (tools/forge/README.md)."""
import sys, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = sys.argv[1]; W, H = 1600, 900
def noise(w, h, f, seed, oct=5):
    r = np.random.default_rng(seed); o = np.zeros((h, w), np.float32); a = 1; t = 0
    for k in range(oct):
        g = r.random((max(2, int(f * 2 ** k * h / w) + 2), int(f * 2 ** k) + 2)); o += a * np.array(Image.fromarray(np.float32(g)).resize((w, h), Image.BICUBIC)); t += a; a *= .55
    return o / t
# ---------------------------------------------------------------- the night market
rnd = random.Random(7); base = Image.new('RGB', (W, H)); y = np.linspace(0, 1, H)[:, None, None]
sky = np.array([10, 9, 26]) * (1 - y) + np.array([64, 24, 66]) * y; im = Image.fromarray(np.uint8(np.broadcast_to(sky, (H, W, 3)))); glow = Image.new('RGB', (W, H))
NE = [(255, 46, 140), (40, 226, 255), (255, 176, 40), (140, 90, 255), (60, 255, 160), (255, 70, 60)]
def building(d, g, x, w, top, tone, lit, depth):
    d.rectangle((x, top, x + w, H), fill=tuple(int(c * tone) for c in (34, 26, 52)))
    if rnd.random() < .6: d.rectangle((x + w * .3, top - 26, x + w * .55, top), fill=tuple(int(c * tone) for c in (30, 24, 46))); d.line((x + w * .42, top - 90 * depth, x + w * .42, top), fill=(40, 34, 60), width=2); g.ellipse((x + w * .42 - 3, top - 90 * depth - 3, x + w * .42 + 3, top - 90 * depth + 3), fill=(255, 40, 40))
    s = 9 * depth + 4; cy = top + 12
    while cy < H * .9:
        cx = x + 8
        while cx < x + w - s:
            if rnd.random() < lit:
                c = rnd.choice([(255, 198, 120), (255, 222, 170), (150, 200, 255), (255, 160, 90)]); k = rnd.uniform(.35, 1) * tone; d.rectangle((cx, cy, cx + s * .62, cy + s * .8), fill=tuple(int(v * k) for v in c))
            cx += s * 1.25
        cy += s * 1.55
def sign(d, g, x, y, w, h, c, vertical):
    for t, img in ((1, d), (1, g)): img.rounded_rectangle((x, y, x + w, y + h), 6, outline=c, width=4)
    n = max(2, int((h if vertical else w) / (w if vertical else h) / .9))   # invented glyphs: strokes on a grid, no script that says anything
    for i in range(n):
        s = (w if vertical else h) * .62; gx = x + (w - s) / 2 if vertical else x + (w / n) * (i + .5) - s / 2; gy = y + (h / n) * (i + .5) - s / 2 if vertical else y + (h - s) / 2; P = [(gx + s * a / 2, gy + s * b / 2) for b in range(3) for a in range(3)]
        for _ in range(rnd.randint(3, 5)):
            a = rnd.randrange(9); b = rnd.choice([q for q in range(9) if q != a and abs(q % 3 - a % 3) <= 1 and abs(q // 3 - a // 3) <= 1])
            for img in (d, g): img.line(P[a] + P[b], fill=c if img is g else tuple(min(255, int(v * .5 + 128)) for v in c), width=5 if s > 40 else 3)
for depth, n, tone, lit in ((.4, 26, .7, .20), (.8, 15, .95, .30), (1.5, 8, 1.1, .34)):
    d = ImageDraw.Draw(im); g = ImageDraw.Draw(glow); x = -40
    for i in range(n):
        w = W / n * rnd.uniform(.8, 1.35); top = H * rnd.uniform(.10, .46) + (1.5 - depth) * 60 * rnd.random(); building(d, g, x, w, top, tone, lit, depth)
        if depth > .6 and rnd.random() < .85:
            c = rnd.choice(NE); v = rnd.random() < .6
            if v: sign(d, g, x + w * rnd.uniform(.05, .6), top + rnd.uniform(40, 160), 34 * depth + 14, (120 + rnd.random() * 130) * depth, c, True)
            else: sign(d, g, x + w * .06, H * rnd.uniform(.52, .70), min(w * .85, 260), 34 * depth + 12, c, False)
        x += w * rnd.uniform(.9, 1.04)
    im = im.filter(ImageFilter.GaussianBlur(2.4 - depth)); haze = np.array(im, np.float32); haze += np.array([22, 9, 30]) * (1.6 - depth) * .55; im = Image.fromarray(np.uint8(np.clip(haze, 0, 255)))
d = ImageDraw.Draw(im); g = ImageDraw.Draw(glow)
for i in range(9):   # awnings and stall lamps at the foot of the street
    x = i * W / 8.5 - 30; c = rnd.choice([(120, 26, 40), (24, 60, 92), (110, 66, 20), (40, 78, 52)]); d.polygon([(x, H * .80), (x + 190, H * .80), (x + 210, H * .86), (x - 14, H * .86)], fill=c); [g.ellipse((x + q * 44 + 14, H * .865, x + q * 44 + 30, H * .865 + 16), fill=(255, 190, 96)) for q in range(4)]; [d.ellipse((x + q * 44 + 14, H * .865, x + q * 44 + 30, H * .865 + 16), fill=(255, 226, 170)) for q in range(4)]
A = np.array(im, np.float32); G = np.array(glow, np.float32)
for r, k in ((6, 1.0), (22, .9), (70, .9)): A += np.array(Image.fromarray(np.uint8(G)).filter(ImageFilter.GaussianBlur(r)), np.float32) * k
wet = A[::-1][:int(H * .13)]; k = wet.shape[0]; ref = np.array(Image.fromarray(np.uint8(np.clip(wet, 0, 255))).filter(ImageFilter.BoxBlur(9)), np.float32); A[H - k:] = A[H - k:] * .25 + ref * .55
rain = np.zeros((H, W), np.float32); rr = np.random.default_rng(3)
for _ in range(1300): x, yy, L = rr.integers(W), rr.integers(H - 60), rr.integers(18, 60); q = np.arange(L); rain[yy + q, np.clip(x + (q * .10).astype(int), 0, W - 1)] += rr.uniform(8, 34)
A += np.array(Image.fromarray(np.uint8(np.clip(rain, 0, 255))).filter(ImageFilter.GaussianBlur(.7)))[..., None] * np.array([.8, .85, 1.0]); Image.fromarray(np.uint8(np.clip(A * 1.05, 0, 255))).save(f'{OUT}/neon.jpg', quality=90)
# ---------------------------------------------------------------- the Earth's limb
X, Y = np.meshgrid(np.arange(W), np.arange(H)); cx, cy, R = W * .56, H * 2.05, H * 1.42; dx, dy = (X - cx) / R, (Y - cy) / R; rr2 = np.sqrt(dx * dx + dy * dy); inside = rr2 < 1; z = np.sqrt(np.clip(1 - rr2 ** 2, 0, 1))
lon = np.arctan2(dx, z + 1e-4) * 900 + 900; lat = np.arcsin(np.clip(dy, -1, 1)) * 900 + 1500; N = lambda f, s, o=6: np.array(noise(2200, 2200, f, s, o)); pick = lambda t, a=0, b=0: t[np.clip(lat + a, 0, 2199).astype(int) % 2200, np.clip(lon + b, 0, 2199).astype(int) % 2200]
warp = pick(N(5, 41)) * 260; land = pick(N(6, 11), warp, -warp); cl = pick(N(9, 21, 7), warp * 1.4, warp * .7); cl2 = pick(N(26, 22, 5), warp * .8, warp)
sea = np.array([9, 34, 78]); shoal = np.array([22, 92, 120]); grn = np.array([52, 72, 40]); sand = np.array([128, 106, 70]); s = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1)[..., None]
C = sea + (shoal - sea) * s(.50, .545, land); L = grn + (sand - grn) * s(.40, .62, pick(N(14, 13))); C = C * (1 - s(.545, .555, land)) + L * s(.545, .555, land); c = s(.52, .72, cl * .72 + cl2 * .28); C = C * (1 - c) + np.array([236, 240, 246]) * c
sun = np.array([-.62, -.52, .58]); lit = np.clip(dx * sun[0] + dy * sun[1] + z * sun[2], 0, 1) ** .8; glint = np.clip(dx * -.32 + dy * -.60 + z * .73, 0, 1) ** 60; C = C * (lit * 1.35 + .012)[..., None] + (glint * 120)[..., None] * np.array([1, .95, .8]) * (1 - c) * (1 - s(.545, .555, land))
fres = (1 - z) ** 3; C = C * (1 - .55 * fres)[..., None] + np.array([96, 160, 255]) * (fres * lit * 1.25)[..., None]; img = np.zeros((H, W, 3)); img[inside] = C[inside]
out = np.clip((rr2 - 1) / .035, 0, 1); atm = np.exp(-out * 4.2) * (~inside) * np.clip(1.15 * (-dx * .62 - dy * .52) + .35, 0, 1); img += atm[..., None] * np.array([70, 140, 255]) * .95
st = np.zeros((H, W)); r3 = np.random.default_rng(5); [st.__setitem__((r3.integers(H), r3.integers(W)), r3.uniform(40, 255) ** 1) for _ in range(900)]; st = np.array(Image.fromarray(np.uint8(np.clip(st, 0, 255))).filter(ImageFilter.GaussianBlur(.6))) * 1.8; img += (st * (~inside))[..., None] * np.array([.95, .97, 1])
Image.fromarray(np.uint8(np.clip(img, 0, 255))).filter(ImageFilter.GaussianBlur(.5)).save(f'{OUT}/orbit.jpg', quality=92)

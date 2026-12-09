#!/usr/bin/env python3
"""flicker-meter.py: temporal instability of a frame sequence that should be still (or of a clip's still part).

  python3 -I scripts/flicker-meter.py <dir-of-pngs | video file> [--from N] [--to M] [--heat out.png] [--grid CxR] [--json]

Frames are read as luma (BT.601, 0..255). For every pixel and every inner frame t the second temporal difference
|Y[t+1] - 2 Y[t] + Y[t-1]| is taken: a steady value or a steady ramp (a slow fade, a smooth move) gives 0, a value that goes
and comes back (a blink, shimmer, dither, codec pumping) gives a large one. Reported:
  d2_mean   mean |second difference| over all pixels and frames (0 = perfectly still)
  d2_p999   99.9th percentile of the per-pixel mean (the worst small spots)
  blink     share of pixels (%) whose |second difference| exceeds 6 levels in at least 10 % of the frames
  aba       A-B-A blinks per 1000 pixel-frames: the pixel's neighbours in time agree (|Y[t+1] - Y[t-1]| < 3) and the pixel
            itself is off from them by more than 6 levels; smooth motion and fades rarely do this, shimmer and dither do
  d1_mean   mean |first difference| (any change at all, including legitimate motion)
  period    the strongest period (frames) in the per-frame d1 series, when one stands out (e.g. a 16-frame jitter cycle)
  grid      d2_mean per tile (CxR, default 4x3), and the worst tile
--heat writes a heat map (per-pixel mean d2, x16, clipped) over a dimmed copy of the first frame.
"""
import json
import os
import subprocess
import sys

import numpy as np
from PIL import Image


def luma(a):
    a = a.astype(np.float32)
    return 0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2]


def read_frames(src, f0, f1):
    if os.path.isdir(src):
        names = sorted(n for n in os.listdir(src) if n.lower().endswith(".png"))
        names = names[f0:f1]
        rgb = [np.asarray(Image.open(os.path.join(src, n)).convert("RGB")) for n in names]
        return rgb
    probe = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height",
                            "-of", "csv=p=0", src], capture_output=True, text=True, check=True).stdout.strip().split(",")
    w, h = int(probe[0]), int(probe[1])
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", src, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                         capture_output=True, check=True).stdout
    n = len(raw) // (w * h * 3)
    arr = np.frombuffer(raw, np.uint8)[: n * w * h * 3].reshape(n, h, w, 3)
    return list(arr[f0:f1])


def measure(frames, grid=(4, 3)):
    y = np.stack([luma(f) for f in frames])           # T x H x W
    if y.shape[0] < 3: raise SystemExit("need at least 3 frames")
    d1 = np.abs(np.diff(y, axis=0))
    d2 = np.abs(y[2:] - 2 * y[1:-1] + y[:-2])
    pm = d2.mean(axis=0)                              # per-pixel mean
    agree = np.abs(y[2:] - y[:-2]) < 3.0
    off = np.abs(y[1:-1] - 0.5 * (y[2:] + y[:-2])) > 6.0
    aba = float((agree & off).mean() * 1000.0)
    blink = ((d2 > 6.0).mean(axis=0) >= 0.10).mean() * 100.0
    series = d1.mean(axis=(1, 2))
    period = None
    if series.size >= 16 and series.std() > 1e-6:
        s = series - series.mean()
        spec = np.abs(np.fft.rfft(s))
        spec[0] = 0
        k = int(np.argmax(spec[1:]) + 1)
        if spec[k] > 4 * np.median(spec[1:]) and k > 0:
            period = round(series.size / k, 2)
    H, W = pm.shape
    C, R = grid
    tiles = []
    for r in range(R):
        row = []
        for c in range(C):
            row.append(round(float(pm[r * H // R:(r + 1) * H // R, c * W // C:(c + 1) * W // C].mean()), 3))
        tiles.append(row)
    worst = max(((tiles[r][c], r, c) for r in range(R) for c in range(C)))
    return {
        "frames": int(y.shape[0]), "size": f"{W}x{H}",
        "d2_mean": round(float(d2.mean()), 3),
        "d2_p999": round(float(np.percentile(pm, 99.9)), 2),
        "blink": round(float(blink), 3),
        "aba": round(aba, 3),
        "d1_mean": round(float(d1.mean()), 3),
        "period": period,
        "grid": tiles, "worst_tile": {"d2": worst[0], "row": worst[1], "col": worst[2]},
    }, pm


def heat(frames, pm, out):
    base = luma(frames[0]) * 0.35
    h = np.clip(pm * 16.0, 0, 255)
    img = np.stack([np.clip(base + h, 0, 255), np.clip(base + h * 0.35, 0, 255), base], axis=-1).astype(np.uint8)
    Image.fromarray(img).save(out)


def main(argv):
    if len(argv) < 2: print(__doc__); return 2
    src = argv[1]
    f0, f1, hp, grid, as_json = 0, None, None, (4, 3), False
    i = 2
    while i < len(argv):
        a = argv[i]
        if a == "--from": f0 = int(argv[i + 1]); i += 2
        elif a == "--to": f1 = int(argv[i + 1]); i += 2
        elif a == "--heat": hp = argv[i + 1]; i += 2
        elif a == "--grid": c, r = argv[i + 1].split("x"); grid = (int(c), int(r)); i += 2
        elif a == "--json": as_json = True; i += 1
        else: print("unknown", a); return 2
    frames = read_frames(src, f0, f1)
    m, pm = measure(frames, grid)
    m["src"] = os.path.basename(src.rstrip("/"))
    if hp: heat(frames, pm, hp)
    if as_json: print(json.dumps(m))
    else:
        print(f"{m['src']}: {m['frames']} frames {m['size']}  d2_mean {m['d2_mean']}  d2_p999 {m['d2_p999']}  blink {m['blink']} %  aba {m['aba']}  "
              f"d1_mean {m['d1_mean']}  period {m['period']}  worst tile r{m['worst_tile']['row']}c{m['worst_tile']['col']} {m['worst_tile']['d2']}")
        for row in m["grid"]: print("   ", "  ".join(f"{v:7.3f}" for v in row))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))

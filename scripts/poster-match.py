"""poster-match.py <old poster> <frames dir> <first frame> <count> <WxH> <out.jpg>: the clip frame closest to the old poster, saved as the
new poster, so a re-recorded clip keeps the moment its poster showed (scripts/record-media.sh)."""
import sys, os, numpy as np
from PIL import Image
old, frames_dir, go, n, size, out = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5], sys.argv[6]
w, h = map(int, size.split("x"))
ref = np.asarray(Image.open(old).convert("L").resize((240, 135)), float)
best = None
for i in range(go, go + n):
    p = os.path.join(frames_dir, "f%08d.png" % i)
    if not os.path.exists(p): break
    a = np.asarray(Image.open(p).convert("L").resize((240, 135)), float)
    e = float(((a - ref) ** 2).mean())
    if best is None or e < best[0]: best = (e, i)
print("best frame", best[1], "clip frame", best[1] - go, "rms", round(best[0] ** 0.5, 2))
Image.open(os.path.join(frames_dir, "f%08d.png" % best[1])).convert("RGB").resize((w, h), Image.LANCZOS).save(out, quality=88, optimize=True)

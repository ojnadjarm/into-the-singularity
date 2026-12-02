"""stone_maps.py SRC_DIR ID OUT_DIR: a Poly Haven rock set (diff, nor_gl, ao, rough, disp at 2k) as the rendered look's
three maps: <OUT>/albedo.jpg (its tone about mid grey, a seventh of its own colour: the material tints it), normal.jpg,
orh.jpg (occlusion, roughness, height)."""
import os
import sys

import numpy as np
from PIL import Image

src, name, out = sys.argv[1:]


def read(kind, mode):
    return np.asarray(Image.open(os.path.join(src, "%s_%s_2k.jpg" % (name, kind))).convert(mode), np.float32) / 255.0


d = read("diff", "RGB") ** 2.2
grey = d.mean(axis=2, keepdims=True)
d = grey + 0.15 * (d - grey)
d *= 0.5 ** 2.2 / d.mean()
Image.fromarray((np.clip(d, 0, 1) ** (1 / 2.2) * 255 + 0.5).astype(np.uint8)).save(os.path.join(out, "albedo.jpg"), quality=92)
Image.open(os.path.join(src, name + "_nor_gl_2k.jpg")).convert("RGB").save(os.path.join(out, "normal.jpg"), quality=95)
h = read("disp", "L")
h = (h - h.min()) / (h.max() - h.min())
orh = np.stack([read("ao", "L"), read("rough", "L"), h], axis=2)
Image.fromarray((orh * 255 + 0.5).astype(np.uint8)).save(os.path.join(out, "orh.jpg"), quality=93)

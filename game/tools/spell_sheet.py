#!/usr/bin/env python3
"""spell_sheet.py STILLS_DIR OUT_DIR: the light spell's sheet (spell4.jpg: three rows of before and after pairs, each
the part of a still from tools/spell_stills.sh its fix is in, captioned; STILLS_DIR/before is the commit before's,
STILLS_DIR/after this one's) and after's 1 s loops as 480x270 gifs of the part of each frame its event is in."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

# The part of a 1920x1080 frame each fix shows.
WICK = (711, 369, 1191, 639)
DOOR = (0, 180, 1152, 828)
FLASH = (480, 270, 1440, 810)
ROWS = [
    [("before/wick-210", WICK, "the wick before: a slit of a flame in a dashed ring that turns"), ("after/wick-210", WICK, "after: a flame's whole body; the stone about it burnt thin, embers on its rim"),
     ("before/wick-140", WICK, "as it catches, before"), ("after/wick-140", WICK, "as it catches, after")],
    [("before/wick-170", DOOR, "the door's frame before: beads that run round it"), ("after/wick-170", DOOR, "after: a fine cut line, lit a hand's width in"),
     ("before/wick-210", DOOR, "its outline where it stood, before"), ("after/wick-210", DOOR, "after")],
    [("before/loop-flash/005", FLASH, "the flash's first frame before: a soft blob"), ("after/loop-flash/005", FLASH, "after: a hard point and thin rays from frame one"),
     ("before/loop-flash/006", FLASH, "a tick on, before"), ("after/loop-flash/006", FLASH, "a tick on, after")],
]
CROPS = {"loop-wick": WICK, "loop-door": DOOR, "loop-flash": FLASH}
W, H, PAD = 960, 540, 34


def main(src: Path, out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 20)
    sheet = Image.new("RGB", (4 * W, len(ROWS) * (H + PAD)), (8, 8, 10))
    draw = ImageDraw.Draw(sheet)
    for r, shots in enumerate(ROWS):
        for c, (still, box, said) in enumerate(shots):
            sheet.paste(Image.open(src / f"{still}.jpg").crop(box).resize((W, H), Image.LANCZOS), (c * W, r * (H + PAD)))
            draw.text((c * W + 10, r * (H + PAD) + H + 5), said, font=font, fill=(215, 205, 185))
    sheet.save(out / "spell4.jpg", quality=88)
    for loop in sorted((src / "after").glob("loop-*")):
        frames = [Image.open(f).crop(CROPS[loop.name]).resize((480, 270), Image.LANCZOS) for f in sorted(loop.glob("*.jpg"))[::2]]
        frames[0].save(out / f"{loop.name}.gif", save_all=True, append_images=frames[1:], duration=33, loop=0)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))

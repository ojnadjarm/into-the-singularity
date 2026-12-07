#!/usr/bin/env python3
"""spell_sheet.py STILLS_DIR OUT_DIR: the light spell's sheet (spell5.jpg: rows of before and after pairs, each the
part of a still from tools/spell_stills.sh its fix is in, captioned; STILLS_DIR/before is the commit before's,
STILLS_DIR/after this one's) and after's 1 s loops as 480x270 gifs of the part of each frame its event is in."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

# The part of a 1920x1080 frame each fix shows.
WICK = (711, 369, 1191, 639)
DOOR = (0, 180, 1152, 828)
FLASH = (480, 270, 1440, 810)
ROWS = [
    [("before/wick-210", WICK, "the wick's rim before: embers on a near circle"), ("after/wick-210", WICK, "after: the cut of its 4D body, a greater flame, tongues torn"),
     ("before/wick-230", WICK, "a moment on, before"), ("after/wick-230", WICK, "a moment on, after: no two frames alike")],
    [("before/loop-flash/005", FLASH, "the flash's first frame before"), ("after/loop-flash/005", FLASH, "after"),
     ("before/loop-flash/010", FLASH, "5 ticks on, before: a soft white patch, cut square by the stone's relief"), ("after/loop-flash/010", FLASH, "after: a tight heart, light in the stone's cracks")],
    [("before/loop-flash/016", FLASH, "11 ticks on, before"), ("after/loop-flash/016", FLASH, "after: hard thin veins, the stone dark about them"),
     ("before/loop-flash/030", FLASH, "25 ticks on, before"), ("after/loop-flash/030", FLASH, "after")],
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
    sheet.save(out / "spell5.jpg", quality=88)
    for loop in sorted((src / "after").glob("loop-*")):
        frames = [Image.open(f).crop(CROPS[loop.name]).resize((480, 270), Image.LANCZOS) for f in sorted(loop.glob("*.jpg"))[::2]]
        frames[0].save(out / f"{loop.name}.gif", save_all=True, append_images=frames[1:], duration=33, loop=0)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))

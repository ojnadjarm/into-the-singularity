#!/usr/bin/env python3
"""spell_sheet.py STILLS_DIR OUT_DIR: the light spell's sheet (spell3.jpg: three rows of four stills from
tools/spell_stills.sh, captioned; before-*.jpg are the commit before's) and its 1 s loops as 480x270 gifs of the part
of each frame its event is in."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROWS = [
    [("before-peak", "impact peak before: 6.2 % of the picture over L 98"), ("loop-plain/004", "after, the peak: 1.4 %, the stone stays read"),
     ("loop-plain/005", "a tick on: the flash is a star, not a disc"), ("plain-110", "its mark burns on")],
    [("before-room-125", "the wick lit before: a warm wash, the wick unseen"), ("wick-112", "after: it catches, a ring runs out from it"),
     ("wick-140", "its fire seen from his w, through the screen that stands on his w alone"), ("door-170", "the fire up, the door's frame lights")],
    [("before-room-150", "the door before: gone in a sixth of a second"), ("door-195", "after: its wood leaves his slice stroke by stroke, sparks go with it"),
     ("door-210", "its outline and bands stand where it stood"), ("door-250", "the way is open; the outline fades")],
]
# The part of a 1920x1080 frame each loop shows.
CROPS = {"loop-door": (0, 180, 1152, 828)}
W, H, PAD = 960, 540, 34


def main(src: Path, out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 20)
    sheet = Image.new("RGB", (4 * W, len(ROWS) * (H + PAD)), (8, 8, 10))
    draw = ImageDraw.Draw(sheet)
    for r, shots in enumerate(ROWS):
        for c, (still, said) in enumerate(shots):
            sheet.paste(Image.open(src / f"{still}.jpg").resize((W, H), Image.LANCZOS), (c * W, r * (H + PAD)))
            draw.text((c * W + 10, r * (H + PAD) + H + 5), said, font=font, fill=(215, 205, 185))
    sheet.save(out / "spell3.jpg", quality=88)
    for loop in sorted(src.glob("loop-*")):
        frames = [Image.open(f).crop(CROPS.get(loop.name, (480, 270, 1440, 810))).resize((480, 270), Image.LANCZOS) for f in sorted(loop.glob("*.jpg"))[::2]]
        frames[0].save(out / f"{loop.name}.gif", save_all=True, append_images=frames[1:], duration=33, loop=0)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))

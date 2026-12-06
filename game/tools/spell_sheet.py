#!/usr/bin/env python3
"""spell_sheet.py STILLS_DIR OUT_DIR: the light spell's sheet (spell2.jpg: three rows of four stills from
tools/spell_stills.sh, captioned; before-038.jpg is T2325's ball) and its 1 s loops as 480x270 gifs of the middle of
each frame."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROWS = [
    [("before-038", "before (T2325): up close a flat white disc"), ("thicket-038", "after: a heart, filaments turning through w, a limb"),
     ("thicket-044", "in flight: corona and rays"), ("room-060", "held: the light gathers; the lights he holds turn about it, pips below")],
    [("room-070", "leaned ana: it starts to leave his slice"), ("room-074", "the cut shrinks inside the whole ball's outline"),
     ("room-078", "a point: the outline flies on beside his slice"), ("plain-062", "a plain cast lands on the screen: flash, ring, sparks")],
    [("room-010", "the wick's room: the screen ahead, the door on his left"), ("plain-110", "the plain cast's mark burns on the screen; one light out"),
     ("room-125", "leaned past the screen it lit the wick: its fire carries back along w"), ("room-190", "the door has stepped aside")],
]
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
    sheet.save(out / "spell2.jpg", quality=88)
    for loop in sorted(src.glob("loop-*")):
        frames = [Image.open(f).crop((480, 270, 1440, 810)).resize((480, 270), Image.LANCZOS) for f in sorted(loop.glob("*.jpg"))[::2]]
        frames[0].save(out / f"{loop.name}.gif", save_all=True, append_images=frames[1:], duration=33, loop=0)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))

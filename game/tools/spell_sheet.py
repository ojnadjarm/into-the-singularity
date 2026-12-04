#!/usr/bin/env python3
"""spell_sheet.py STILLS_DIR OUT_DIR: the light spell's sheet (spell.jpg: three rows of four stills from
tools/spell_stills.sh, captioned) and its 1 s loops as 480x270 gifs of the middle of each frame."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROWS = [
    ("thicket", [(40, "held: the light gathers, motes on its line"), (54, "cast: it flies the dark"), (66, "it lands on the first rock"), (110, "its mark burns")]),
    ("seal", [(55, "held with E: the aim leans ana"), (70, "crossing w: the ball shrinks, ochre"), (76, "a point as it leaves his slice"), (84, "its light finds the flight beside the cut")]),
    ("bar", [(55, "at w 0.5 the doorway is wall; aim leaned kata"), (63, "cast at the wall"), (68, "the wall takes the ball: it flies on beside his slice"), (125, "slid to w 0: it passed, its mark burns beyond")]),
]
W, H, PAD = 960, 540, 34


def main(src: Path, out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 20)
    sheet = Image.new("RGB", (4 * W, len(ROWS) * (H + PAD)), (8, 8, 10))
    draw = ImageDraw.Draw(sheet)
    for r, (room, shots) in enumerate(ROWS):
        for c, (tick, said) in enumerate(shots):
            sheet.paste(Image.open(src / f"{room}-{tick:03d}.jpg").resize((W, H), Image.LANCZOS), (c * W, r * (H + PAD)))
            draw.text((c * W + 10, r * (H + PAD) + H + 5), f"{room}  t {tick}  {said}", font=font, fill=(215, 205, 185))
    sheet.save(out / "spell.jpg", quality=88)
    for loop in sorted(src.glob("loop-*")):
        frames = [Image.open(f).crop((480, 270, 1440, 810)).resize((480, 270), Image.LANCZOS) for f in sorted(loop.glob("*.jpg"))[::2]]
        frames[0].save(out / f"{loop.name}.gif", save_all=True, append_images=frames[1:], duration=33, loop=0)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))

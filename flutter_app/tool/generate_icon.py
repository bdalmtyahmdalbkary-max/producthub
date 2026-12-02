"""Generates the ProductHub launcher icon (1024x1024) with Pillow.

Outputs:
  assets/icon/app_icon.png             -> full icon used by flutter_launcher_icons
  assets/icon/app_icon_foreground.png  -> Android adaptive foreground (safe zone)
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets" / "icon"
OUT.mkdir(parents=True, exist_ok=True)
SIZE = 1024
INDIGO_TOP = (99, 102, 241)
INDIGO_BOTTOM = (49, 46, 129)


def rounded_gradient(size: int, radius: int) -> Image.Image:
    grad = Image.new("RGB", (size, size))
    for y in range(size):
        t = y / (size - 1)
        grad.paste(
            (
                int(INDIGO_TOP[0] + (INDIGO_BOTTOM[0] - INDIGO_TOP[0]) * t),
                int(INDIGO_TOP[1] + (INDIGO_BOTTOM[1] - INDIGO_TOP[1]) * t),
                int(INDIGO_TOP[2] + (INDIGO_BOTTOM[2] - INDIGO_TOP[2]) * t),
            ),
            (0, y, size, y + 1),
        )
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), radius, fill=255)
    icon = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    icon.paste(grad, (0, 0), mask)
    return icon


def draw_mark(img: Image.Image, scale: float, offset: tuple[int, int]) -> None:
    """Draws the box + check mark mark centered with the given scale."""
    d = ImageDraw.Draw(img)
    cx = SIZE / 2 + offset[0]
    cy = SIZE / 2 + offset[1]
    w = 430 * scale
    h = 380 * scale
    left, top = cx - w / 2, cy - h / 2
    right, bottom = cx + w / 2, cy + h / 2
    r = 54 * scale

    # Lid
    d.rounded_rectangle(
        (left - 30 * scale, top - 34 * scale, right + 30 * scale, top + 74 * scale),
        radius=r * 0.7,
        fill=(255, 255, 255, 255),
    )
    # Body
    d.rounded_rectangle(
        (left, top + 96 * scale, right, bottom),
        radius=r,
        fill=(255, 255, 255, 255),
    )
    # Inner window (indigo) so the mark reads like a box opening
    d.rounded_rectangle(
        (left + 56 * scale, top + 168 * scale, right - 56 * scale, bottom - 60 * scale),
        radius=18 * scale,
        fill=INDIGO_TOP + (255,),
    )
    # Check mark inside the box
    d.line(
        [
            (cx - 78 * scale, cy + 42 * scale),
            (cx - 16 * scale, cy + 104 * scale),
            (cx + 96 * scale, cy - 18 * scale),
        ],
        fill=(255, 255, 255, 255),
        width=int(42 * scale),
        joint="curve",
    )


full = rounded_gradient(SIZE, radius=230)
draw_mark(full, scale=1.0, offset=(0, 0))
full.save(OUT / "app_icon.png")

foreground = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
draw_mark(foreground, scale=0.66, offset=(0, 0))
foreground.save(OUT / "app_icon_foreground.png")

print("wrote", OUT / "app_icon.png", full.size)
print("wrote", OUT / "app_icon_foreground.png", foreground.size)

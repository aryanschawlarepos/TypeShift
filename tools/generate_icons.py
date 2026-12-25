from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ICON_DIR = ROOT / "TypeShift Extension" / "Resources" / "images"
APP_ICON_DIR = ROOT / "TypeShift" / "Assets.xcassets" / "AppIcon.appiconset"


def make_icon(size: int) -> Image.Image:
    img = Image.new("RGB", (size, size), (28, 36, 48))
    draw = ImageDraw.Draw(img)
    inset = max(2, size // 10)
    draw.rounded_rectangle(
        [inset, inset, size - inset - 1, size - inset - 1],
        radius=max(3, size // 6),
        fill=(244, 239, 230),
    )
    text = "Aa"
    font_size = max(10, int(size * 0.38))
    try:
        font = ImageFont.truetype("arial.ttf", font_size)
    except OSError:
        font = ImageFont.load_default()
    bbox = draw.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    draw.text(((size - tw) / 2, (size - th) / 2 - bbox[1]), text, fill=(28, 36, 48), font=font)
    return img


def main() -> None:
    ICON_DIR.mkdir(parents=True, exist_ok=True)
    APP_ICON_DIR.mkdir(parents=True, exist_ok=True)
    for name, size in {
        "icon-48.png": 48,
        "icon-64.png": 64,
        "icon-96.png": 96,
        "icon-128.png": 128,
        "icon-256.png": 256,
        "icon-512.png": 512,
        "toolbar-icon-16.png": 16,
        "toolbar-icon-19.png": 19,
        "toolbar-icon-32.png": 32,
        "toolbar-icon-38.png": 38,
    }.items():
        make_icon(size).save(ICON_DIR / name)
    make_icon(1024).save(APP_ICON_DIR / "AppIcon-1024.png")


if __name__ == "__main__":
    main()

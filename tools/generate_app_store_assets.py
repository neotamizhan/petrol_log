#!/usr/bin/env python3
"""Generate premium app icon artwork.

Outputs:
- output/app_store/icon/*

Screenshots (real simulator captures) and listing text under output/app_store/
are maintained by hand; this script does not write them.

Also refreshes launcher icons used by iOS/Android/macOS/Web from the same master icon.
"""

from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path
from typing import Optional

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
OUTPUT_DIR = ROOT / "output" / "app_store"
ICON_DIR = OUTPUT_DIR / "icon"
SCREENSHOT_DIR = OUTPUT_DIR / "screenshots"
METADATA_DIR = OUTPUT_DIR / "metadata"
SOURCE_ICON_PATH = ROOT / "assets" / "branding" / "app_icon_source.png"

IOS_ICONSET_JSON = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset" / "Contents.json"
IOS_ICONSET_DIR = IOS_ICONSET_JSON.parent
ANDROID_ICON_PATHS = [
    ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-mdpi" / "ic_launcher.png",
    ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-hdpi" / "ic_launcher.png",
    ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-xhdpi" / "ic_launcher.png",
    ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-xxhdpi" / "ic_launcher.png",
    ROOT / "android" / "app" / "src" / "main" / "res" / "mipmap-xxxhdpi" / "ic_launcher.png",
]
WEB_ICON_PATHS = [
    ROOT / "web" / "icons" / "Icon-192.png",
    ROOT / "web" / "icons" / "Icon-512.png",
    ROOT / "web" / "icons" / "Icon-maskable-192.png",
    ROOT / "web" / "icons" / "Icon-maskable-512.png",
]
WEB_FAVICON_PATH = ROOT / "web" / "favicon.png"
MACOS_ICONSET_JSON = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset" / "Contents.json"
MACOS_ICONSET_DIR = MACOS_ICONSET_JSON.parent
LAUNCH_IMAGE_PATHS = {
    ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset" / "LaunchImage.png": (414, 896),
    ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset" / "LaunchImage@2x.png": (828, 1792),
    ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset" / "LaunchImage@3x.png": (1242, 2688),
}


def ensure_dirs() -> None:
    ICON_DIR.mkdir(parents=True, exist_ok=True)
    SCREENSHOT_DIR.mkdir(parents=True, exist_ok=True)
    METADATA_DIR.mkdir(parents=True, exist_ok=True)


def load_font(size: int, *, bold: bool = False) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = [
        "/System/Library/Fonts/SFNS.ttf",
        "/System/Library/Fonts/HelveticaNeue.ttc",
        "/System/Library/Fonts/Avenir Next.ttc",
        "/System/Library/Fonts/Helvetica.ttc",
    ]
    for path in candidates:
        try:
            return ImageFont.truetype(path, size=size, index=1 if bold else 0)
        except OSError:
            try:
                return ImageFont.truetype(path, size=size)
            except OSError:
                continue
    return ImageFont.load_default()


def gradient_background(width: int, height: int, palette: tuple[str, str, str, str]) -> Image.Image:
    g_vertical = Image.linear_gradient("L").resize((width, height))
    g_horizontal = Image.linear_gradient("L").rotate(90, expand=True).resize((width, height))

    c1, c2, c3, c4 = palette
    layer_a = ImageOps.colorize(g_vertical, c1, c2).convert("RGBA")
    layer_b = ImageOps.colorize(g_horizontal, c3, c4).convert("RGBA")
    bg = Image.blend(layer_a, layer_b, 0.34)

    glow = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.ellipse(
        (
            int(width * -0.15),
            int(height * -0.18),
            int(width * 0.78),
            int(height * 0.46),
        ),
        fill=(255, 255, 255, 64),
    )
    d.ellipse(
        (
            int(width * 0.30),
            int(height * 0.44),
            int(width * 1.02),
            int(height * 1.20),
        ),
        fill=(10, 150, 136, 42),
    )
    glow = glow.filter(ImageFilter.GaussianBlur(radius=max(6, width // 14)))
    return Image.alpha_composite(bg, glow)


def parse_ios_icon_size(size_text: str, scale_text: str) -> int:
    base = float(size_text.split("x", 1)[0])
    scale = int(scale_text.rstrip("x"))
    return int(round(base * scale))


def save_ios_icons(master: Image.Image) -> None:
    data = json.loads(IOS_ICONSET_JSON.read_text(encoding="utf-8"))
    seen: set[str] = set()
    for image_spec in data.get("images", []):
        filename = image_spec.get("filename")
        if not filename or filename in seen:
            continue
        size = parse_ios_icon_size(image_spec["size"], image_spec["scale"])
        resized = master.resize((size, size), Image.Resampling.LANCZOS)
        resized.save(IOS_ICONSET_DIR / filename, format="PNG")
        seen.add(filename)


def save_android_and_web_icons(master: Image.Image) -> None:
    for path in [*ANDROID_ICON_PATHS, *WEB_ICON_PATHS, WEB_FAVICON_PATH]:
        with Image.open(path) as target:
            size = target.size
            mode = target.mode
        resized = master.resize(size, Image.Resampling.LANCZOS)
        if mode == "RGBA":
            resized = resized.convert("RGBA")
        else:
            resized = resized.convert("RGB")
        resized.save(path, format="PNG")


def save_macos_icons(master: Image.Image) -> None:
    data = json.loads(MACOS_ICONSET_JSON.read_text(encoding="utf-8"))
    seen: set[str] = set()
    for image_spec in data.get("images", []):
        filename = image_spec.get("filename")
        if not filename or filename in seen:
            continue
        size = parse_ios_icon_size(image_spec["size"], image_spec["scale"])
        resized = master.convert("RGBA").resize((size, size), Image.Resampling.LANCZOS)
        resized.save(MACOS_ICONSET_DIR / filename, format="PNG")
        seen.add(filename)


def save_launch_images(master: Image.Image, icon_with_alpha: Optional[Image.Image] = None) -> None:
    for path, size in LAUNCH_IMAGE_PATHS.items():
        w, h = size
        launch = gradient_background(w, h, ("#06191A", "#0B4A48", "#0A2424", "#0F6B65")).convert("RGB")
        icon_size = int(min(w, h) * 0.33)
        source = icon_with_alpha if icon_with_alpha is not None else master.convert("RGBA")
        icon = source.resize((icon_size, icon_size), Image.Resampling.LANCZOS)
        # Ensure corners blend cleanly on launch backgrounds.
        corner_mask = rounded_rect_mask((icon_size, icon_size), radius=max(12, int(icon_size * 0.18)))
        icon_alpha = ImageChops.multiply(icon.split()[-1], corner_mask)
        icon.putalpha(icon_alpha)
        x = (w - icon_size) // 2
        y = int(h * 0.28)
        launch.paste(icon, (x, y), icon)
        launch.save(path, format="PNG")


def rounded_rect_mask(size: tuple[int, int], radius: int) -> Image.Image:
    w, h = size
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w, h), radius=radius, fill=255)
    return mask


def generate_icon_files() -> Image.Image:
    if not SOURCE_ICON_PATH.exists():
        raise FileNotFoundError(
            f"Missing source icon: {SOURCE_ICON_PATH}. Add your brand icon before generating."
        )

    with Image.open(SOURCE_ICON_PATH) as source_icon:
        source_rgba = source_icon.convert("RGBA")
        source_rgb = source_rgba.convert("RGB")

        # Trim bright backdrop from exported mockup-style source images.
        gray = ImageOps.grayscale(source_rgb)
        non_backdrop_mask = gray.point(lambda p: 255 if p < 245 else 0)
        bbox = non_backdrop_mask.getbbox()
        if bbox is not None:
            source_rgb = source_rgb.crop(bbox)
            source_rgba = source_rgba.crop(bbox)

        master = ImageOps.fit(
            source_rgb,
            (1024, 1024),
            method=Image.Resampling.LANCZOS,
            centering=(0.5, 0.5),
        )
        master_rgba = ImageOps.fit(
            source_rgba,
            (1024, 1024),
            method=Image.Resampling.LANCZOS,
            centering=(0.5, 0.5),
        )
    master.save(ICON_DIR / "petrol_log_icon_1024.png", format="PNG")

    preview = Image.new("RGB", (1600, 900), "#F2F7F6")
    icon_large = master.resize((560, 560), Image.Resampling.LANCZOS)
    shadow = Image.new("RGBA", preview.size, (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(shadow)
    x = (preview.width - icon_large.width) // 2
    y = (preview.height - icon_large.height) // 2
    sdraw.rounded_rectangle(
        (x - 8, y + 18, x + icon_large.width + 8, y + icon_large.height + 30),
        radius=130,
        fill=(0, 0, 0, 60),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=24))
    preview = Image.alpha_composite(preview.convert("RGBA"), shadow)
    preview.paste(icon_large, (x, y))

    label_font = load_font(58, bold=True)
    subtitle_font = load_font(28, bold=False)
    draw = ImageDraw.Draw(preview)
    title = "Vehicle Logbook Icon"
    subtitle = "Source: user-provided brand icon"
    tbox = draw.textbbox((0, 0), title, font=label_font)
    sbox = draw.textbbox((0, 0), subtitle, font=subtitle_font)
    draw.text(((preview.width - (tbox[2] - tbox[0])) // 2, 70), title, font=label_font, fill=(12, 41, 40))
    draw.text(((preview.width - (sbox[2] - sbox[0])) // 2, 144), subtitle, font=subtitle_font, fill=(57, 88, 85))
    preview.convert("RGB").save(ICON_DIR / "petrol_log_icon_preview.png", format="PNG")

    save_ios_icons(master)
    save_android_and_web_icons(master)
    save_android_adaptive_icons()
    save_macos_icons(master)
    save_launch_images(master, master_rgba)
    return master


def save_android_adaptive_icons() -> None:
    """Android 8+ icon: white/amber glyph layered over a solid teal background.

    The launcher masks the icon itself, so the source's rounded square is
    removed and the glyph is kept inside the 66dp safe zone of the 108dp layer.
    """
    res = ROOT / "android" / "app" / "src" / "main" / "res"
    with Image.open(SOURCE_ICON_PATH) as source:
        glyph = source.convert("RGB").crop((150, 230, 1080, 1060))
    teal = glyph.getpixel((5, 5))

    # Teal has almost no red while white and amber are nearly full red.
    alpha = glyph.getchannel("R").point(lambda r: max(0, min(255, (r - 60) * 255 // 170)))
    solid = Image.new("RGB", glyph.size)
    solid.putdata(
        [
            (255, 171, 52) if b < 170 else (248, 248, 248)
            for _, _, b in glyph.getdata()
        ]
    )
    foreground = solid.convert("RGBA")
    foreground.putalpha(alpha)
    foreground = foreground.crop(alpha.getbbox())

    for density, size in (("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)):
        width = round(size * 52 / 108)
        height = round(width * foreground.height / foreground.width)
        layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        layer.paste(
            foreground.resize((width, height), Image.LANCZOS),
            ((size - width) // 2, (size - height) // 2),
        )
        layer.save(res / f"mipmap-{density}" / "ic_launcher_foreground.png")

    (res / "mipmap-anydpi-v26").mkdir(exist_ok=True)
    (res / "mipmap-anydpi-v26" / "ic_launcher.xml").write_text(
        '''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
'''
    )
    (res / "values" / "ic_launcher_background.xml").write_text(
        '''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#%02X%02X%02X</color>
</resources>
''' % teal
    )


def main() -> None:
    ensure_dirs()
    master = generate_icon_files()
    print("Generated App Store assets in:", OUTPUT_DIR)


if __name__ == "__main__":
    main()

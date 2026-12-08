"""
Generate 3-variant iOS 18+ / iOS 26 Liquid Glass App Icons for CloudDrive:
  1. AppIcon-Light.png  (1024x1024, RGB  no alpha)
  2. AppIcon-Dark.png   (1024x1024, RGBA transparent background)
  3. AppIcon-Tinted.png (1024x1024, RGBA transparent background, monochrome grayscale luminosity mask)
Rendered at 2048x2048 supersampled and downsampled via LANCZOS to 1024x1024.
Glyph stays inside ~70% center safe zone.
"""

import os
import math
from PIL import Image, ImageDraw, ImageChops, ImageFilter

SIZE_HI = 2048
SIZE_OUT = 1024

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
ICONSET_DIR = os.path.normpath(
    os.path.join(SCRIPT_DIR, "..", "ios", "App", "App", "Assets.xcassets", "AppIcon.appiconset")
)


def make_vertical_gradient(size: int, top_rgb, bottom_rgb) -> Image.Image:
    grad = Image.new("RGBA", (1, size))
    for y in range(size):
        t = y / (size - 1)
        r = int(top_rgb[0] + (bottom_rgb[0] - top_rgb[0]) * t)
        g = int(top_rgb[1] + (bottom_rgb[1] - top_rgb[1]) * t)
        b = int(top_rgb[2] + (bottom_rgb[2] - top_rgb[2]) * t)
        grad.putpixel((0, y), (r, g, b, 255))
    return grad.resize((size, size), Image.Resampling.BILINEAR)


def make_diagonal_gradient(size: int, tl_rgb, br_rgb) -> Image.Image:
    # Build smooth 256x256 gradient and resize up cleanly
    g_small = Image.new("RGBA", (256, 256))
    px = g_small.load()
    for y in range(256):
        for x in range(256):
            t = (x + y) / 510.0
            r = int(tl_rgb[0] + (br_rgb[0] - tl_rgb[0]) * t)
            g = int(tl_rgb[1] + (br_rgb[1] - tl_rgb[1]) * t)
            b = int(tl_rgb[2] + (br_rgb[2] - tl_rgb[2]) * t)
            px[x, y] = (r, g, b, 255)
    return g_small.resize((size, size), Image.Resampling.BILINEAR)


def build_cloud_mask(size: int) -> Image.Image:
    """
    Create crisp silhouette mask of a modern Apple-style Cloud glyph
    fitting comfortably inside the central ~68% safe zone of a 2048x2048 canvas.
    """
    mask = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(mask)
    cx, cy = size // 2, size // 2 + 40

    # Cloud spans approx X: [324..1724] (width 1400 ~= 68.4%), Y: [490..1510] (height 1020 ~= 50%)
    # Left lobe
    r_left = 290
    d.ellipse([cx - 690, cy + 40 - r_left, cx - 690 + 2 * r_left, cy + 40 + r_left], fill=255)
    # Right lobe
    r_right = 240
    d.ellipse([cx + 690 - 2 * r_right, cy + 90 - r_right, cx + 690, cy + 90 + r_right], fill=255)
    # Center-left main tall dome
    r_main = 395
    d.ellipse([cx - 50 - r_main, cy - 160 - r_main, cx - 50 + r_main, cy - 160 + r_main], fill=255)
    # Center-right secondary dome
    r_sec = 275
    d.ellipse([cx + 280 - r_sec, cy - 35 - r_sec, cx + 280 + r_sec, cy - 35 + r_sec], fill=255)
    # Flat bottom bridge connecting left & right lobes smoothly
    d.rectangle([cx - 690 + r_left, cy + 40, cx + 690 - r_right, cy + 330], fill=255)
    # Bottom rounded corners alignment
    d.rectangle([cx - 430, cy - 120, cx + 450, cy + 330], fill=255)
    return mask


def build_arrow_cutout_mask(size: int) -> Image.Image:
    """
    Clean rounded bidirectional sync / cloud-drive arrow motif centered in the cloud.
    """
    mask = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(mask)
    cx, cy = size // 2, size // 2 + 125

    # Vertical shaft (capsule)
    sw = 54
    top_y = cy - 230
    bot_y = cy + 60
    d.rounded_rectangle([cx - sw, top_y, cx + sw, bot_y], radius=sw, fill=255)

    # Downward chevron / arrowhead
    ah_w = 210
    ah_top = cy - 30
    ah_tip = cy + 175
    # Thick smooth rounded strokes for chevron
    stroke = 96
    p_left = (cx - ah_w, ah_top)
    p_mid = (cx, ah_tip)
    p_right = (cx + ah_w, ah_top)
    d.line([p_left, p_mid, p_right], fill=255, width=stroke, joint="curve")
    r_cap = stroke // 2
    for px, py in (p_left, p_mid, p_right):
        d.ellipse([px - r_cap, py - r_cap, px + r_cap, py + r_cap], fill=255)

    return mask


def apply_mask(fill_img: Image.Image, mask_l: Image.Image) -> Image.Image:
    out = fill_img.copy()
    existing_a = out.split()[3]
    combined_a = ImageChops.multiply(existing_a, mask_l)
    out.putalpha(combined_a)
    return out


def generate_icons():
    os.makedirs(ICONSET_DIR, exist_ok=True)
    cloud_mask = build_cloud_mask(SIZE_HI)
    arrow_mask = build_arrow_cutout_mask(SIZE_HI)

    # Subtract arrow from cloud body cleanly, or draw crisp inner badge
    cloud_body_mask = ImageChops.subtract(cloud_mask, arrow_mask)

    # ---------------------------------------------------------
    # 1. AppIcon-Light.png (RGB, no alpha channel)
    # ---------------------------------------------------------
    bg_light = make_vertical_gradient(SIZE_HI, (246, 249, 255), (222, 232, 250))

    # Subtle ambient shadow under cloud for depth
    shadow = Image.new("RGBA", (SIZE_HI, SIZE_HI), (0, 0, 0, 0))
    shadow_alpha = cloud_mask.point(lambda p: int(p * 0.16))
    shadow.paste((20, 45, 110, 255), (0, 28), shadow_alpha)
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=36))
    light_canvas = Image.alpha_composite(bg_light, shadow)

    # Cloud body in rich Apple cobalt/indigo gradient
    cloud_fill_light = make_diagonal_gradient(SIZE_HI, (45, 140, 255), (54, 72, 224))
    cloud_layer_light = apply_mask(cloud_fill_light, cloud_body_mask)

    # Crisp luminous cyan-white arrow inside
    arrow_fill_light = make_vertical_gradient(SIZE_HI, (255, 255, 255), (218, 238, 255))
    arrow_layer_light = apply_mask(arrow_fill_light, arrow_mask)

    light_canvas = Image.alpha_composite(light_canvas, cloud_layer_light)
    light_canvas = Image.alpha_composite(light_canvas, arrow_layer_light)
    light_out = light_canvas.convert("RGB").resize((SIZE_OUT, SIZE_OUT), Image.Resampling.LANCZOS)
    light_path = os.path.join(ICONSET_DIR, "AppIcon-Light.png")
    light_out.save(light_path, format="PNG", optimize=True)

    # ---------------------------------------------------------
    # 2. AppIcon-Dark.png (RGBA, transparent background)
    # ---------------------------------------------------------
    dark_canvas = Image.new("RGBA", (SIZE_HI, SIZE_HI), (0, 0, 0, 0))
    cloud_fill_dark = make_diagonal_gradient(SIZE_HI, (68, 178, 255), (96, 102, 255))
    cloud_layer_dark = apply_mask(cloud_fill_dark, cloud_body_mask)

    # Subtle luminous inner arrow in bright ice-white
    arrow_fill_dark = make_vertical_gradient(SIZE_HI, (255, 255, 255), (205, 235, 255))
    arrow_layer_dark = apply_mask(arrow_fill_dark, arrow_mask)

    dark_canvas = Image.alpha_composite(dark_canvas, cloud_layer_dark)
    dark_canvas = Image.alpha_composite(dark_canvas, arrow_layer_dark)
    dark_out = dark_canvas.resize((SIZE_OUT, SIZE_OUT), Image.Resampling.LANCZOS)
    dark_path = os.path.join(ICONSET_DIR, "AppIcon-Dark.png")
    dark_out.save(dark_path, format="PNG", optimize=True)

    # ---------------------------------------------------------
    # 3. AppIcon-Tinted.png (RGBA, transparent background, monochrome luminosity mask)
    # ---------------------------------------------------------
    tinted_canvas = Image.new("RGBA", (SIZE_HI, SIZE_HI), (0, 0, 0, 0))
    # Monochrome grayscale-white gradient for the cloud, bright white for the inner arrow
    cloud_fill_tinted = make_vertical_gradient(SIZE_HI, (242, 242, 242), (178, 178, 178))
    cloud_layer_tinted = apply_mask(cloud_fill_tinted, cloud_body_mask)

    arrow_fill_tinted = make_vertical_gradient(SIZE_HI, (255, 255, 255), (255, 255, 255))
    arrow_layer_tinted = apply_mask(arrow_fill_tinted, arrow_mask)

    tinted_canvas = Image.alpha_composite(tinted_canvas, cloud_layer_tinted)
    tinted_canvas = Image.alpha_composite(tinted_canvas, arrow_layer_tinted)
    tinted_out = tinted_canvas.resize((SIZE_OUT, SIZE_OUT), Image.Resampling.LANCZOS)
    tinted_path = os.path.join(ICONSET_DIR, "AppIcon-Tinted.png")
    tinted_out.save(tinted_path, format="PNG", optimize=True)

    # Verify properties
    for name in ("AppIcon-Light.png", "AppIcon-Dark.png", "AppIcon-Tinted.png"):
        p = os.path.join(ICONSET_DIR, name)
        im = Image.open(p)
        corner_px = im.getpixel((0, 0))
        print(f"Verified {name}: size={im.size}, mode={im.mode}, top-left={corner_px}")
        assert im.size == (1024, 1024)
        if name == "AppIcon-Light.png":
            assert im.mode == "RGB"
        else:
            assert im.mode == "RGBA"
            assert corner_px[3] == 0
        if name == "AppIcon-Tinted.png":
            center_px = im.getpixel((512, 512))
            assert center_px[0] == center_px[1] == center_px[2]


if __name__ == "__main__":
    generate_icons()

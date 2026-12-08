import glob
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

BRAIN_DIR = r"C:\Users\robbi\.gemini\antigravity\brain\ac1fc4aa-41a7-4628-a8f9-614e95ed4b05"
OUT_UI = r"c:\Projects\golems-revival\assets\ui"
OUT_ICO = os.path.join(OUT_UI, "icons")
os.makedirs(OUT_UI, exist_ok=True)
os.makedirs(OUT_ICO, exist_ok=True)


def find_latest(prefix: str) -> str:
    matches = glob.glob(os.path.join(BRAIN_DIR, f"{prefix}*.jpg")) + glob.glob(os.path.join(BRAIN_DIR, f"{prefix}*.png"))
    if not matches:
        raise FileNotFoundError(f"Missing generated asset matching {prefix}* in {BRAIN_DIR}")
    matches.sort(key=os.path.getmtime, reverse=True)
    return matches[0]


def chroma_key_magenta(im: Image.Image, lo: float = 16.0, hi: float = 46.0) -> Image.Image:
    arr = np.array(im.convert("RGBA"), dtype=np.float32)
    r, g, b = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    # Magenta strength above green channel
    mag = np.minimum(r, b) - g
    alpha = np.clip(1.0 - (mag - lo) / (hi - lo), 0.0, 1.0)

    # Despill magenta fringe on semi-transparent edge pixels
    spill = mag > 2.0
    cap = g + 10.0
    arr[:, :, 0] = np.where(spill, np.minimum(r, cap), r)
    arr[:, :, 2] = np.where(spill, np.minimum(b, cap), b)
    arr[:, :, 3] = alpha * 255.0
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def trim_alpha(im: Image.Image, pad: int = 4) -> Image.Image:
    bbox = im.getchannel("A").point(lambda a: 255 if a > 10 else 0).getbbox()
    if bbox is None:
        return im
    x0, y0, x1, y1 = bbox
    x0 = max(0, x0 - pad)
    y0 = max(0, y0 - pad)
    x1 = min(im.width, x1 + pad)
    y1 = min(im.height, y1 + pad)
    return im.crop((x0, y0, x1, y1))


def mirror_h(im: Image.Image) -> Image.Image:
    w, h = im.size
    left = im.crop((0, 0, w // 2, h))
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(left, (0, 0))
    out.paste(left.transpose(Image.FLIP_LEFT_RIGHT), (w - w // 2, 0))
    return out


def mirror_4way(im: Image.Image) -> Image.Image:
    w, h = im.size
    tl = im.crop((0, 0, w // 2, h // 2))
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    out.paste(tl, (0, 0))
    out.paste(tl.transpose(Image.FLIP_LEFT_RIGHT), (w - w // 2, 0))
    out.paste(tl.transpose(Image.FLIP_TOP_BOTTOM), (0, h - h // 2))
    out.paste(tl.transpose(Image.FLIP_LEFT_RIGHT).transpose(Image.FLIP_TOP_BOTTOM), (w - w // 2, h - h // 2))
    return out


def fit_square(im: Image.Image, size: int, margin: int = 8) -> Image.Image:
    inner = size - margin * 2
    scale = min(inner / im.width, inner / im.height)
    nw, nh = max(1, int(round(im.width * scale))), max(1, int(round(im.height * scale)))
    resized = im.resize((nw, nh), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.paste(resized, ((size - nw) // 2, (size - nh) // 2), resized)
    return canvas


def clear_center_circle(im: Image.Image, frac: float = 0.372) -> Image.Image:
    arr = np.array(im, dtype=np.float32)
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    dist = np.sqrt((xx - w * 0.5) ** 2 + (yy - h * 0.5) ** 2) / (min(w, h))
    # Smoothly zero alpha inside frac - 0.008..frac
    mask = np.clip((dist - (frac - 0.008)) / 0.008, 0.0, 1.0)
    arr[:, :, 3] *= mask
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def clear_center_octagon(im: Image.Image, apothem_frac: float = 0.305) -> Image.Image:
    arr = np.array(im, dtype=np.float32)
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    nx = np.abs(xx - w * 0.5) / (w * 0.5)
    ny = np.abs(yy - h * 0.5) / (h * 0.5)
    # Regular octagon SDF (apothem = a -> max(|x|, |y|) vs (|x|+|y|)/sqrt(2))
    oct_d = np.maximum(np.maximum(nx, ny), (nx + ny) * 0.7071)
    lim = apothem_frac * 2.0
    mask = np.clip((oct_d - (lim - 0.02)) / 0.02, 0.0, 1.0)
    arr[:, :, 3] *= mask
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def darken_card_well(im: Image.Image, y_frac: float = 0.62) -> Image.Image:
    arr = np.array(im, dtype=np.float32)
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    in_x = np.clip(np.minimum(xx / (w * 0.14), (w - xx) / (w * 0.14)), 0.0, 1.0)
    in_y = np.clip((yy / h - y_frac) / 0.06, 0.0, 1.0) * np.clip((0.91 - yy / h) / 0.04, 0.0, 1.0)
    darken = 1.0 - 0.52 * in_x * in_y
    arr[:, :, 0] *= darken
    arr[:, :, 1] *= darken
    arr[:, :, 2] *= darken
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def darken_card_ribbon(im: Image.Image) -> Image.Image:
    """Darken silver title ribbon interior so cream display titles have crisp contrast while preserving silver outer rim."""
    arr = np.array(im, dtype=np.float32)
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    yf = yy / float(h)
    xf = xx / float(w)
    # Tapered x bounds match the hexagonal title banner ends (y=0.545..0.648)
    y_dist = np.abs(yf - 0.596)
    x_pad = 0.115 + np.clip(y_dist / 0.052, 0.0, 1.0) * 0.030
    mx = np.clip((xf - x_pad) / 0.025, 0.0, 1.0) * np.clip(((1.0 - x_pad) - xf) / 0.025, 0.0, 1.0)
    my = np.clip((yf - 0.545) / 0.015, 0.0, 1.0) * np.clip((0.648 - yf) / 0.015, 0.0, 1.0)
    mask = mx * my
    factor = 1.0 - 0.80 * mask
    arr[:, :, 0] *= factor
    arr[:, :, 1] *= factor
    arr[:, :, 2] *= factor
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def polish_primary_gold_btn(im: Image.Image) -> Image.Image:
    """Resize to (360, 60) and flatten the inner horizontal plaque into a smooth dark-bronze gradient with zero middle seam."""
    im = im.resize((360, 60), Image.LANCZOS)
    arr = np.array(im, dtype=np.float32)
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    # Feathered mask over inner horizontal plate inside pointed diamond ends
    y_norm = (yy - 13.0) / 34.0
    mx = np.clip((xx - 68.0) / 4.0, 0.0, 1.0) * np.clip((292.0 - xx) / 4.0, 0.0, 1.0)
    my = np.clip((yy - 13.0) / 4.0, 0.0, 1.0) * np.clip((47.0 - yy) / 4.0, 0.0, 1.0)
    m = mx * my
    # Rich dark bronze satin gradient: (32, 23, 10) -> (48, 34, 15) -> (24, 17, 7)
    t = np.clip(y_norm, 0.0, 1.0)
    top_rgb = np.array([32.0, 23.0, 10.0], dtype=np.float32)
    mid_rgb = np.array([48.0, 34.0, 15.0], dtype=np.float32)
    bot_rgb = np.array([24.0, 17.0, 7.0], dtype=np.float32)
    up = np.clip(t * 2.0, 0.0, 1.0)
    dn = np.clip((t - 0.5) * 2.0, 0.0, 1.0)
    for c in range(3):
        grad_c = np.where(t <= 0.5, top_rgb[c] * (1.0 - up) + mid_rgb[c] * up, mid_rgb[c] * (1.0 - dn) + bot_rgb[c] * dn)
        arr[:, :, c] = arr[:, :, c] * (1.0 - m) + grad_c * m
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def stabilize_9s_center(im: Image.Image, mx: int, my: int) -> Image.Image:
    """Replicate a clean 4px inner strip across horizontal/vertical edge spans so StyleBoxTexture never warps."""
    w, h = im.size
    out = im.copy()
    # Top and bottom edge strips averaged smoothly
    top_col = im.crop((w // 2 - 4, 0, w // 2 + 4, my)).resize((w - mx * 2, my), Image.BILINEAR)
    bot_col = im.crop((w // 2 - 4, h - my, w // 2 + 4, h)).resize((w - mx * 2, my), Image.BILINEAR)
    left_row = im.crop((0, h // 2 - 4, mx, h // 2 + 4)).resize((mx, h - my * 2), Image.BILINEAR)
    right_row = im.crop((w - mx, h // 2 - 4, w, h // 2 + 4)).resize((mx, h - my * 2), Image.BILINEAR)
    center = im.crop((w // 2 - 12, h // 2 - 12, w // 2 + 12, h // 2 + 12)).resize((w - mx * 2, h - my * 2), Image.BILINEAR)
    out.paste(top_col, (mx, 0))
    out.paste(bot_col, (mx, h - my))
    out.paste(left_row, (0, my))
    out.paste(right_row, (w - mx, my))
    out.paste(center, (mx, my))
    return out


def process_generated_assets() -> None:
    print("Processing generated AI assets...")
    # 1. Full-bleed Title Splash
    splash = Image.open(find_latest("raw_title_hero_splash")).convert("RGB")
    splash = splash.resize((1920, 1080), Image.LANCZOS)
    splash.save(os.path.join(OUT_UI, "title_hero_splash.png"), optimize=True)

    # 2. Title Crest Emblem
    crest = chroma_key_magenta(Image.open(find_latest("raw_title_crest_emblem")))
    crest = mirror_h(trim_alpha(crest, 6))
    crest = fit_square(crest, 384, 12)
    crest.save(os.path.join(OUT_UI, "title_crest_emblem.png"), optimize=True)

    # 3. Circular Minimap Bezel
    bezel = chroma_key_magenta(Image.open(find_latest("raw_hud_minimap_bezel")))
    bezel = mirror_4way(trim_alpha(bezel, 4))
    bezel = fit_square(bezel, 512, 8)
    bezel = clear_center_circle(bezel, 0.376)
    bezel.save(os.path.join(OUT_UI, "hud_minimap_bezel.png"), optimize=True)

    # 4. Octagonal Hero Portrait Medallion
    med = chroma_key_magenta(Image.open(find_latest("raw_portrait_medallion_frame")))
    med = mirror_4way(trim_alpha(med, 4))
    med = fit_square(med, 256, 6)
    med = clear_center_octagon(med, 0.305)
    med.save(os.path.join(OUT_UI, "portrait_medallion_frame.png"), optimize=True)

    # 5 & 6. Standard & Mythic Tarot Cards (no mid-cut mirror_h so zero center seam)
    for raw_key, out_name in [
        ("raw_card_tarot_standard", "card_tarot_standard.png"),
        ("raw_card_tarot_mythic", "card_tarot_mythic.png"),
    ]:
        c = chroma_key_magenta(Image.open(find_latest(raw_key)))
        c = trim_alpha(c, 4)
        c = c.resize((360, 520), Image.LANCZOS)
        c = darken_card_well(c, 0.62)
        if out_name == "card_tarot_standard.png":
            c = darken_card_ribbon(c)
        c.save(os.path.join(OUT_UI, out_name), optimize=True)

    # 7. Primary Gold Button 9-slice (360x60 dark-bronze velvet interior + crisp gold chamfer & sapphire ends)
    btn = chroma_key_magenta(Image.open(find_latest("raw_btn_primary_gold")))
    btn = polish_primary_gold_btn(mirror_4way(trim_alpha(btn, 4)))
    btn.save(os.path.join(OUT_UI, "btn_primary_9s.png"), optimize=True)

    # 8. Primary Ornate Panel 9-slice (use raw AI frame if present, else precision-sculpted Hextech bevel plate)
    pnl_matches = glob.glob(os.path.join(BRAIN_DIR, "raw_panel_ornate_frame*.jpg")) + glob.glob(os.path.join(BRAIN_DIR, "raw_panel_ornate_frame*.png"))
    if pnl_matches:
        pnl_matches.sort(key=os.path.getmtime, reverse=True)
        pnl = chroma_key_magenta(Image.open(pnl_matches[0]))
        pnl = mirror_4way(trim_alpha(pnl, 4)).resize((256, 256), Image.LANCZOS)
        pnl = stabilize_9s_center(pnl, 46, 46)
    else:
        pnl = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        dp = ImageDraw.Draw(pnl)
        # Soft drop shadow
        sh = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        ImageDraw.Draw(sh).polygon(chamfer_poly(8, 8, 247, 247, 16), fill=(0, 0, 0, 185))
        pnl = Image.alpha_composite(pnl, sh.filter(ImageFilter.GaussianBlur(5)))
        dp = ImageDraw.Draw(pnl)
        # Outer dark bronze bevel, main brushed bronze rim, top specular catchlight
        dp.polygon(chamfer_poly(7, 7, 248, 248, 16), fill=(11, 17, 32, 242), outline=(92, 69, 32, 255), width=4)
        dp.polygon(chamfer_poly(9, 9, 246, 246, 15), outline=(198, 161, 91, 255), width=2)
        dp.line([(24, 9), (231, 9)], fill=(238, 214, 156, 245), width=2)
        dp.line([(9, 24), (24, 9)], fill=(238, 214, 156, 220), width=2)
        dp.line([(231, 9), (246, 24)], fill=(214, 178, 112, 200), width=2)
        # Inset fine hairline + chamfered corner diamond brackets
        dp.polygon(chamfer_poly(15, 15, 240, 240, 12), outline=(198, 161, 91, 105), width=1)
        for cx, cy in [(18, 18), (237, 18), (18, 237), (237, 237)]:
            dp.polygon([(cx, cy - 5), (cx + 5, cy), (cx, cy + 5), (cx - 5, cy)], fill=(198, 161, 91, 245), outline=(240, 220, 170, 255))
            dp.polygon([(cx, cy - 2), (cx + 2, cy), (cx, cy + 2), (cx - 2, cy)], fill=(46, 211, 234, 240))
        pnl = add_stone_grain(pnl, amp=3.0, seed=42)
    arr = np.array(pnl, dtype=np.float32)
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    inside = (xx >= 24) & (xx <= w - 24) & (yy >= 24) & (yy <= h - 24)
    rng = np.random.default_rng(42)
    noise = rng.uniform(-3.0, 3.0, (h, w))
    arr[:, :, 0] = np.where(inside, 11.0 + noise, arr[:, :, 0])
    arr[:, :, 1] = np.where(inside, 17.0 + noise, arr[:, :, 1])
    arr[:, :, 2] = np.where(inside, 32.0 + noise, arr[:, :, 2])
    arr[:, :, 3] = np.where(inside, 238.0, arr[:, :, 3])
    pnl = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    pnl.save(os.path.join(OUT_UI, "panel_primary_9s.png"), optimize=True)


def chamfer_poly(x0: int, y0: int, x1: int, y1: int, c: int):
    return [
        (x0 + c, y0), (x1 - c, y0),
        (x1, y0 + c), (x1, y1 - c),
        (x1 - c, y1), (x0 + c, y1),
        (x0, y1 - c), (x0, y0 + c),
    ]


def add_stone_grain(im: Image.Image, mask_alpha_min: int = 120, amp: float = 3.5, seed: int = 7) -> Image.Image:
    arr = np.array(im, dtype=np.float32)
    rng = np.random.default_rng(seed)
    n = rng.uniform(-amp, amp, (im.height, im.width))
    m = arr[:, :, 3] > mask_alpha_min
    for ch in range(3):
        arr[:, :, ch] = np.where(m, arr[:, :, ch] + n, arr[:, :, ch])
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def synthesize_architectural_ui() -> None:
    print("Synthesizing Astral Reliquary architectural HUD chassis & 9-slice plates...")
    # A. panel_inset_9s.png (128x128) — deep recessed dark socket
    p_in = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(p_in)
    d.polygon(chamfer_poly(2, 2, 125, 125, 10), fill=(7, 11, 20, 240), outline=(92, 118, 156, 155), width=2)
    d.polygon(chamfer_poly(5, 5, 122, 122, 8), outline=(198, 161, 91, 90), width=1)
    p_in = add_stone_grain(p_in, amp=2.8, seed=11)
    p_in.save(os.path.join(OUT_UI, "panel_inset_9s.png"), optimize=True)

    # B. btn_secondary_9s.png (256x64) — dark slate interior + bright tintable border rim so modulate never washes out text
    bs = Image.new("RGBA", (256, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(bs)
    d.polygon(chamfer_poly(2, 2, 253, 61, 10), fill=(64, 76, 102, 244), outline=(245, 248, 255, 255), width=2)
    d.polygon(chamfer_poly(5, 5, 250, 58, 8), fill=(46, 56, 78, 242), outline=(225, 235, 250, 215), width=1)
    d.line([(16, 4), (239, 4)], fill=(255, 255, 255, 220), width=1)
    bs = add_stone_grain(bs, amp=2.2, seed=19)
    bs.save(os.path.join(OUT_UI, "btn_secondary_9s.png"), optimize=True)

    # C. btn_nav_9s.png (320x58) — pointed hexagonal Hextech nav plate (neutral light tintable)
    bn = Image.new("RGBA", (320, 58), (0, 0, 0, 0))
    d = ImageDraw.Draw(bn)
    pts_outer = [(20, 3), (299, 3), (316, 29), (299, 54), (20, 54), (3, 29)]
    pts_inner = [(23, 7), (296, 7), (310, 29), (296, 50), (23, 50), (9, 29)]
    d.polygon(pts_outer, fill=(140, 156, 184, 238), outline=(250, 246, 235, 255), width=2)
    d.polygon(pts_inner, fill=(96, 114, 146, 236), outline=(226, 214, 184, 210), width=1)
    # Tiny diamond finials at tips
    d.polygon([(14, 29), (20, 23), (26, 29), (20, 35)], fill=(230, 245, 255, 235))
    d.polygon([(294, 29), (300, 23), (306, 29), (300, 35)], fill=(230, 245, 255, 235))
    bn = add_stone_grain(bn, amp=2.0, seed=23)
    bn.save(os.path.join(OUT_UI, "btn_nav_9s.png"), optimize=True)

    # D. bar_frame_9s.png (128x28) & bar_fill_9s.png (64x20)
    bf = Image.new("RGBA", (128, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(bf)
    d.polygon(chamfer_poly(1, 1, 126, 26, 5), fill=(6, 10, 18, 245), outline=(146, 120, 74, 220), width=2)
    bf.save(os.path.join(OUT_UI, "bar_frame_9s.png"), optimize=True)

    bfl = Image.new("RGBA", (64, 20), (0, 0, 0, 0))
    arr = np.zeros((20, 64, 4), dtype=np.uint8)
    for y in range(20):
        # Smooth metallic top gloss highlight
        lum = int(255 - abs(y - 6) * 4.5)
        arr[y, :, 0] = lum
        arr[y, :, 1] = lum
        arr[y, :, 2] = min(255, lum + 5)
        arr[y, :, 3] = 248 if 2 <= y <= 17 else 140
    Image.fromarray(arr, "RGBA").save(os.path.join(OUT_UI, "bar_fill_9s.png"), optimize=True)

    # E. hud_console_chassis.png (1520x360) — non-rectangular stepped bottom command pedestal
    ch = Image.new("RGBA", (1520, 360), (0, 0, 0, 0))
    d = ImageDraw.Draw(ch)
    # Stepped architectural silhouette matching Hero left pedestal (higher) -> Unit Deck right bridge
    poly = [
        (36, 18), (508, 18), (538, 48), (1474, 48),
        (1506, 82), (1506, 344), (14, 344), (14, 44)
    ]
    shadow = Image.new("RGBA", (1520, 360), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).polygon(poly, fill=(0, 0, 0, 210))
    shadow = shadow.filter(ImageFilter.GaussianBlur(10))
    ch = Image.alpha_composite(ch, shadow)
    d = ImageDraw.Draw(ch)
    d.polygon(poly, fill=(10, 16, 30, 244), outline=(198, 161, 91, 245), width=4)
    inner_poly = [
        (42, 26), (502, 26), (532, 56), (1468, 56),
        (1496, 86), (1496, 336), (24, 336), (24, 50)
    ]
    d.polygon(inner_poly, outline=(236, 212, 154, 110), width=1)
    # Recessed well strip behind top Resource/Tier bar & Unit cards
    d.polygon(chamfer_poly(36, 62, 1484, 114, 8), fill=(6, 10, 20, 215), outline=(56, 120, 175, 110), width=1)
    d.polygon(chamfer_poly(516, 124, 1486, 326, 10), fill=(6, 9, 18, 220), outline=(198, 161, 91, 130), width=2)
    # Glowing cyan corner diamond accents
    for pt in [(36, 18), (508, 18), (1474, 48)]:
        px, py = pt
        d.polygon([(px, py - 5), (px + 5, py), (px, py + 5), (px - 5, py)], fill=(46, 211, 234, 240))
    ch = add_stone_grain(ch, amp=3.0, seed=31)
    ch.save(os.path.join(OUT_UI, "hud_console_chassis.png"), optimize=True)

    # F. hud_keystone_banner.png (1080x160) — tapered top-center match clock keystone
    ks = Image.new("RGBA", (1080, 160), (0, 0, 0, 0))
    ks_poly = [(18, 8), (1062, 8), (1020, 116), (650, 116), (620, 148), (460, 148), (430, 116), (60, 116)]
    ks_sh = Image.new("RGBA", (1080, 160), (0, 0, 0, 0))
    ImageDraw.Draw(ks_sh).polygon(ks_poly, fill=(0, 0, 0, 195))
    ks = Image.alpha_composite(ks, ks_sh.filter(ImageFilter.GaussianBlur(7)))
    d = ImageDraw.Draw(ks)
    d.polygon(ks_poly, fill=(10, 16, 30, 242), outline=(198, 161, 91, 240), width=3)
    d.polygon([(38, 16), (1042, 16), (1008, 108), (642, 108), (614, 138), (466, 138), (438, 108), (72, 108)],
              outline=(236, 212, 154, 115), width=1)
    # Center clock notch highlight
    d.polygon([(450, 14), (630, 14), (608, 134), (472, 134)], fill=(7, 11, 22, 245), outline=(198, 161, 91, 175), width=2)
    ks = add_stone_grain(ks, amp=2.8, seed=41)
    ks.save(os.path.join(OUT_UI, "hud_keystone_banner.png"), optimize=True)

    # G. hud_forge_dock.png (680x350) — angled bottom-right Monolith Forge plate
    fd = Image.new("RGBA", (680, 350), (0, 0, 0, 0))
    fd_poly = [(48, 16), (664, 16), (664, 336), (16, 336), (16, 56)]
    fd_sh = Image.new("RGBA", (680, 350), (0, 0, 0, 0))
    ImageDraw.Draw(fd_sh).polygon(fd_poly, fill=(0, 0, 0, 200))
    fd = Image.alpha_composite(fd, fd_sh.filter(ImageFilter.GaussianBlur(8)))
    d = ImageDraw.Draw(fd)
    d.polygon(fd_poly, fill=(10, 16, 30, 242), outline=(198, 161, 91, 235), width=3)
    d.polygon([(52, 24), (656, 24), (656, 328), (24, 328), (24, 60)], outline=(236, 212, 154, 105), width=1)
    fd = add_stone_grain(fd, amp=2.8, seed=53)
    fd.save(os.path.join(OUT_UI, "hud_forge_dock.png"), optimize=True)

    # H. divider_ornament.png (512x24) — tapering gold line + central cyan diamond
    dv = Image.new("RGBA", (512, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(dv)
    for x in range(16, 496):
        t = 1.0 - abs(x - 256) / 240.0
        a = int(235 * (t ** 0.7))
        d.line([(x, 11), (x, 12)], fill=(214, 178, 108, a))
    d.polygon([(246, 12), (256, 3), (266, 12), (256, 21)], fill=(198, 161, 91, 255), outline=(250, 232, 180, 255))
    d.polygon([(251, 12), (256, 7), (261, 12), (256, 17)], fill=(46, 211, 234, 255))
    dv.save(os.path.join(OUT_UI, "divider_ornament.png"), optimize=True)

    # I. ui_rune_foil_mask.png (512x512 RGB tileable mask)
    w, h = 512, 512
    mask_r = Image.new("L", (w, h), 0)
    dr = ImageDraw.Draw(mask_r)
    for k in range(0, w, 64):
        dr.line([(k, 0), (k, h)], fill=90, width=1)
        dr.line([(0, k), (w, k)], fill=90, width=1)
        for j in range(0, h, 64):
            dr.polygon([(k + 32, j + 8), (k + 56, j + 32), (k + 32, j + 56), (k + 8, j + 32)], outline=220)
            dr.ellipse([k + 26, j + 26, k + 38, j + 38], outline=180)
    yy, xx = np.mgrid[0:h, 0:w]
    foil = ((np.sin((xx + yy) * 0.14) * 0.5 + 0.5) * 180 + 60).astype(np.uint8)
    rng = np.random.default_rng(77)
    stone = np.clip(128 + rng.normal(0, 32, (h, w)), 0, 255).astype(np.uint8)
    rgb = np.stack([np.array(mask_r), foil, stone], axis=-1)
    Image.fromarray(rgb, "RGB").save(os.path.join(OUT_UI, "ui_rune_foil_mask.png"), optimize=True)


def render_icons() -> None:
    print("Rendering 13 super-sampled brushed-gold/cyan metallic icons...")
    GOLD_HI = (242, 216, 152, 255)
    GOLD_MD = (198, 161, 91, 255)
    CYAN_HI = (94, 234, 255, 255)
    CYAN_MD = (46, 211, 234, 255)
    CRIM_HI = (255, 110, 128, 255)
    S = 192
    C = S // 2

    def finish(im: Image.Image, name: str):
        # Soft dark drop-outline behind bright strokes for legibility
        sh = im.getchannel("A").filter(ImageFilter.GaussianBlur(3))
        bg = Image.new("RGBA", (S, S), (4, 6, 12, 220))
        out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        out.paste(bg, (0, 2), sh)
        out = Image.alpha_composite(out, im)
        out.resize((48, 48), Image.LANCZOS).save(os.path.join(OUT_ICO, f"{name}.png"), optimize=True)

    # 1. ico_essence (faceted cyan aether crystal)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(C, 20), (144, C), (C, 172), (48, C)], fill=CYAN_MD, outline=GOLD_HI, width=5)
    d.polygon([(C, 36), (126, C), (C, 156), (66, C)], fill=CYAN_HI)
    d.polygon([(C, 36), (C, 156), (66, C)], fill=(185, 250, 255, 255))
    finish(im, "ico_essence")

    # 2. ico_vp (faceted golden Valor prism diamond)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(C, 18), (156, 74), (C, 174), (36, 74)], fill=GOLD_MD, outline=GOLD_HI, width=5)
    d.polygon([(C, 36), (130, 74), (C, 150), (62, 74)], fill=GOLD_HI)
    d.line([(36, 74), (156, 74)], fill=(255, 250, 220, 255), width=4)
    finish(im, "ico_vp")

    # 3. ico_kills (crossed antique bronze skull-breaker blades / horned helm crest)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(52, 34), (140, 34), (154, 88), (132, 134), (60, 134), (38, 88)], fill=(45, 55, 76, 255), outline=GOLD_HI, width=6)
    d.polygon([(62, 134), (130, 134), (124, 162), (68, 162)], fill=GOLD_MD, outline=GOLD_HI, width=4)
    d.polygon([(62, 76), (86, 86), (72, 100)], fill=CRIM_HI)
    d.polygon([(130, 76), (106, 86), (120, 100)], fill=CRIM_HI)
    finish(im, "ico_kills")

    # 4. ico_attack (crossed twin swords)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.line([(34, 158), (156, 36)], fill=GOLD_HI, width=14)
    d.line([(158, 158), (36, 36)], fill=GOLD_HI, width=14)
    d.line([(34, 158), (156, 36)], fill=(255, 252, 235, 255), width=5)
    d.line([(158, 158), (36, 36)], fill=(255, 252, 235, 255), width=5)
    d.line([(40, 120), (72, 152)], fill=CRIM_HI, width=10)
    d.line([(152, 120), (120, 152)], fill=CRIM_HI, width=10)
    finish(im, "ico_attack")

    # 5. ico_weapon (winged greatsword)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(C, 20), (114, 124), (78, 124)], fill=(220, 235, 255, 255), outline=GOLD_HI, width=4)
    d.rectangle([50, 122, 142, 138], fill=GOLD_MD, outline=GOLD_HI, width=3)
    d.rectangle([88, 138, 104, 168], fill=GOLD_MD, outline=GOLD_HI, width=3)
    d.ellipse([84, 162, 108, 178], fill=CYAN_HI)
    finish(im, "ico_weapon")

    # 6. ico_shield (faceted monolith shield)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(40, 32), (152, 32), (148, 106), (C, 168), (44, 106)], fill=(26, 42, 72, 255), outline=GOLD_HI, width=7)
    d.polygon([(C, 54), (116, 94), (C, 136), (76, 94)], fill=CYAN_HI)
    finish(im, "ico_shield")

    # 7. ico_cadence (triple wing / warp chevrons)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for dy, col in [(0, CYAN_HI), (34, GOLD_HI), (68, GOLD_MD)]:
        d.line([(42, 46 + dy), (C, 78 + dy), (150, 46 + dy)], fill=col, width=12)
    finish(im, "ico_cadence")

    # 8. ico_outpost (obelisk spire & pylon)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(C, 22), (122, 68), (132, 164), (60, 164), (70, 68)], fill=(32, 46, 74, 255), outline=GOLD_HI, width=6)
    d.polygon([(C, 48), (108, 80), (C, 118), (84, 80)], fill=CYAN_HI)
    finish(im, "ico_outpost")

    # 9. ico_sound_on
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(36, 74), (72, 74), (112, 40), (112, 152), (72, 118), (36, 118)], fill=GOLD_MD, outline=GOLD_HI, width=5)
    d.arc([100, 56, 150, 136], -55, 55, fill=CYAN_HI, width=9)
    d.arc([108, 36, 174, 156], -55, 55, fill=CYAN_MD, width=8)
    finish(im, "ico_sound_on")

    # 10. ico_sound_off
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(36, 74), (72, 74), (112, 40), (112, 152), (72, 118), (36, 118)], fill=(96, 108, 128, 255), outline=(170, 182, 200, 255), width=5)
    d.line([(124, 68), (168, 124)], fill=CRIM_HI, width=12)
    d.line([(168, 68), (124, 124)], fill=CRIM_HI, width=12)
    finish(im, "ico_sound_off")

    # 11. ico_menu (3 horizontal bars with diamond tips)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for y in [52, 96, 140]:
        d.rounded_rectangle([36, y - 9, 156, y + 9], radius=8, fill=GOLD_HI)
    finish(im, "ico_menu")

    # 12. ico_lock (beveled padlock)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.arc([58, 30, 134, 114], 180, 0, fill=CYAN_HI, width=12)
    d.rounded_rectangle([44, 82, 148, 162], radius=12, fill=GOLD_MD, outline=GOLD_HI, width=5)
    d.ellipse([86, 108, 106, 128], fill=(12, 19, 34, 255))
    finish(im, "ico_lock")

    # 13. ico_fullscreen (4 corner expand brackets)
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for sx, sy in [(1, 1), (-1, 1), (1, -1), (-1, -1)]:
        cx = 36 if sx > 0 else 156
        cy = 36 if sy > 0 else 156
        d.line([(cx, cy + sy * 44), (cx, cy), (cx + sx * 44, cy)], fill=GOLD_HI, width=12)
    finish(im, "ico_fullscreen")


if __name__ == "__main__":
    process_generated_assets()
    synthesize_architectural_ui()
    render_icons()
    print("PREP_UI_ASSETS_OK")

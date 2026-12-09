"""
Converts generated albedo & panoramic sky images into normalized seamless GL-Compatibility
terrain textures (Albedo, Sobel Tangent-Space Normal Map, Roughness Map, and wrap-blended Sky)
for Golems Revival.
"""
import os
import glob
import numpy as np
from PIL import Image, ImageFilter

SCRATCH_ROOT = r"C:\Users\robbi\.gemini\antigravity\brain\ac1fc4aa-41a7-4628-a8f9-614e95ed4b05"
OUT_DIR = r"c:\Projects\golems-revival\assets\textures\terrain"

SRC_PATTERNS = {
    "vaelora_ground": "vaelora_ground_albedo_*.*",
    "vaelora_road": "vaelora_road_albedo_*.*",
    "vaelora_sky": "vaelora_sky_*.*",
    "cindervault_ground": "cindervault_ground_albedo_*.*",
    "cindervault_road": "cindervault_road_albedo_*.*",
    "cindervault_sky": "cindervault_sky_*.*",
    "malakor_ground": "malakor_ground_albedo_*.*",
    "malakor_road": "malakor_road_albedo_*.*",
    "malakor_sky": "malakor_sky_*.*",
    "meridian_ground": "meridian_ground_albedo_*.*",
    "meridian_road": "meridian_road_albedo_*.*",
    "meridian_sky": "meridian_sky_*.*",
    "helios_ground": "helios_ground_albedo_*.*",
    "helios_road": "helios_road_albedo_*.*",
    "helios_sky": "helios_sky_*.*",
    "glaciar_ground": "glaciar_ground_albedo_*.*",
    "glaciar_road": "glaciar_road_albedo_*.*",
    "glaciar_sky": "glaciar_sky_*.*",
    "null_threshold_ground": "null_threshold_ground_albedo_*.*",
    "null_threshold_road": "null_threshold_road_albedo_*.*",
    "null_threshold_sky": "null_threshold_sky_*.*",
    "verdantia_ground": "verdantia_ground_albedo_*.*",
    "verdantia_road": "verdantia_road_albedo_*.*",
    "verdantia_sky": "verdantia_sky_*.*",
}


def find_latest(pattern: str) -> str:
    matches = sorted(glob.glob(os.path.join(SCRATCH_ROOT, pattern)))
    if not matches:
        raise FileNotFoundError(f"Missing texture matching {pattern}")
    return matches[-1]


def make_seamless_tile(img: Image.Image, size: int = 512) -> Image.Image:
    """Gentle 6% edge cross-blend after offset roll so UV tiling shows zero hard seam."""
    im = img.convert("RGB").resize((size, size), Image.Resampling.LANCZOS)
    arr = np.asarray(im, dtype=np.float32)
    # Periodic boundary blend within a narrow outer margin
    m = max(8, int(size * 0.06))
    rolled_x = np.roll(arr, size // 2, axis=1)
    # Build 1D cosine weight: 1 inside, smooth mix across half-seam only on border pixels
    w = np.ones((size, 1, 1), dtype=np.float32)
    ramp = 0.5 * (1.0 - np.cos(np.pi * np.arange(m, dtype=np.float32) / float(m)))
    w[:m, 0, 0] = 0.5 + 0.5 * ramp
    w[-m:, 0, 0] = 0.5 + 0.5 * ramp[::-1]
    blended = arr * w + np.roll(arr, 1, axis=0) * (1.0 - w)
    # Also average symmetric wrap strip gently over 8px at left/right & top/bottom edges
    out = arr.copy()
    k = 10
    for i in range(k):
        alpha = (i + 1) / float(2 * k)
        out[i, :] = arr[i, :] * (0.5 + alpha) + arr[size - 1 - i, :] * (0.5 - alpha)
        out[size - 1 - i, :] = arr[size - 1 - i, :] * (0.5 + alpha) + arr[i, :] * (0.5 - alpha)
    for j in range(k):
        alpha = (j + 1) / float(2 * k)
        tmp_l = out[:, j].copy()
        tmp_r = out[:, size - 1 - j].copy()
        out[:, j] = tmp_l * (0.5 + alpha) + tmp_r * (0.5 - alpha)
        out[:, size - 1 - j] = tmp_r * (0.5 + alpha) + tmp_l * (0.5 - alpha)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGB")


def synthesize_normal_and_rough(albedo_img: Image.Image, strength: float = 2.6, base_rough: float = 0.72) -> tuple[Image.Image, Image.Image]:
    gray = np.asarray(albedo_img.convert("L"), dtype=np.float32) / 255.0
    # Periodic central differences for clean seamless normal maps
    dx = (np.roll(gray, -1, axis=1) - np.roll(gray, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(gray, -1, axis=0) - np.roll(gray, 1, axis=0)) * 0.5 * strength
    nz = np.ones_like(gray)
    nx = -dx
    ny = -dy
    length = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    n_rgb = np.stack([
        (nx / length * 0.5 + 0.5) * 255.0,
        (ny / length * 0.5 + 0.5) * 255.0,
        (nz / length * 0.5 + 0.5) * 255.0,
    ], axis=-1)
    normal_img = Image.fromarray(np.clip(n_rgb, 0, 255).astype(np.uint8), mode="RGB")

    # Crevices (darker luminance) rougher, raised stone bevels slightly sleeker
    rough = np.clip(base_rough + (0.48 - gray) * 0.35, 0.28, 0.96)
    rough_img = Image.fromarray(np.clip(rough * 255.0, 0, 255).astype(np.uint8), mode="L")
    return normal_img, rough_img


def make_seamless_panorama(img: Image.Image, w: int = 2048, h: int = 1024) -> Image.Image:
    im = img.convert("RGB").resize((w, h), Image.Resampling.LANCZOS)
    arr = np.asarray(im, dtype=np.float32)
    # Horizontally blend a narrow 48px band across X=0/W seam for invisible 360 wrap
    k = 48
    out = arr.copy()
    for j in range(k):
        alpha = (j + 1) / float(2 * k)
        l_px = arr[:, j]
        r_px = arr[:, w - 1 - j]
        out[:, j] = l_px * (0.5 + alpha) + r_px * (0.5 - alpha)
        out[:, w - 1 - j] = r_px * (0.5 + alpha) + l_px * (0.5 - alpha)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), mode="RGB")


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    for key, pat in SRC_PATTERNS.items():
        src = find_latest(pat)
        im = Image.open(src)
        if key.endswith("_sky"):
            pano = make_seamless_panorama(im, 2048, 1024)
            out_p = os.path.join(OUT_DIR, f"{key}.png")
            pano.save(out_p, optimize=True)
            print(f"[BakeTerrain] Saved sky panorama {out_p} (2048x1024)")
        else:
            is_road = key.endswith("_road")
            alb = make_seamless_tile(im, 512)
            nrm, rgh = synthesize_normal_and_rough(
                alb,
                strength=3.0 if is_road else 2.5,
                base_rough=0.64 if is_road else 0.78,
            )
            alb.save(os.path.join(OUT_DIR, f"{key}_albedo.png"), optimize=True)
            nrm.save(os.path.join(OUT_DIR, f"{key}_normal.png"), optimize=True)
            rgh.save(os.path.join(OUT_DIR, f"{key}_rough.png"), optimize=True)
            print(f"[BakeTerrain] Baked PBR set for {key} (512x512 albedo/normal/rough)")


if __name__ == "__main__":
    main()

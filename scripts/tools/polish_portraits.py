"""
1. Cleans white-background studio cutouts across assets/concept-art/*.png using
   edge-connected flood-fill + 1.5px soft feather into an obsidian radial vignette,
   keeping internal white/silver character highlights intact.
2. Packages generated Ascension Relic icons into assets/ui/relics/relic_<key>.png (256x256).
"""
import glob
import os
import sys
from collections import deque
import numpy as np
from PIL import Image

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PORTRAIT_DIR = os.path.join(REPO_ROOT, "assets", "concept-art")
RELIC_OUT_DIR = os.path.join(REPO_ROOT, "assets", "ui", "relics")
BRAIN_DIR = r"C:\Users\robbi\.gemini\antigravity\brain\ac1fc4aa-41a7-4628-a8f9-614e95ed4b05"

RELIC_KEYS = [
    "relic_blades",
    "relic_pauldrons",
    "relic_crown",
    "relic_titan",
    "relic_aura_fire",
    "relic_aura_storm",
    "relic_aura_bulwark",
    "relic_utility",
]


def is_bright_neutral_bg(rgb_arr: np.ndarray) -> np.ndarray:
    max_c = rgb_arr.max(axis=-1)
    min_c = rgb_arr.min(axis=-1)
    sat = max_c - min_c
    lum = rgb_arr.mean(axis=-1)
    return ((lum >= 194.0) & (sat <= 26.0)) | ((lum >= 216.0) & (sat <= 42.0))


def _dilate_mask(mask: np.ndarray, radius: int = 1) -> np.ndarray:
    h, w = mask.shape
    out = mask.copy()
    for _ in range(radius):
        padded = np.pad(out, 1, mode="constant", constant_values=False)
        next_m = out.copy()
        for dy in (0, 1, 2):
            for dx in (0, 1, 2):
                next_m |= padded[dy:dy + h, dx:dx + w]
        out = next_m
    return out


def make_obsidian_studio_bg(h: int, w: int) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx / max(1.0, float(w - 1))) * 2.0 - 1.0
    ny = (yy / max(1.0, float(h - 1))) * 2.0 - 1.0
    dist = np.sqrt(nx * nx + ny * ny)
    rad = np.clip(1.0 - dist * 0.72, 0.0, 1.0)
    center = np.array([18.0, 27.0, 46.0], dtype=np.float32)
    outer = np.array([5.0, 8.0, 17.0], dtype=np.float32)
    return outer[None, None, :] + (center - outer)[None, None, :] * rad[:, :, None]


def clean_portrait_file(path: str) -> bool:
    im = Image.open(path).convert("RGBA")
    arr = np.asarray(im, dtype=np.float32)
    h, w, _ = arr.shape
    rgb = arr[:, :, :3]
    alpha = arr[:, :, 3]
    fname = os.path.basename(path).lower()

    # Sample perimeter corners to detect either bright-white OR flat neutral-grey studio backdrops
    corners = np.concatenate([
        rgb[0:6, 0:6].reshape(-1, 3),
        rgb[0:6, -6:].reshape(-1, 3),
        rgb[-6:, 0:6].reshape(-1, 3),
        rgb[-6:, -6:].reshape(-1, 3),
    ], axis=0)
    is_white_bg = float(is_bright_neutral_bg(corners).mean()) >= 0.45
    c_lum = float(corners.mean())
    c_sat = float((corners.max(axis=-1) - corners.min(axis=-1)).mean())
    c_std = float(corners.std())
    is_grey_bg = (not is_white_bg) and (c_lum >= 92.0) and (c_sat <= 12.0) and (c_std <= 8.0)
    if (not is_white_bg) and (not is_grey_bg):
        return False

    lum = rgb.mean(axis=-1)
    sat = rgb.max(axis=-1) - rgb.min(axis=-1)

    # Local smoothness map (max difference within 3x3) for studio floor shadows
    p_lum = np.pad(lum, 1, mode="edge")
    loc_max = np.maximum.reduce([
        p_lum[0:h, 0:w], p_lum[0:h, 1:w + 1], p_lum[0:h, 2:w + 2],
        p_lum[1:h + 1, 0:w], p_lum[1:h + 1, 1:w + 1], p_lum[1:h + 1, 2:w + 2],
        p_lum[2:h + 2, 0:w], p_lum[2:h + 2, 1:w + 1], p_lum[2:h + 2, 2:w + 2],
    ])
    loc_min = np.minimum.reduce([
        p_lum[0:h, 0:w], p_lum[0:h, 1:w + 1], p_lum[0:h, 2:w + 2],
        p_lum[1:h + 1, 0:w], p_lum[1:h + 1, 1:w + 1], p_lum[1:h + 1, 2:w + 2],
        p_lum[2:h + 2, 0:w], p_lum[2:h + 2, 1:w + 1], p_lum[2:h + 2, 2:w + 2],
    ])

    floor_band = np.zeros((h, w), dtype=bool)
    floor_band[int(h * 0.72):, :] = True
    sole_band = np.zeros((h, w), dtype=bool)
    sole_band[int(h * 0.88):, :] = True
    corner_med = np.median(corners, axis=0)
    grey_dist = np.abs(rgb - corner_med[None, None, :]).max(axis=-1)

    if is_grey_bg:
        cand = (grey_dist <= 8.0) & (sat <= 7.0) & ((loc_max - loc_min) <= 5.5)
    else:
        cand = (
            is_bright_neutral_bg(rgb)
            | (floor_band & (lum >= 174.0) & (sat <= 14.0) & ((loc_max - loc_min) <= 10.0))
            | (sole_band & (lum >= 158.0) & (sat <= 14.0) & ((loc_max - loc_min) <= 10.0))
        )

    visited = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        if cand[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if cand[h - 1, x] and not visited[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if cand[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if cand[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            ny = cy + dy
            nx = cx + dx
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and cand[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))

    if int(visited.sum()) < int(h * w * 0.04):
        return False

    # Enclosed gap removal (between legs, under arms, inside halos) on bright-white character cutouts only.
    is_structure = any(k in fname for k in ("_core", "_outpost", "_pylon", "citadel_", "pillar_"))
    if (not is_structure) and (not is_grey_bg):
        if is_grey_bg:
            flat_paper = (grey_dist <= 12.0) & (sat <= 8.0) & ((loc_max - loc_min) <= 4.5) & (~visited)
            grow_mask = (grey_dist <= 18.0) & (sat <= 10.0) & (~visited)
        else:
            flat_paper = (lum >= 220.0) & (sat <= 12.0) & ((loc_max - loc_min) <= 6.0) & (~visited)
            grow_mask = (
                ((lum >= 216.0) & (sat <= 14.0) & ((loc_max - loc_min) <= 10.0))
                | (floor_band & (lum >= 174.0) & (sat <= 14.0) & ((loc_max - loc_min) <= 10.0))
            ) & (~visited)
        comp_seen = np.zeros((h, w), dtype=bool)
        sy_arr, sx_arr = np.where(flat_paper[::3, ::3])
        min_seed_area = max(18, int(h * w * 0.00018))
        for ry, rx in zip((sy_arr * 3).tolist(), (sx_arr * 3).tolist()):
            if comp_seen[ry, rx] or visited[ry, rx]:
                continue
            comp: list[tuple[int, int]] = []
            paper_hits = 0
            cq: deque[tuple[int, int]] = deque([(ry, rx)])
            comp_seen[ry, rx] = True
            while cq:
                cy, cx = cq.popleft()
                comp.append((cy, cx))
                if flat_paper[cy, cx]:
                    paper_hits += 1
                for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    ny = cy + dy
                    nx = cx + dx
                    if 0 <= ny < h and 0 <= nx < w and not comp_seen[ny, nx] and grow_mask[ny, nx]:
                        comp_seen[ny, nx] = True
                        cq.append((ny, nx))
            if paper_hits >= min_seed_area and len(comp) >= min_seed_area:
                cy_i = np.array([p[0] for p in comp])
                cx_i = np.array([p[1] for p in comp])
                visited[cy_i, cx_i] = True

    # Two-ring perimeter cleanup + neutral highlight despill
    ring1 = _dilate_mask(visited, 1) & (~visited)
    ring2 = _dilate_mask(visited, 2) & (~visited) & (~ring1)

    matte = np.zeros((h, w), dtype=np.float32)
    matte[visited] = 1.0

    studio_bg = make_obsidian_studio_bg(h, w)
    fg_rgb = rgb.copy()

    if is_grey_bg:
        ring1_weight = np.where(
            sat[ring1] <= 18.0,
            np.clip(1.0 - grey_dist[ring1] / 38.0, 0.0, 0.78),
            0.0,
        )
        matte[ring1] = np.maximum(matte[ring1], ring1_weight)
    else:
        ring1_weight = np.where(
            sat[ring1] <= 44.0,
            np.clip((lum[ring1] - 115.0) / 82.0, 0.0, 1.0),
            np.clip((lum[ring1] - 160.0) / 90.0, 0.0, 0.72),
        )
        matte[ring1] = np.maximum(matte[ring1], ring1_weight)

        ring2_weight = np.where(
            sat[ring2] <= 38.0,
            np.clip((lum[ring2] - 150.0) / 95.0, 0.0, 0.80),
            0.0,
        )
        matte[ring2] = np.maximum(matte[ring2], ring2_weight)

        edge_zone = ring1 | ring2
        edge_despill = np.clip((lum - 140.0) / 110.0, 0.0, 0.70)
        despill_mask = edge_zone & (sat <= 45.0) & (lum >= 145.0)
        fg_rgb[despill_mask] = (
            fg_rgb[despill_mask] * (1.0 - edge_despill[despill_mask, None])
            + studio_bg[despill_mask] * edge_despill[despill_mask, None]
        )

    fg_weight = (alpha / 255.0) * (1.0 - matte)
    out_rgb = fg_rgb * fg_weight[:, :, None] + studio_bg * (1.0 - fg_weight[:, :, None])
    out_rgba = np.dstack([
        np.clip(out_rgb, 0.0, 255.0),
        np.full((h, w), 255.0, dtype=np.float32),
    ]).astype(np.uint8)
    Image.fromarray(out_rgba, mode="RGBA").save(path, optimize=True)
    return True


def package_relics() -> int:
    os.makedirs(RELIC_OUT_DIR, exist_ok=True)
    packed = 0
    for key in RELIC_KEYS:
        matches = sorted(glob.glob(os.path.join(BRAIN_DIR, f"{key}_*.*")))
        if not matches:
            continue
        src = matches[-1]
        im = Image.open(src).convert("RGBA").resize((256, 256), Image.Resampling.LANCZOS)
        im.save(os.path.join(RELIC_OUT_DIR, f"{key}.png"), optimize=True)
        packed += 1
        print(f"[PolishPortraits] Packaged {key}.png (256x256)")
    return packed


def main() -> None:
    targets = [os.path.join(PORTRAIT_DIR, a) if not os.path.isabs(a) else a for a in sys.argv[1:]]
    paths = targets if targets else sorted(glob.glob(os.path.join(PORTRAIT_DIR, "*.png")))
    cleaned = 0
    total = 0
    for path in paths:
        total += 1
        if clean_portrait_file(path):
            cleaned += 1
            print(f"[PolishPortraits] Cleaned studio bg: {os.path.basename(path)}")
    print(f"[PolishPortraits] Scanned {total} portraits, cleaned {cleaned} white-bg cutouts.")
    if not targets:
        packed = package_relics()
        print(f"[PolishPortraits] Relic icons packaged: {packed}/{len(RELIC_KEYS)}")


if __name__ == "__main__":
    main()

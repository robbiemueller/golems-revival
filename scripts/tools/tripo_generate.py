"""
Automated Tripo v2 Image-to-3D Pipeline -> assets/models-raw/ -> Blender 5.3 -> Godot 4.

Setup:
  Add TRIPO_API_KEY=tsk_... to c:\Projects\golems-revival\.env
  Run: python scripts/tools/tripo_generate.py

Uploads all 6 concept PNGs from assets/concept-art/, polls Tripo v2 until complete,
downloads raw .glb files into assets/models-raw/, and runs Blender 5.3 auto-prep
into assets/models/<kind>.glb ready for Godot 4!
"""
import json
import mimetypes
import os
import subprocess
import sys
import time
import urllib.error
import urllib.request
import uuid

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CONCEPT_DIR = os.path.join(REPO_ROOT, "assets", "concept-art")
RAW_DIR = os.path.join(REPO_ROOT, "assets", "models-raw")
ENV_PATH = os.path.join(REPO_ROOT, ".env")
BLENDER_EXE = r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe"
BLENDER_SCRIPT = os.path.join(REPO_ROOT, "scripts", "tools", "blender_prep_golem.py")

API_BASE = "https://api.tripo3d.ai/v2/openapi"

ASSETS = [
    ("golem_core.png", "core"),
    ("defense_pylon.png", "pylon"),
    ("blade_golem.png", "blade"),
    ("hound_golem.png", "hound"),
    ("ember_golem.png", "ember"),
    ("bolt_golem.png", "bolt"),
]


def load_api_key() -> str:
    key = os.environ.get("TRIPO_API_KEY", "").strip()
    if key:
        return key
    if os.path.exists(ENV_PATH):
        with open(ENV_PATH, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if line.startswith("TRIPO_API_KEY="):
                    return line.split("=", 1)[1].strip().strip('"').strip("'")
    return ""


def upload_image(api_key: str, img_path: str) -> str:
    boundary = f"----TripoBoundary{uuid.uuid4().hex}"
    filename = os.path.basename(img_path)
    ctype = mimetypes.guess_type(img_path)[0] or "image/png"
    with open(img_path, "rb") as f:
        img_bytes = f.read()

    body = (
        f"--{boundary}\r\n"
        f'Content-Disposition: form-data; name="file"; filename="{filename}"\r\n'
        f"Content-Type: {ctype}\r\n\r\n"
    ).encode("utf-8") + img_bytes + f"\r\n--{boundary}--\r\n".encode("utf-8")

    req = urllib.request.Request(
        f"{API_BASE}/upload",
        data=body,
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": f"multipart/form-data; boundary={boundary}",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    if data.get("code") != 0:
        raise RuntimeError(f"Tripo upload error: {data}")
    return data["data"]["image_token"]


def start_image_to_model(api_key: str, image_token: str) -> str:
    payload = json.dumps({
        "type": "image_to_model",
        "file": {"type": "png", "file_token": image_token},
        "pbr": True,
        "texture": True,
    }).encode("utf-8")

    req = urllib.request.Request(
        f"{API_BASE}/task",
        data=payload,
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    if data.get("code") != 0:
        raise RuntimeError(f"Tripo task error: {data}")
    return data["data"]["task_id"]


def poll_task(api_key: str, task_id: str, label: str) -> str:
    while True:
        req = urllib.request.Request(
            f"{API_BASE}/task/{task_id}",
            headers={"Authorization": f"Bearer {api_key}"},
            method="GET",
        )
        with urllib.request.urlopen(req, timeout=30) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        info = data.get("data", {})
        status = info.get("status", "unknown")
        prog = info.get("progress", 0)
        print(f"  [{label}] status={status} ({prog}%)")
        if status == "success":
            out = info.get("output", {})
            url = out.get("pbr_model") or out.get("model")
            if not url:
                raise RuntimeError(f"No model URL in output: {info}")
            return url
        if status in ("failed", "cancelled", "unknown"):
            raise RuntimeError(f"Tripo task failed for {label}: {info}")
        time.sleep(5)


def main():
    api_key = load_api_key()
    if not api_key:
        print("ERROR: TRIPO_API_KEY not found in environment or c:\\Projects\\golems-revival\\.env")
        print("Get a key from https://platform.tripo3d.ai/api-keys and add:")
        print("  TRIPO_API_KEY=tsk_your_key_here")
        sys.exit(1)

    os.makedirs(RAW_DIR, exist_ok=True)
    tasks = []
    for png_name, kind in ASSETS:
        raw_out = os.path.join(RAW_DIR, f"{kind}.glb")
        if os.path.exists(raw_out):
            print(f"[Skip] {raw_out} already exists.")
            continue
        img_path = os.path.join(CONCEPT_DIR, png_name)
        if not os.path.exists(img_path):
            print(f"[Warn] Missing concept image: {img_path}")
            continue
        print(f"[Tripo] Uploading {png_name} -> {kind}...")
        token = upload_image(api_key, img_path)
        tid = start_image_to_model(api_key, token)
        print(f"  Submitted task {tid}")
        tasks.append((tid, kind, raw_out))

    for tid, kind, raw_out in tasks:
        url = poll_task(api_key, tid, kind)
        print(f"  Downloading {kind}.glb...")
        urllib.request.urlretrieve(url, raw_out)
        print(f"  Saved {raw_out}")

    if os.path.exists(BLENDER_EXE):
        print("\n[Blender 5.3] Running automated RTS scale/pivot/decimate prep...")
        subprocess.run(
            [BLENDER_EXE, "--background", "--python", BLENDER_SCRIPT],
            check=True,
        )
    else:
        print(f"[Warn] Blender not found at {BLENDER_EXE}; raw .glb files saved to {RAW_DIR}")


if __name__ == "__main__":
    main()

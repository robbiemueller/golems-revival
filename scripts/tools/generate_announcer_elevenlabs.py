"""
One-Click ElevenLabs Arena Announcer Generator for Golems Revival.

Reads ELEVENLABS_API_KEY (and optional ELEVENLABS_VOICE_ID) from .env or environment,
then generates all 21 Unreal-style announcer .mp3 clips into assets/audio/announcer/.
"""
import json
import os
import sys
import urllib.request

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "audio", "announcer")
ENV_PATH = os.path.join(REPO_ROOT, ".env")

DEFAULT_VOICE_ID = "pNInz6obpgDQGcFmaJgB"  # Adam (deep resonant narrator)

LINES = {
    "battle_begins": "Battle begins!",
    "draft_started": "Ascension Draft! Choose your evolution.",
    "hero_slain": "A Hero Golem has fallen!",
    "hero_respawned": "Your Hero Golem awakens!",
    "first_blood": "First Blood!",
    "double_kill": "Double Kill!",
    "multi_kill": "Multi Kill!",
    "mega_kill": "Mega Kill!",
    "ultra_kill": "Ultra Kill!",
    "monster_kill": "M-M-Monster Kill!",
    "killing_spree": "Killing Spree!",
    "rampage": "Rampage!",
    "dominating": "Dominating!",
    "unstoppable": "Unstoppable!",
    "godlike": "Godlike!",
    "tier_up": "Golem Tier upgraded!",
    "center_captured": "Center Citadel captured!",
    "core_destroyed": "Golem Core destroyed!",
    "sudden_death": "Sudden Death! Core shields failing!",
    "victory": "Victory! Total Domination!",
    "defeat": "Defeat. Your Core has fallen.",
}


def load_env_file():
    if not os.path.exists(ENV_PATH):
        return
    with open(ENV_PATH, "r", encoding="utf-8") as f:
        for raw in f:
            line = raw.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            k = k.strip()
            v = v.strip().strip('"').strip("'")
            if k and k not in os.environ:
                os.environ[k] = v


def synth_clip(api_key: str, voice_id: str, clip_id: str, text: str) -> None:
    out_path = os.path.join(OUT_DIR, f"{clip_id}.mp3")
    if os.path.exists(out_path) and os.path.getsize(out_path) > 1024:
        print(f"SKIP {clip_id}.mp3 (already exists)")
        return
    url = f"https://api.elevenlabs.io/v1/text-to-speech/{voice_id}"
    payload = json.dumps({
        "text": text,
        "model_id": "eleven_multilingual_v2",
        "voice_settings": {"stability": 0.45, "similarity_boost": 0.78, "style": 0.55},
    }).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=payload,
        headers={
            "xi-api-key": api_key,
            "Content-Type": "application/json",
            "Accept": "audio/mpeg",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        audio = resp.read()
    with open(out_path, "wb") as f:
        f.write(audio)
    print(f"OK {clip_id}.mp3 ({len(audio)} bytes)")


def main() -> int:
    load_env_file()
    api_key = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    if not api_key:
        print("ERROR: ELEVENLABS_API_KEY not found in environment or .env")
        return 1
    voice_id = os.environ.get("ELEVENLABS_VOICE_ID", DEFAULT_VOICE_ID).strip() or DEFAULT_VOICE_ID
    os.makedirs(OUT_DIR, exist_ok=True)
    for clip_id, text in LINES.items():
        synth_clip(api_key, voice_id, clip_id, text)
    print("All 21 ElevenLabs announcer clips ready in assets/audio/announcer/!")
    return 0


if __name__ == "__main__":
    sys.exit(main())

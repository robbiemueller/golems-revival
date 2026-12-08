# Golems Revival — Steamworks & GodotSteam Setup Guide

**Golems Revival** includes a runtime-detected Steamworks bridge (`scripts/net/steam_platform.gd`) alongside built-in ENet multiplayer lockstep (`scripts/net/net_session.gd`). Because `SteamPlatform` probes `Engine.has_singleton("Steam")` at runtime, standard Godot 4 runs cleanly right now over LAN / Direct IP, and **automatically activates Steam Friends Invites, Rich Presence, Steam Lobbies, and Steam Cloud Sync** the moment you drop in GodotSteam.

---

## 1. Install GodotSteam (2 Steps)

1. Download the precompiled **GodotSteam GDExtension** build matching **Godot 4.7.x** from the official GodotSteam releases (`Gramps/GodotSteam` on GitHub).
2. Extract its `addons/godotsteam/` folder into `c:\Projects\golems-revival\addons\godotsteam\` and open `project.godot` in the Godot Editor (it auto-loads the GDExtension).

## 2. Configure Your Steam AppID

- For local dev testing with Spacewar, `steam_appid.txt` is already set to `480` in the repository root.
- When you register your official Steamworks AppID:
  1. Replace `480` inside `steam_appid.txt` with your AppID.
  2. Enable **Steam Cloud** (`user://golems_profile.json`) and **Steam Matchmaking / Lobbies** in your Steamworks Partner Portal.

## 3. Optional Cloud Leaderboard Backend

Set the environment variable `GOLEMS_CLOUD_URL` (e.g., `https://api.yourdomain.com/golems`) before launching to enable live REST leaderboard & profile syncing in `scripts/net/leaderboard_service.gd`. Without it, Golems Revival runs cleanly against your Season 1 local ranked ladder and deterministic replays!

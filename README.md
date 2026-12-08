# Golems Revival

A modern standalone **3D Isometric RTS** built in **Godot 4**, inspired by classic StarCraft: Brood War UMS *Golem Revelation / Golem Madness* maps—fused with a shared **Blank-Slate Primordial Hero Golem**, synchronized **4-Card Roguelike Ascension Drafts**, and a horizontally balanced multi-race roster scaling toward **100 unlockable Races & Homeworld Arenas**.

---

## Core Gameplay Pillars

- **Dual-Layer RTS Combat**:
  - **4-Slot Rock-Paper-Scissors Racial Army** (`[Z]` Vanguard, `[X]` Swarm, `[C]` Disruptor, `[V]` Marksman with `+35%` counter bonuses, `T1→T6` kill-tier scaling, and 4 Base Essence Upgrades).
  - **Shared Primordial Hero Golem**: Every player starts with the same unadorned carved stone monolith vessel (`[F1]` to select/focus), controlled with pure RTS micro (zero extra active ability clutter) and scaling League/WC3-style respawn timers keeping all upgrades.
- **Synchronized 4-Card Roguelike Ascension Drafts**:
  - At global match milestones (`2:30, 5:30, 9:00, 13:00...`, or `0:35` in Fast Test pace), combat pauses across all 8 players for a 15-second 4-card RNG draft (**Common / Rare / Epic / Mythic**) with Rerolls and Center Citadel card luck.
  - Drafting cards grants auto-trigger combat procs, attack evolutions, defensive passives, and army commander auras—and **visibly evolves your 3D Hero Golem** (scale growth, energy forearm blades, gold pauldrons, rotating crown, mythic halo, elemental ground auras).
- **3 Free Starter Races & Playable 3D Homeworld Arenas** *(plus Valor Points unlock progression toward 100 Races)*:
  1. **The Aetherian Conclave** (*Vaelora — Twilight Relic Sanctuary*): Runic constructs with **Arcane Aegis** regenerating shields.
  2. **The Nocthral Brood** (*Malakor — Bloodspire Catacombs*): Gothic alien beasts with **Predatory Frenzy** speed & lifesteal.
  3. **The Meridian Directorate** (*New Terra / Meridian-IV — Iron Proving Grounds*): Alternate-universe Earth humans with **Fortified Ordnance** armor & anti-armor damage.
- **8-Player GPU Team Recoloring**: Single `.glb` models authored with reserved Cobalt-Blue armor & Cyan energy channels are recolored cleanly on the GPU into all 8 player colors via `scripts/visuals/team_recolor.gdshader`.

---

## Online Multiplayer, Ranked Ladder & Replays

- **Astral Reliquary PC RTS Interface (`scripts/ui/`, `assets/ui/`, `assets/fonts/`)**:
  - **Title Splash & Fullscreen Client (`main_menu_view.gd`, `ui_theme.gd`)**: Painted Primordial Hero Splash (`title_hero_splash.png`), GL-Compatibility vignette/foil/sheen shaders, SIL OFL 1.1 typography (`Cinzel`, `Inter`, `JetBrains Mono`), left-rail Hextech navigation (`Play`, `Multiplayer`, `Ranked`, `Codex`, `Armory`) leaving the live orbiting 3D Homeworld Sanctuary unobstructed, and an `ESC` Tactical System Menu.
  - **Sculpted Command Console, Astrolabe Minimap & Tarot Draft (`game_hud.gd`, `minimap_control.gd`)**: Non-rectangular stepped command pedestal (`hud_console_chassis.png`), octagonal Hero Golem medallion, brass circular minimap bezel (`hud_minimap_bezel.png`), 4 portrait production sockets, bottom-right Monolith Forge, and holographic Tarot Ascension Draft cards (`scripts/tools/prep_ui_assets.py`).
- **ENet Lockstep Multiplayer (`scripts/net/net_session.gd`)**:
  - Host Private or Public **8-Slot Lobbies** (open slots, AI bots, or closed slots) on UDP Port `24777` with synchronized inputs, mid-match disconnect AI takeover, and periodic deterministic checksum verification (`Sync OK`).
  - Double-click `play-multiplayer-test.bat` on Windows to launch two side-by-side windows (`Host` & `Client`) for instant localhost testing.
- **Steamworks / GodotSteam Bridge (`scripts/net/steam_platform.gd`)**:
  - Auto-detects GodotSteam (`Engine.has_singleton("Steam")`) for Steam Friends Invites, Steam Lobbies, Rich Presence, and Steam Cloud saves. See [docs/steamworks-setup.md](docs/steamworks-setup.md) to drop in GodotSteam.
- **Competitive MMR & Season 1 Ladder**:
  - 8 Rank Divisions (`Bronze` through `Primordial Apex 2000+`) using placement-based Elo deltas across all 8 players plus match history tracking and deterministic replays (`user://replays/last_match.json`).

---

## Quick Start

1. Install **Godot 4.7+** (or open `project.godot` in Godot 4).
2. Double-click `play-game.bat` (or `play-multiplayer-test.bat` for 2-window multiplayer testing).
3. Run headless verification tests anytime:
   ```bash
   godot --headless --script res://scripts/sim/sim_smoke_test.gd
   godot --headless --script res://scripts/sim/ui_smoke_test.gd
   godot --headless --script res://scripts/sim/net_lockstep_smoke_test.gd
   ```

## Controls (StarCraft II Standard)

| Input | Action |
| :--- | :--- |
| Edge-Scroll / Arrow Keys / Middle-Drag | Pan Camera |
| Scroll Wheel | Deep Isometric Zoom |
| Left-Click / Drag | Select Units |
| Right-Click | Move / Focus Target / Set Rally (when Core selected) |
| `A` + Left-Click | Attack-Move |
| `S` / `H` | Stop / Hold Position |
| `F1` / `F2` / `F3` | Select Hero Golem / Select All Army / Mass Attack Center |
| `Z` / `X` / `C` / `V` | Switch Active Unit Line (Vanguard / Swarm / Disruptor / Marksman) |
| `Ctrl+1..9` / `1..9` | Assign / Recall Control Groups (`1–4` & `R` during Drafts) |
| `R` + Click / `Space` / `L` | Set Rally / Focus Base / Toggle Mouse Confinement |
| `ESC` | Cancel Cursor Mode / Toggle Tactical System Menu |

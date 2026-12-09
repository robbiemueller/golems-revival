# Golems Revival

A modern standalone **3D Isometric RTS** built in **Godot 4**, inspired by classic StarCraft: Brood War UMS *Golem Revelation / Golem Madness* maps—fused with **unique Hero Golem Deities**, synchronized **4-Card Roguelike Ascension Drafts**, a **1→8 Sequential Unique-Race Draft**, and per-race UI skins scaling toward **100 unlockable Races & Homeworld Arenas**.

---

## Core Gameplay Pillars

- **Dual-Layer RTS Combat**:
  - **4-Slot Rock-Paper-Scissors Racial Army** (`[Z]` Vanguard, `[X]` Swarm, `[C]` Disruptor, `[V]` Marksman with `+35%` counter bonuses, `T1→T6` kill-tier scaling, and 4 Base Essence Upgrades).
  - **Individual Hero Golem Deities**: Each race summons its own unique **3D Hero Golem Deity** (`[F1]` to select/focus) with a signature passive ability and pure RTS micro, backed by scaling respawn timers that preserve all upgrades.
- **Synchronized 4-Card Roguelike Ascension Drafts**:
  - At global match milestones (`2:30, 5:30, 9:00, 13:00...`, or `0:35` in Fast Test pace), combat pauses across all 8 players for a 15-second 4-card RNG draft (**Common / Rare / Epic / Mythic**) with Rerolls and Center Citadel card luck.
  - Drafting cards grants auto-trigger combat procs, attack evolutions, defensive passives, and army commander auras—and **visibly evolves your Hero Deity** (scale growth, energy forearm blades, gold pauldrons, rotating crown, mythic halo, elemental ground auras).
- **Randomized `1→8` Sequential Unique-Race Draft (`RaceDraftView`)**:
  - No two players may pick the same race in a match. Each game randomizes pick order `1→8` with live **Strong-Vs / Weak-Vs** counterplay intel and ~10–15% racial soft counters (`Magma Sunder` shield melt + armor shred, `Solar Radiance` healing sear, `Permafrost Hull` chill slow, `Fortified Ordnance` siege armor break).
- **8 Free Launch Races + 2 Locked Codex Expansion Races** *(10 total on disk, scaling toward 100)*:
  1. **The Aetherian Conclave** (*Vaelora*) — Deity: *Aethor, the First Monolith* — **Arcane Aegis**
  2. **The Nocthral Brood** (*Malakor*) — Deity: *Vexorath, the Crimson Maw* — **Predatory Frenzy**
  3. **The Meridian Directorate** (*New Terra / Meridian-IV*) — Deity: *Vanguard Prime MK-IX* — **Fortified Ordnance**
  4. **The Solari Dominion** (*Helios Prime*) — Deity: *Heliorax, the Sun Sovereign* — **Solar Radiance**
  5. **The Cryovex Collective** (*Glaciar-IX*) — Deity: *Glacieron, the Absolute Zero* — **Permafrost Hull**
  6. **The Voidborn Covenant** (*Null Threshold*) — Deity: *Nihilux, the Rift Harbinger* — **Entropy Rush**
  7. **The Pyronis Forge** (*Cindervault*) — Deity: *Ignarok, the Furnace Lord* — **Magma Sunder**
  8. **The Sylvanora Rootbound** (*Verdantia*) — Deity: *Elderoot, the World-Heart* — **Verdant Overgrowth**
  - *Codex Expansion Unlocks (Valor Points)*: **The Abyssal Tideborn** (*Thalassor*, `500 VP`, **Tidal Undertow**) & **The Chronos Automata** (*Aion*, `650 VP`, **Temporal Surge**).
- **80 Custom Tripo 3D Models, Skeletal Animations & Cinematic Homeworld Biomes**:
  - **80 game-ready `.glb` assets** (8 Hero Golem Deities, 32 Racial Units, 24 Racial Structures/Cores/Pylons/Outposts, **8 Sculpted Homeworld Center Citadels**, and **8 Biome Cover Monoliths**) normalized in Blender 5.3 with GPU 8-player team recoloring via `scripts/visuals/team_recolor.gdshader`. All **40 character models** feature Tripo skeletal rigs and baked multi-clip animations (`idle`, `walk`, `slash`/`shoot`/`cast_a_spell`, `fall`, plus quadruped walk cycles) driven by `AnimationPlayer` crossfades.
  - **SC2 Crowd Flow, 8-Race Signature VFX & Destruction Cinematics (`golem_sim.gd`, `unit_visual_manager.gd`, `arena_terrain.gdshader`)**: Responsive squad steering around pillars & friendly buildings with melee surround arcs, 8-race melee crescent slash arcs & beam/flame/frost/spore/void attack FX, damped camera shake on Hero Deity slays & Core kills, progressive building damage smoke (`<65% HP`) & fire plumes (`<35% HP`), multi-stage building tilt collapse + persistent scorched craters, `SHRED`/`SEAR`/`CHILL` debuff pills, and per-planet PBR terrain/conduit shaders.

---

## Per-Race UI Skins, Mastery Progression & Online Multiplayer

- **6 Sculpted Race UI Chrome Archetypes & Opening Menu Theme Switcher (`scripts/ui/`, `assets/ui/`)**:
  - Every race unlocks its own painted **Hero Deity Splash (`1920x1080`)**, symmetrical **Race Crest (`256x256`)**, dynamic palette tokens, and one of **6 sculpted UI chromes** (`astral_gold`, `gothic_bone`, `industrial_steel`, `solar_marble`, `glacial_crystal`, `verdant_stone`).
  - Switch your Opening Menu & Client UI skin from the persistent bottom **UI THEME** bar on both Title Splash and Main Menu, with an **`HUD: AUTO-MATCH`** toggle to automatically skin your in-game Command Console, Astrolabe Minimap bezel, and Top Resource Ribbon to whichever race you lock in.
- **10-Level Race Mastery Progression & 3-Tab Armory (`player_profile.gd`, `main_menu_view.gd`)**:
  - Playing matches earns per-race Mastery XP unlocking **Unit Avatars** (Lv 1–4), **Deity Avatar** (Lv 5), **Commander Title** (Lv 6), **Mythic Animated Avatar Border** (Lv 7), **Gold-Ascended Deity Vessel Skin** (Lv 8), **Heraldic Banner** (Lv 9), and **Awakened Holo-Foil Deity Avatar** (Lv 10).
- **ENet Lockstep Multiplayer (`scripts/net/net_session.gd`)**:
  - Host Private or Public **8-Slot Lobbies** (open slots, AI bots, or closed slots) on UDP Port `24777` with synchronized `1→8` race drafts, deterministic lockstep inputs, disconnect AI takeover, and checksum verification (`Sync OK`).
  - Double-click `play-multiplayer-test.bat` on Windows to launch two side-by-side windows (`Host` & `Client`) for instant localhost testing.
- **Steamworks / GodotSteam Bridge & Season 1 Competitive Ladder**:
  - Auto-detects GodotSteam (`Engine.has_singleton("Steam")`), tracks 8 Rank Divisions (`Bronze` through `Primordial Apex`), detailed match history, and deterministic replays (`user://replays/last_match.json`).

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

## Controls (StarCraft II Standard + Minimap & Tactical UX)

| Input | Action |
| :--- | :--- |
| Edge-Scroll / Arrow Keys / Middle-Drag | Pan Camera (speed adjustable in Settings) |
| Scroll Wheel | Deep Isometric Zoom |
| Left-Click / Drag / `Ctrl+Click` | Select Unit / Box Select / Select All Matching Visible Type (`Shift+Click` Enemy Inspects) |
| `Ctrl` / `Shift` / `Alt` + `1..9` | Assign / Add / **Steal** Control Groups (`1..9` recall, double-tap center) |
| `Tab` / Filter Chips | Cycle Sub-Group / Isolate or `Shift`-Remove Selected Unit Type |
| Right-Click (Ground or Minimap) | Move / Attack Target / Set Rally if Core Selected (Minimap RMB configurable) |
| `A` / `P` / `R` + Click (Ground or Minimap) | Attack-Move / Patrol / Set Spawn Rally (`+Shift` to queue waypoints; optional **Quick-Cast**) |
| `S` / `H` | Stop / Hold Position (clears queue) |
| `F1` / `F2` / `Alt+F2` / `F3` | Select Hero (`2x` snap, hold follow) / Select All Army / Army excl. Hero / Mass Attack Center |
| `Space` / `Backspace` | Jump to Latest Under-Attack Alert (`<8s`) or Base / Always Center Base |
| `Ctrl+F5..F8` / `F5..F8` | Save / Recall Camera Location Bookmarks |
| `Alt` (Hold) | Temporary Peek All Unit Health Bars (`Always On` available in Settings) |
| `Z` / `X` / `C` / `V` | Switch Active Unit Line (Vanguard / Swarm / Disruptor / Marksman) |
| `L` / `ESC` | Toggle Mouse Confinement / Cancel Mode or Open System & Settings Menu |

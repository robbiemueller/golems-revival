# Golems Revival — Art Direction Bible & Tripo/Blender Pipeline

> [!WARNING]
> Our built-in image generator (`gemini-3.1-flash-image`) is currently returning a temporary server capacity error (`HTTP 503 UNAVAILABLE`), so the 7 concept renders couldn't be generated right now. You can ask me to retry them in a few minutes — OR you can paste the exact prompts below directly into **Tripo Text-to-3D** (or your favorite image generator → Tripo Image-to-3D) immediately!

---

## 1. Locked Visual Identity ("Twilight Relic Sanctuary")

- **Shading & Finish**: **Stylized Hard-Surface PBR** (*StarCraft II* meets *League of Legends*) — crisp beveled stone & metallic edges, subtle painterly highlights, clean emissive energy cores, zero noisy micro-grime.
- **Arena Biome & Lighting**: **Crisp Luminous Twilight (Readable Dusk)**
  - **Terrain**: Cool blue-slate carved temple flagstones (`#212b3d`–`#2c384f`) floating over a deep starry indigo abyss (`#080c17`), bordered by brushed-bronze inlays.
  - **Key Light**: Cool pale moonlight directional sun casting crisp readable shadows across the stone.
  - **Center Citadel**: Warm amber-gold (`#facc15`) & arcane cyan (`#38bdf8`) recessed temple dais runes.
- **Flagship Golem Language**: **Floating-Joint Relic Monoliths**
  - Segmented dark slate-obsidian carved stone (`#1f2736`) + brushed weathered bronze trim (`#c89f54`) held together by **glowing team-color plasma joints & radiant chest cores**.
  - **Proportions**: Chunky heroic RTS silhouettes (broad exaggerated shoulders, sturdy limbs, oversized readable weapons) — optimized for both high-altitude zoom (`height 48–145`) and clean **Tripo 3D reconstruction**.
  - **Team-Color Readability**: Player color sits on **BOTH** broad painted armor plates (pauldrons/carapace/crests) AND glowing plasma joints/cores, so all 8 players pop instantaneously.

---

## 2. Ready-to-Use Prompts (Tripo Text-to-3D or Image-to-3D)

Use these exact prompts for cohesive matching assets (tip: generate all units in **Cobalt Blue**, then assign the 2 team-color material slots in Blender so Godot automatically recolors every unit for all 8 players!):

### 1. Arena Hero Concept *(Environment North Star)*
> Wide 3/4 top-down RTS game environment concept art (54-degree angled camera, StarCraft II meets League of Legends stylized hard-surface PBR). "Twilight Relic Sanctuary" — an octagonal ancient alien temple arena floating over a starry indigo abyss. Cool blue-slate carved flagstones with inlaid brushed-bronze rune lanes converging on a raised circular Center Citadel dais glowing with warm golden and cyan arcane rings. Hexagonal obsidian cover pillars flank the lanes. Obsidian-and-bronze Golem Core fortresses with twin crystal Defense Pylons sit at the bases. Chunky Floating-Joint Relic Monolith golems (Crimson vs Cobalt painted pauldrons and glowing plasma joints) clash near the center. Crisp luminous twilight dusk lighting with pale moonlight directional shadows. No UI, no text.

### 2. Golem Core (`assets/models/core.glb` — Target Height: `6.0m`, Radius: `~2.6m`)
> Stylized hard-surface PBR 3D RTS fortress building, StarCraft II meets League of Legends. Grand stepped octagonal ziggurat made of beveled dark slate-obsidian carved stone and brushed weathered bronze trim, with bold cobalt-blue painted armor buttresses and glowing cyan plasma conduits up four corners. Hovering above the open crown is a large faceted glowing cyan energy crystal held by four floating bronze monolith prongs. Chunky heroic RTS proportions, clean crisp geometry, centered on solid neutral grey studio background, no smoke, no text.

### 3. Defense Pylon (`assets/models/pylon.glb` — Target Height: `3.6m`, Radius: `~1.25m`)
> Stylized hard-surface PBR 3D RTS defense tower, StarCraft II meets League of Legends. Sturdy hexagonal beveled dark obsidian-stone pedestal with brushed bronze trim and cobalt-blue armored side plates, supporting two floating curved obsidian-and-bronze monolith fins flanking a tall hovering faceted glowing cyan crystal spire at the center. Thick sturdy readable geometry, no thin wires, centered on solid neutral grey studio background, no beams, no text.

### 4. Blade Golem (`assets/models/blade.glb` — Target Height: `2.0m`, Base Melee)
> Stylized hard-surface PBR 3D RTS melee warrior golem, StarCraft II Protoss Zealot meets League of Legends. Chunky heroic proportions: broad exaggerated cobalt-blue painted and brushed-bronze beveled pauldrons, segmented dark slate-obsidian monolith torso and armored greaves held together by glowing cyan plasma energy joints and a radiant cyan chest core, angular obsidian helm with glowing cyan visor. Both heavy stone-and-bronze forearms project thick glowing cyan twin plasma energy blades. Sturdy heroic combat stance, isolated on solid neutral grey studio background, no ground plane, no smoke, no text.

### 5. Hound Golem (`assets/models/hound.glb` — Target Height: `1.2m`, Length: `~1.6m`, Fast Swarm)
> Stylized hard-surface PBR 3D RTS quadruped swarm construct, StarCraft II meets League of Legends. Sleek yet chunky-readable angular predator construct made of segmented dark slate-obsidian armor plates and brushed bronze trim, held together by glowing cyan plasma energy joints. Broad cobalt-blue painted shoulder armor plates, glowing cyan energy spine crest along its back, angular visor brow, four sturdy beveled obsidian razor-claw legs in an agile crouching sprint pose. Isolated on solid neutral grey studio background, no ground plane, no smoke, no text.

### 6. Ember Golem (`assets/models/ember.glb` — Target Height: `2.1m`, Splash Pyromancer)
> Stylized hard-surface PBR 3D RTS heavy splash pyromancer golem, StarCraft II Firebat meets League of Legends. Broad-chested chunky bipedal relic construct made of heavy dark obsidian-stone and brushed bronze furnace plating, bold cobalt-blue painted rounded shoulder pauldrons, glowing molten orange-and-cyan reactor furnace core behind bronze chest ribs, floating energy joints, and two oversized chunky bronze-and-obsidian twin plasma-flame gauntlet cannons. Sturdy thick legs, isolated on solid neutral grey studio background, no fire particles, no text.

### 7. Bolt Golem (`assets/models/bolt.glb` — Target Height: `1.8m`, Ranged Prism Walker)
> Stylized hard-surface PBR 3D RTS four-legged ranged walker construct, StarCraft Brood War Dragoon meets League of Legends. Chunky four-legged mechanical-relic spider-walker with sturdy beveled dark obsidian-stone and brushed-bronze armored legs connected by glowing cyan plasma energy joints. Broad central hull with bold cobalt-blue painted armor carapace plates framing a large hovering faceted glowing cyan plasma orb cannon dome on top, flanked by two compact bronze targeting fins. Isolated on solid neutral grey studio background, no beams, no text.

---

## 3. Blender → Godot 4 Drop-In Spec (Auto-Recolors All 8 Players!)

When you bring a **Tripo `.glb`** into **Blender** for quick cleanup & export to `c:\Projects\golems-revival\assets\models\<kind>.glb`:

1. **Orientation & Pivot**:
   - Place the model's feet/base squarely on `Z = 0` (`X = 0, Y = 0` centered).
   - Face the unit toward **`+Y` in Blender** (which exports to **`+Z` forward in glTF/Godot** — matching our unit facing rotation!).
   - Apply transforms (`Ctrl+A` → *All Transforms*) and match the target heights listed above (`blade`: ~2.0m, `hound`: ~1.2m, `ember`: ~2.1m, `bolt`: ~1.8m, `pylon`: ~3.6m, `core`: ~6.0m).
2. **Automatic 8-Player Team Color Material Slots** *(already wired into `unit_visual_manager.gd`!)*:
   - Name your painted armor material slot **`MAT_TeamArmor`** (or include `TeamArmor` anywhere in the material name) → Godot automatically swaps it to each player's satin-metallic team armor color!
   - Name your glowing plasma core/joints/blades material slot **`MAT_TeamGlow`** (or include `TeamGlow` anywhere in the material name) → Godot automatically swaps it to each player's bright glowing team energy color!
   - Keep stone/obsidian/bronze materials named normally (`MAT_Obsidian`, `MAT_Bronze`) so they preserve your PBR textures untouched!
3. **Export Settings (Blender → glTF 2.0 `.glb`)**:
   - Format: `glTF Binary (.glb)`
   - Save directly into `c:\Projects\golems-revival\assets\models\<kind>.glb` (`blade.glb`, `hound.glb`, `ember.glb`, `bolt.glb`, `core.glb`, `pylon.glb`)
   - Launch `play-game.bat` — Godot 4 auto-imports and swaps the placeholder mesh for your 3D model automatically!

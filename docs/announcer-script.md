# Golems Revival — ElevenLabs Announcer Script Sheet

Drop your generated `.mp3` files into `public/audio/announcer/` using the exact filenames below. The Announcer Engine automatically detects and plays any file present, falling back cleanly to synthesized radio stings + kinetic banners for any missing clips.

**Recommended Voice Style (ElevenLabs):** Deep, resonant, slightly gravelly arena announcer — high energy, punchy cadence (classic Unreal Tournament / Quake / Battle.net custom map feel).

| Filename | Spoken Line | Trigger Condition |
| :--- | :--- | :--- |
| `first_blood.mp3` | "First Blood!" | First kill of the entire match |
| `double_kill.mp3` | "Double Kill!" | 2 rapid kills within streak window |
| `multi_kill.mp3` | "Multi Kill!" | 4 rapid kills within streak window |
| `mega_kill.mp3` | "Mega Kill!" | 7 rapid kills within streak window |
| `ultra_kill.mp3` | "Ultra Kill!" | 12 rapid kills within streak window |
| `monster_kill.mp3` | "M-M-Monster Kill!" | 20+ rapid kills within streak window |
| `killing_spree.mp3` | "Killing Spree!" | Player reaches 50 kills |
| `rampage.mp3` | "Rampage!" | Player reaches 150 kills |
| `dominating.mp3` | "Dominating!" | Player reaches 300 kills |
| `unstoppable.mp3` | "Unstoppable!" | Player reaches 500 kills |
| `godlike.mp3` | "Godlike!" | Player reaches 800 kills |
| `tier_up.mp3` | "Golem Tier Upgraded!" | Human player unlocks a new Tier |
| `golem_forged.mp3` | "A new Golem has been forged!" | Any player completes a 3-part Forge combo |
| `titan_unleashed.mp3` | "Mythic Titan unleashed!" | Any player completes a 4-part Mythic Forge |
| `center_captured.mp3` | "Center Citadel captured!" | A player captures the Fate of Golem Center |
| `core_destroyed.mp3` | "Golem Core destroyed!" | Any player's Core is razed / eliminated |
| `sudden_death.mp3` | "Sudden Death! All shields failing!" | Match hits Sudden Death timer |
| `victory.mp3` | "Victory! Total Domination!" | Human player / team wins |
| `defeat.mp3` | "Defeat. Your Core has fallen." | Human player's Core is destroyed |

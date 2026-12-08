# Golems Revival — ElevenLabs Announcer Script Sheet

Drop your generated `.mp3` files into `assets/audio/announcer/` using the exact filenames below (or double-click `generate-announcer.bat` with `ELEVENLABS_API_KEY` set in `.env`). The Announcer Engine checks `.mp3`, `.ogg`, then `.wav` automatically—so generated ElevenLabs `.mp3` clips cleanly override the built-in processed `.ogg` fallback voice pack!

**Recommended Voice Style (ElevenLabs):** Deep, resonant, slightly gravelly arena announcer — high energy, punchy cadence (Unreal Tournament / Quake / Battle.net custom map feel).

| Filename | Spoken Line | Trigger Condition |
| :--- | :--- | :--- |
| `battle_begins.mp3` | "Battle begins!" | 10-second Prep countdown reaches 0 |
| `draft_started.mp3` | "Ascension Draft! Choose your evolution." | Global Roguelike 4-Card Draft opens |
| `hero_slain.mp3` | "A Hero Golem has fallen!" | Any player's Primordial Hero Golem is slain |
| `hero_respawned.mp3` | "Your Hero Golem awakens!" | Human player's Hero Golem respawns at Core |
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
| `center_captured.mp3` | "Center Citadel captured!" | A player captures the Center Citadel |
| `core_destroyed.mp3` | "Golem Core destroyed!" | Any player's Core is razed / eliminated |
| `sudden_death.mp3` | "Sudden Death! Core shields failing!" | Match hits Sudden Death timer |
| `victory.mp3` | "Victory! Total Domination!" | Human player / team wins |
| `defeat.mp3` | "Defeat. Your Core has fallen." | Human player's Core is destroyed |

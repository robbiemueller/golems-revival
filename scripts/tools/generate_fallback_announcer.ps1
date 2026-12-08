# Generates out-of-the-box processed arena announcer .ogg clips into assets/audio/announcer/
# using Windows System.Speech + ffmpeg (pitch-dropped, bass-boosted, metallic arena reverb).
# Whenever ElevenLabs .mp3 files are placed alongside them, SoundManager automatically prefers .mp3!

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Speech

$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$outDir = Join-Path $repoRoot "assets\audio\announcer"
$tmpDir = Join-Path $env:TEMP "golems_announcer_wav"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null

$lines = @{
    "battle_begins"   = "Battle begins!"
    "draft_started"   = "Ascension Draft! Choose your evolution."
    "hero_slain"      = "A Hero Golem has fallen!"
    "hero_respawned"  = "Your Hero Golem awakens!"
    "first_blood"     = "First Blood!"
    "double_kill"     = "Double Kill!"
    "multi_kill"      = "Multi Kill!"
    "mega_kill"       = "Mega Kill!"
    "ultra_kill"      = "Ultra Kill!"
    "monster_kill"    = "Monster Kill!"
    "killing_spree"   = "Killing Spree!"
    "rampage"         = "Rampage!"
    "dominating"      = "Dominating!"
    "unstoppable"     = "Unstoppable!"
    "godlike"         = "Godlike!"
    "tier_up"         = "Golem Tier upgraded!"
    "center_captured" = "Center Citadel captured!"
    "core_destroyed"  = "Golem Core destroyed!"
    "sudden_death"    = "Sudden Death! Core shields failing!"
    "victory"         = "Victory! Total Domination!"
    "defeat"          = "Defeat. Your Core has fallen."
}

$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
$synth.Rate = -1

foreach ($key in $lines.Keys) {
    $rawWav = Join-Path $tmpDir "$key.wav"
    $outOgg = Join-Path $outDir "$key.ogg"
    $synth.SetOutputToWaveFile($rawWav)
    $synth.Speak($lines[$key])
    $synth.SetOutputToNull()

    # Deepen pitch (-28%), restore crisp pace, warm bass, subtle metallic arena echo & normalize
    $filter = "asetrate=22050*0.72,aresample=44100,atempo=1.28,equalizer=f=130:t=q:w=1.1:g=5,aecho=0.8:0.7:45|90:0.25|0.12,acompressor=threshold=-16dB:ratio=3,alimiter=limit=0.92"
    & ffmpeg -y -loglevel error -i $rawWav -af $filter -c:a libvorbis -q:a 5 $outOgg
    if ($LASTEXITCODE -ne 0) {
        throw "ffmpeg failed for $key"
    }
}

Remove-Item -Recurse -Force $tmpDir -ErrorAction SilentlyContinue
Write-Host "GENERATED_FALLBACK_ANNOUNCER_CLIPS=$($lines.Count)"

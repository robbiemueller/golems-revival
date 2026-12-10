class_name SoundManager
extends Node

signal banner_requested(headline: String, subtext: String)

var muted: bool = false

var _announcer_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _announcer_clips: Dictionary = {}
var _queue: Array[Dictionary] = []
var _busy_until_ms: int = 0
var _last_played: Dictionary = {}

# Pre-synthesized crisp WAV clips (zero external audio dependencies required!)
var _wav_ui_click: AudioStreamWAV
var _wav_ui_hover: AudioStreamWAV
var _wav_title_enter: AudioStreamWAV
var _wav_cmd_move: AudioStreamWAV
var _wav_cmd_atk: AudioStreamWAV
var _wav_spark: AudioStreamWAV
var _wav_blast: AudioStreamWAV
var _wav_sting: AudioStreamWAV
var _wav_draft_open: AudioStreamWAV
var _wav_card_pick: AudioStreamWAV
var _wav_chain_arc: AudioStreamWAV
var _wav_rail_shot: AudioStreamWAV

func _ready() -> void:
	_announcer_player = AudioStreamPlayer.new()
	_announcer_player.volume_db = -1.5
	add_child(_announcer_player)

	for _i in range(12):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		_sfx_players.append(p)

	_wav_ui_click = _make_tone_wav(740.0, 960.0, 0.045, 0.25)
	_wav_ui_hover = _make_tone_wav(1120.0, 1340.0, 0.022, 0.14)
	_wav_title_enter = _make_chord_wav([261.63, 392.00, 523.25], 0.42, 0.30)
	_wav_cmd_move = _make_tone_wav(620.0, 780.0, 0.06, 0.28)
	_wav_cmd_atk = _make_tone_wav(460.0, 290.0, 0.075, 0.30)
	_wav_spark = _make_tone_wav(920.0, 260.0, 0.055, 0.16)
	_wav_blast = _make_noise_wav(0.24, 0.36)
	_wav_sting = _make_tone_wav(293.66, 587.33, 0.28, 0.32)
	_wav_draft_open = _make_chord_wav([220.0, 329.63, 440.0], 0.38, 0.30)
	_wav_card_pick = _make_chord_wav([523.25, 659.25, 783.99], 0.22, 0.32)
	_wav_chain_arc = _make_tone_wav(1480.0, 520.0, 0.09, 0.22)
	_wav_rail_shot = _make_tone_wav(1120.0, 180.0, 0.11, 0.24)

	_scan_elevenlabs_clips()

func _scan_elevenlabs_clips() -> void:
	var clip_names := [
		"battle_begins", "draft_started", "hero_slain", "hero_respawned",
		"first_blood", "double_kill", "multi_kill", "mega_kill", "ultra_kill", "monster_kill",
		"killing_spree", "rampage", "dominating", "unstoppable", "godlike",
		"tier_up", "center_captured", "core_destroyed", "sudden_death", "victory", "defeat",
	]
	for cname in clip_names:
		for ext in ["mp3", "ogg", "wav"]:
			var path := "res://assets/audio/announcer/%s.%s" % [cname, ext]
			if ResourceLoader.exists(path):
				var stream := load(path)
				if stream is AudioStream:
					_announcer_clips[cname] = stream
					break

func play_ui_click() -> void:
	_play_sfx(_wav_ui_click, -8.0)

func play_ui_hover() -> void:
	_play_throttled("hover", 45, _wav_ui_hover, -18.0)

func play_title_enter() -> void:
	_play_sfx(_wav_title_enter, -5.0)

func play_command_click(is_attack: bool) -> void:
	_play_throttled("cmd", 45, _wav_cmd_atk if is_attack else _wav_cmd_move, -6.0)

func play_test_announcer() -> void:
	_queue_announcement({
		"type": "announcer", "clip": "battle_begins",
		"headline": "ARENA ANNOUNCER TEST", "subtext": "Voice Pack Active (%d clips loaded)" % _announcer_clips.size(),
		"priority": 99,
	})
	_busy_until_ms = 0
	pump_announcer()

func get_loaded_clip_count() -> int:
	return _announcer_clips.size()

func ingest_events(events: Array[Dictionary]) -> void:
	for ev in events:
		match ev.get("type", ""):
			"hit":
				var st := str(ev.get("style", "spark"))
				if st == "blast":
					_play_throttled("blast", 85, _wav_blast, -7.0)
				elif st == "bolt" or st == "plasma":
					_play_throttled("rail", 75, _wav_rail_shot, -12.0)
				else:
					_play_throttled("spark", 65, _wav_spark, -14.0)
			"chain_arc":
				_play_throttled("chain", 60, _wav_chain_arc, -9.0)
			"draft_started":
				_play_sfx(_wav_draft_open, -4.0)
			"hero_ascended":
				if int(ev.get("player_id", -1)) == 0:
					_play_sfx(_wav_card_pick, -5.0)
			"hero_slam":
				_play_throttled("hero_slam", 120, _wav_blast, -3.5)
			"core_destroyed":
				_play_sfx(_wav_blast, -2.0)
			"announcer":
				_queue_announcement(ev)
	pump_announcer()

func _queue_announcement(ev: Dictionary) -> void:
	_queue.append(ev)
	_queue.sort_custom(func(a, b): return int(a.get("priority", 0)) > int(b.get("priority", 0)))
	if _queue.size() > 4:
		_queue.resize(4)

func pump_announcer() -> void:
	var now := Time.get_ticks_msec()
	if now < _busy_until_ms or _queue.is_empty():
		return
	var item: Dictionary = _queue.pop_front()
	banner_requested.emit(str(item.get("headline", "")), str(item.get("subtext", "")))

	var clip_id: String = item.get("clip", "")
	if not muted:
		if _announcer_clips.has(clip_id):
			var stream: AudioStream = _announcer_clips[clip_id]
			_announcer_player.stream = stream
			_announcer_player.play()
			_busy_until_ms = now + maxi(1400, int(stream.get_length() * 1000.0) + 250)
			return
		_play_sfx(_wav_sting, -5.0)
	_busy_until_ms = now + 1850

func _play_throttled(key: String, min_ms: int, stream: AudioStream, vol_db: float) -> void:
	if muted:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(key, 0)) < min_ms:
		return
	_last_played[key] = now
	_play_sfx(stream, vol_db)

func _play_sfx(stream: AudioStream, vol_db: float) -> void:
	if muted or stream == null:
		return
	var p := _sfx_players[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	p.stream = stream
	p.volume_db = vol_db
	p.play()

func _make_tone_wav(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(rate)
		var env := (1.0 - t) * (1.0 - t)
		var s := int(clampf(sin(phase) * amp * env, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func _make_chord_wav(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var inv := 1.0 / maxf(1.0, float(freqs.size()))
	for i in range(count):
		var t := float(i) / float(count)
		var env := sin(minf(1.0, t * 8.0) * PI * 0.5) * pow(1.0 - t, 1.4)
		var sum := 0.0
		for f_raw in freqs:
			var f := float(f_raw)
			sum += sin(TAU * f * (float(i) / float(rate)))
		var s := int(clampf(sum * inv * amp * env, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

func _make_noise_wav(dur: float, amp: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.18)
		var env := exp(-t * 4.2)
		var s := int(clampf(lp * amp * env, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav

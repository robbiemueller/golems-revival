class_name SteamPlatform
extends Node

signal steam_lobby_created(lobby_id: int)
signal steam_lobby_joined(lobby_id: int)
signal steam_join_requested(lobby_id: int, friend_id: int)

var _steam: Object = null
var _initialized: bool = false
var _app_id: int = 480
var _steam_id: int = 0
var _persona_name: String = ""
var active_lobby_id: int = 0
var _last_rich_presence: String = ""

func _ready() -> void:
	_try_init_steam()

func _try_init_steam() -> void:
	if not Engine.has_singleton("Steam"):
		return
	_steam = Engine.get_singleton("Steam")
	if FileAccess.file_exists("res://steam_appid.txt"):
		var f := FileAccess.open("res://steam_appid.txt", FileAccess.READ)
		if f != null:
			var txt := f.get_as_text().strip_edges()
			f.close()
			if txt.is_valid_int():
				_app_id = int(txt)

	if _steam.has_method("steamInitEx"):
		var res = _steam.call("steamInitEx", _app_id, true)
		if res is Dictionary and int(res.get("status", 1)) != 0:
			return
	elif _steam.has_method("steamInit"):
		var ok = _steam.call("steamInit")
		if ok is bool and not ok:
			return

	_initialized = true
	if _steam.has_method("getSteamID"):
		_steam_id = int(_steam.call("getSteamID"))
	if _steam.has_method("getPersonaName"):
		_persona_name = str(_steam.call("getPersonaName"))
	if _steam.has_signal("lobby_created"):
		_steam.connect("lobby_created", _on_steam_lobby_created)
	if _steam.has_signal("lobby_joined"):
		_steam.connect("lobby_joined", _on_steam_lobby_joined)
	if _steam.has_signal("join_lobby_requested"):
		_steam.connect("join_lobby_requested", func(lid: int, fid: int):
			steam_join_requested.emit(lid, fid)
		)

func _process(_delta: float) -> void:
	if _initialized and _steam != null and _steam.has_method("run_callbacks"):
		_steam.call("run_callbacks")

func is_available() -> bool:
	return _initialized and _steam != null

func get_persona_name() -> String:
	return _persona_name if _persona_name != "" else "Commander"

func get_steam_id() -> int:
	return _steam_id

func get_status_label() -> String:
	if is_available():
		return "Steam Connected (%s • App %d)" % [get_persona_name(), _app_id]
	return "ENet Direct / LAN Ready (GodotSteam offline)"

func set_rich_presence(status_text: String) -> void:
	if not is_available() or status_text == _last_rich_presence:
		return
	_last_rich_presence = status_text
	if _steam.has_method("setRichPresence"):
		_steam.call("setRichPresence", "steam_display", "#StatusFull")
		_steam.call("setRichPresence", "status", status_text)

func create_steam_lobby(is_private: bool, max_members: int = 8) -> void:
	if not is_available() or not _steam.has_method("createLobby"):
		return
	# Lobby type: 1 = Friends Only, 2 = Public
	var ltype := 1 if is_private else 2
	_steam.call("createLobby", ltype, clampi(max_members, 2, 8))

func join_steam_lobby(lobby_id: int) -> void:
	if not is_available() or lobby_id <= 0 or not _steam.has_method("joinLobby"):
		return
	_steam.call("joinLobby", lobby_id)

func open_friend_invite_overlay() -> bool:
	if not is_available():
		return false
	if active_lobby_id > 0 and _steam.has_method("activateGameOverlayInviteDialog"):
		_steam.call("activateGameOverlayInviteDialog", active_lobby_id)
		return true
	if _steam.has_method("activateGameOverlay"):
		_steam.call("activateGameOverlay", "Friends")
		return true
	return false

func cloud_write_json(filename: String, content: String) -> bool:
	if not is_available() or not _steam.has_method("fileWrite"):
		return false
	var bytes := content.to_utf8_buffer()
	return bool(_steam.call("fileWrite", filename, bytes, bytes.size()))

func cloud_read_json(filename: String) -> String:
	if not is_available() or not _steam.has_method("fileExists") or not bool(_steam.call("fileExists", filename)):
		return ""
	if not _steam.has_method("getFileSize") or not _steam.has_method("fileRead"):
		return ""
	var sz := int(_steam.call("getFileSize", filename))
	if sz <= 0:
		return ""
	var res = _steam.call("fileRead", filename, sz)
	if res is Dictionary and bool(res.get("ret", false)):
		var buf: PackedByteArray = res.get("buf", PackedByteArray())
		return buf.get_string_from_utf8()
	return ""

func _on_steam_lobby_created(connect_code: int, lobby_id: int) -> void:
	if connect_code == 1:
		active_lobby_id = lobby_id
		steam_lobby_created.emit(lobby_id)

func _on_steam_lobby_joined(lobby_id: int, _perm: int, _locked: bool, response: int) -> void:
	if response == 1:
		active_lobby_id = lobby_id
		steam_lobby_joined.emit(lobby_id)

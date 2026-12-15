extends Node

signal changed()

var games: Dictionary = {}
var refresh: Dictionary = {}
var refresh_pending := false
var refresh_error := ""
var _requested_at := 0.0
var _folder := ""
var _raw := ""


func _ready() -> void:
	_folder = OS.get_environment("PC1_METADATA_HOME")
	if _folder.is_empty():
		_folder = _pc1_data(OS.get_environment("HOME"), "metadata", "metadata")
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_poll)
	add_child(timer)
	_poll()


func _poll() -> void:
	if refresh_pending and Time.get_unix_time_from_system() - _requested_at > 90:
		refresh_pending = false
		refresh_error = "Metadata service did not respond. Try again."
		changed.emit()
	var path := _folder.path_join("state.json")
	if not FileAccess.file_exists(path):
		return
	var raw := FileAccess.get_file_as_string(path)
	if raw == _raw:
		return
	var data: Variant = JSON.parse_string(raw)
	if not data is Dictionary or not data.get("games") is Dictionary:
		return
	_raw = raw
	games = data.games
	refresh = data.get("refresh", {})
	if float(refresh.get("started_at", 0)) >= _requested_at:
		refresh_pending = false
	changed.emit()


func refresh_all() -> void:
	if refresh_pending or refresh.get("status", "") == "loading":
		return
	_requested_at = Time.get_unix_time_from_system()
	refresh_pending = request("refresh-all", "")
	refresh_error = "" if refresh_pending else "Could not request metadata update. Try again."
	changed.emit()


func enrich(entry: Dictionary) -> Dictionary:
	var result := entry.duplicate(true)
	var metadata: Dictionary = games.get(str(entry.get("id", "")), {})
	result["metadata"] = metadata
	if not str(metadata.get("title", "")).is_empty():
		result["title"] = metadata.title
	var title := str(metadata.get("overrides", {}).get("title", ""))
	if not title.is_empty():
		result["title"] = title
	# Keep installation source, executable, input mode and stable library ID local.
	var assets: Dictionary = metadata.get("assets", {})
	for kind in ["cover", "header"]:
		var path := str(assets.get(kind, {}).get("path", ""))
		if FileAccess.file_exists(path):
			result["cover"] = path
			break
	return result


func request(action: String, game_id: String, extra: Dictionary = {}) -> bool:
	var folder := _folder.path_join("requests")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	var path := folder.path_join("%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	var data := extra.duplicate()
	data.merge({"action": action, "game_id": game_id}, true)
	file.store_string(JSON.stringify(data))
	file.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


## ~/.local/share/pc1/<name>, or the MarwanOS-era folder while only that exists.
static func _pc1_data(home_dir: String, folder_name: String, legacy_name: String) -> String:
	var pc1_dir := home_dir.path_join(".local/share/pc1").path_join(folder_name)
	var legacy_dir := home_dir.path_join(".local/share/marwanos").path_join(legacy_name)
	if DirAccess.dir_exists_absolute(legacy_dir) and not DirAccess.dir_exists_absolute(pc1_dir):
		return legacy_dir
	return pc1_dir

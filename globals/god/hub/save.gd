# SaveHub — what the player keeps between runs, in files of their own:
# the saved match, one slot; the hall of fame, across matches; and the
# settings, across installs. One of the Hubs that compose God; see god.gd.
# The files are the Drive's to read and write (D14e): the saves never open
# one themselves.
#
# It knows nothing above God, so it never calls The nor I18n. Whatever has
# something to save hears `save_requested` and hands its part in with
# `add_extras()`, and takes it back from `load_completed`, after the
# module of the save is back: The with its session, the board, and I18n with
# the language (D14b). The settings are the same: it applies what is its own,
# the volume, and announces them (`settings_applied`), and I18n takes the
# language. It keeps nothing of the module.
extends D5Hub
class_name SaveHub

const SAVE_VERSION := 3

signal save_requested()                     # every part hands its own in, with add_extras()
signal load_completed(extras: Dictionary)   # every part takes its own back, by its key
signal settings_applied(settings: Dictionary)  # every key a part reads, the language among them

# Where the files live. A test points it at a folder of its own, so it
# never touches the player's.
var folder: String = "user://"

## The settings applied last, every key with its default when it was not given.
var settings: Dictionary = {}

var _pending_extras: Dictionary = {}

func save_path() -> String:
	return folder.path_join("save.json")

func hall_path() -> String:
	return folder.path_join("hall_of_fame.json")

func settings_path() -> String:
	return folder.path_join("settings.json")

# --- Save / Load ---

func save_game() -> bool:
	_pending_extras.clear()
	save_requested.emit()
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"timestamp": Time.get_datetime_string_from_system(),
		"module_id": Drive.active_module(),
		"extras": _pending_extras.duplicate(true),
	}
	if not Drive.write_json(save_path(), payload):
		Log.log(self, "error", "God.saves: failed to write the save file")
		return false
	Log.log(self, "info", "God.saves: game saved (" + save_path() + ")")
	return true

func add_extras(key: String, data: Variant) -> void:
	_pending_extras[key] = data

func load_game() -> Dictionary:
	if not has_save():
		return {}
	var parsed: Variant = Drive.read_json(save_path())
	if not parsed is Dictionary:
		Log.log(self, "error", "God.saves: the save file does not read as a save")
		return {}
	return parsed as Dictionary

# The module of the save comes back first, then every part takes its own
# back: the language is I18n's part.
func apply_save(payload: Dictionary) -> void:
	if payload.is_empty():
		return
	var module_id: String = String(payload.get("module_id", ""))
	if module_id != "" and Drive.active_module() != module_id:
		Drive.set_module(module_id)
	var extras: Variant = payload.get("extras", {})
	load_completed.emit(extras as Dictionary if extras is Dictionary else {})

func has_save() -> bool:
	return Drive.has_file(save_path())

func delete_save() -> void:
	if Drive.remove_file(save_path()):
		Log.log(self, "info", "God.saves: save deleted")

# --- Hall of Fame (persists across playthroughs) ---

func load_hall_of_fame() -> Array:
	var parsed: Variant = Drive.read_json(hall_path())
	return parsed as Array if parsed is Array else []

func save_hall_of_fame(entries: Array) -> void:
	Drive.write_json(hall_path(), entries)

func add_hall_entry(entry: Dictionary) -> void:
	var entries: Array = load_hall_of_fame()
	entries.append(entry)
	save_hall_of_fame(entries)

# --- Settings (persist across playthroughs and installs) ---

func default_settings() -> Dictionary:
	return {
		"volume_master": 1.0,
		"volume_music": 0.8,
		"volume_sfx": 1.0,
		"lang": "pt",
	}

func load_settings() -> Dictionary:
	var defaults: Dictionary = default_settings()
	var parsed: Variant = Drive.read_json(settings_path())
	if not parsed is Dictionary:
		return defaults
	var data: Dictionary = parsed as Dictionary
	for key: String in defaults.keys():
		if not data.has(key):
			data[key] = defaults[key]
	return data

func save_settings(data: Dictionary) -> void:
	if not Drive.write_json(settings_path(), data):
		Log.log(self, "error", "God.saves: failed to write settings")

# The settings, applied: the volume of each audio bus, and every key
# announced, for the language, which is I18n's. A key that is not given takes
# its default. God has the saved ones applied when it builds its Hubs; an
# options screen applies them again after a change.
func apply_settings(data: Dictionary) -> void:
	settings = default_settings()
	settings.merge(data, true)
	_apply_bus_volume("Master", float(settings["volume_master"]))
	_apply_bus_volume("Music", float(settings["volume_music"]))
	_apply_bus_volume("SFX", float(settings["volume_sfx"]))
	settings_applied.emit(settings.duplicate(true))

func _apply_bus_volume(bus_name: String, linear: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var clamped: float = clampf(linear, 0.0, 1.0)
	if clamped <= 0.0001:
		AudioServer.set_bus_mute(idx, true)
		AudioServer.set_bus_volume_db(idx, -80.0)
	else:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, linear_to_db(clamped))

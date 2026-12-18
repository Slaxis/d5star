# DefManager: the service of the Drive for the definitions of the game (D66). It reads the configuration, and at the
# boot and at each module made active it has three pieces do the work, each one job:
#
#   DefReader    what is written: reads the disk and checks the format
#   DefLayers    how the layers join: the Defs and their overrides, each Thing to its KindDef, merged
#   DefDatabase  what is ready: keeps it and answers, the owner of the names (D65)
#
# A module made active makes a new database, read and placed in full before it takes the old one's place, so whoever
# held the old one reads it as it was. The doors here hand each question to the database of now; they stay until
# the language layer has its own door (D67).
#
# A Def is provided or inferred. A provided Def is a script, one `.gd` each, in the game's folder of Defs,
# `game/defs/` (`defs` in d5star.json), with an optional `.json` beside it that it loads whole; a module's `system/`
# may override its script and merge over its data. The library provides none of its own. The Things of a module live
# under its `things/`; how they are written is the DefReader's, and how they are placed, the DefLayers'.
extends D5Manager
class_name DefManager

const ID := "defs"
const GD_EXT := DefReader.GD_EXT
const JSON_EXT := DefReader.JSON_EXT
# The keys of a Thing that place it, which no Def receives, and the keys of before the boot refuses: the format is
# the DefReader's, named here too for who reads it by this name.
const KEY_ID := DefReader.KEY_ID
const KEY_DEF := DefReader.KEY_DEF
const KEY_ANCESTOR := DefReader.KEY_ANCESTOR
const KEY_ABSTRACT := DefReader.KEY_ABSTRACT
const GONE: Dictionary = DefReader.GONE

func manager_id() -> String: return ID

var defs_root: String = "res://game/defs"
var system_subdir: String = "system"
# Subdirectory inside a module's content_root that holds the Things, at any depth. Named `def_things` in the config
# to avoid colliding with the engine-level `"things"` (which points at the legacy Thing autoload base).
var def_things_subdir: String = "things"
# The ids of the native Things, the roots of the chains: the library's and each composite's, as the configuration
# registers them.
var natives: Array[String] = []
## The walk of a folder and the listing of one, the PathManager's `files` and `entries`, which the Drive hands at
## boot (D43): what the walk skips, a mod of the player that broke (D29), no Thing of it is read.
var files: Callable = Callable()
var entries: Callable = Callable()
## The index of the names of the Things placed (D60, D65): the database's of now; the Drive hands the game's
## (`Drive.names()`).
var names: Names:
	get:
		return _db.names

var _provided: Dictionary = {}    # def id -> { "file", "script", "json" }: the game's provided Defs, as the scan read them
var _db: DefDatabase = DefDatabase.new()

func configure(config: Dictionary) -> void:
	var game_root: String = "res://" + String(config.get("game_root", "game"))
	defs_root = game_root + "/" + String(config.get("defs", "defs"))
	system_subdir = String(config.get("system", system_subdir))
	def_things_subdir = String(config.get("def_things", def_things_subdir))
	natives.clear()
	var given: Variant = config.get("natives", {})
	if given is Dictionary:
		for id: Variant in (given as Dictionary):
			natives.append(String(id).strip_edges())

## The provided Defs of the game, read again: a database with them alone, until a module is made active.
func scan() -> void:
	var reader: DefReader = _reader()
	var db := DefDatabase.new()
	_provided.clear()
	for read: Dictionary in reader.scripts(defs_root):
		var def: Def = DefLayers.provide(read["script"], read["file"], read["json"])
		if def == null:
			continue
		_provided[def.def_id] = read
		db.defs[def.def_id] = def
	db.add_errors(reader.errors, reader.error_paths)
	_db = db

# The module changed: its Things, and its overrides of the provided Defs, take the last module's place.
func on_module_changed(_module_id: String, content_roots: Array[String], _module_roots: Array[String]) -> void:
	apply_module_overrides(content_roots)

## A new database for the content roots, given highest priority first: the active module, then the modules it
## requires.
func apply_module_overrides(content_roots: Array[String]) -> void:
	var reader: DefReader = _reader()
	var layers := DefLayers.new(natives)
	var db := DefDatabase.new()
	for def_id: String in _provided:
		var given: Dictionary = _provided[def_id]
		var file: String = given["file"]
		var def: Def = DefLayers.layered_def(def_id, given["script"], given["json"],
			reader.system_scripts(file, content_roots), reader.system_json(file, content_roots))
		if def != null:
			db.defs[def_id] = def
	var read: Array[Dictionary] = reader.things(content_roots)
	db.add_errors(reader.errors, reader.error_paths)
	var placed: int = layers.place(read, db)
	db.add_errors(layers.errors, layers.error_paths)
	if not read.is_empty():
		print("[DefManager] %d of %d Things placed; %d Defs, %d of them inferred; %d errors" % [
			placed, read.size(), db.defs.size(), db.inferred.size(), db.errors().size()])
	_db = db

func _reader() -> DefReader:
	return DefReader.new(files, entries, def_things_subdir, system_subdir)

## The database of now: what the active modules made ready.
func database() -> DefDatabase:
	return _db

# ─── The doors, each handed to the database ───────────────────────

func errors() -> Array[String]: return _db.errors()
func error_paths() -> Array[String]: return _db.error_paths()
func paths_of(thing_id: String) -> Array[String]: return _db.paths_of(thing_id)
func thing(thing_id: String) -> Dictionary: return _db.thing(thing_id)
func layers(thing_id: String) -> Array[Dictionary]: return _db.layers(thing_id)
func thing_names() -> Array[String]: return _db.thing_names()
func get_def(def_id: String) -> Def: return _db.get_def(def_id)
func list_ids() -> Array[String]: return _db.list_ids()

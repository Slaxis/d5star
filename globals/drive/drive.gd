# Service locator for parsers, loaders, assets, path resolution,
# module management, defs. Routes every typed resource lookup
# through the appropriate D5Manager — game/engine code never touches
# `load()`, `ResourceLoader`, `FileAccess`, or `ProjectSettings`
# directly. The only escape is `_bootstrap_json` below, used to
# read the engine config before ResourceManager exists.
#
# The module is the ModuleManager's: Drive passes its calls through, and
# each manager that keeps something of the module hears the change on its
# own, so Drive knows none of them.
extends Node

const ENGINE_CONFIG_NAME := "engine.json"
const PROJECT_CONFIG := "res://d5star.json"

# The active module changed, after every manager heard it: for the rest of
# the game, such as God.
signal active_module_changed(module_id: String)

var _managers: Dictionary = {}  # manager_id -> D5Manager
var _config: Dictionary = {}    # engine.json, with the game's d5star.json over it

# --- Bootstrap (only for engine config — ResourceManager isn't alive yet) ---

func _bootstrap_json(path: String) -> Dictionary:
	if path == "":
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		Log.log(self, "error", "Drive: failed to open bootstrap JSON: " + path)
		return {}
	var text: String = file.get_as_text()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	Log.log(self, "error", "Drive: bootstrap JSON parse failed: " + path)
	return {}

func _scan_files(root: String, ext: String, results: Array[String]) -> void:
	if root == "":
		return
	var dir: DirAccess = DirAccess.open(root)
	if dir == null:
		var global_root: String = ProjectSettings.globalize_path(root)
		dir = DirAccess.open(global_root)
		if dir == null:
			return
		root = global_root
	dir.list_dir_begin()
	while true:
		var entry: String = dir.get_next()
		if entry == "":
			break
		if entry == "." or entry == ".." or entry.begins_with("."):
			continue
		var entry_path: String = root + "/" + entry
		if _left_out(entry_path):
			continue
		if dir.current_is_dir():
			_scan_files(entry_path, ext, results)
			continue
		# An exported game lists a file it converted as `x.gd.remap`, as the
		# AssetManager reads it.
		if entry.ends_with(".remap"):
			entry = entry.get_basename()
			entry_path = entry_path.get_basename()
		if entry.get_extension().to_lower() == ext:
			results.append(entry_path)
	dir.list_dir_end()

# --- D5Manager registry ---

func _register(mgr: D5Manager) -> void:
	_managers[mgr.manager_id()] = mgr

func _m(id: String) -> D5Manager:
	return _managers.get(id, null)

# --- Boot ---

# The engine root is derived from this script's own location, never
# hardcoded — the library must work from whatever folder it was dropped
# into (res://addons/d5star, res://engine/d5star, ...). drive.gd lives
# at <engine_root>/globals/drive/, hence three get_base_dir() hops.
func _engine_root() -> String:
	return get_script().resource_path.get_base_dir().get_base_dir().get_base_dir()

func _load_engine_config() -> Dictionary:
	var root: String = _engine_root()
	var config: Dictionary = _bootstrap_json(root + "/" + ENGINE_CONFIG_NAME)
	# Project-level layout lives in the game, never inside the library —
	# otherwise every game would have to edit a file inside the submodule.
	# Optional: PathManager, ModuleManager and DefManager all have defaults.
	if FileAccess.file_exists(PROJECT_CONFIG):
		var project: Dictionary = _bootstrap_json(PROJECT_CONFIG)
		# The natives join: each lib registers its own, the library in its
		# engine.json, a composite or the game in d5star.json (J188).
		var natives: Dictionary = {}
		for given: Variant in [config.get("natives", {}), project.get("natives", {})]:
			if given is Dictionary:
				natives.merge(given as Dictionary, true)
		config.merge(project, true)
		config["natives"] = natives
	# Self-location always wins over a stale value in the JSON. PathManager
	# re-prefixes "res://", so store the path without it.
	config["engine_root"] = root.trim_prefix("res://")
	return config

func _get_resource(resource_id: String) -> Resource:
	var pr := _m(ParserManager.ID) as ParserManager
	var pm := _m(PathManager.ID) as PathManager
	var parser := pr.get_parser(resource_id)
	var path := pm.resolve_resource_path(resource_id)
	if not parser or path == "":
		return null
	return pr.get_or_parse(resource_id, parser, path)

func _set_managers() -> void:
	if not _managers.is_empty():
		return
	var config: Dictionary = _load_engine_config()
	_config = config
	_register(ParserManager.new())
	_register(ResourceManager.new())
	_register(AssetManager.new())
	var pm := PathManager.new()
	pm.configure(config)
	_register(pm)
	var mm := ModuleManager.new()
	mm.configure(config)
	_register(mm)
	var dm := DefManager.new()
	dm.configure(config)
	_register(dm)
	# A mod of the player that broke is left out of every reader of the content (D29).
	dm.left_out = mm.is_left_out
	pm.left_out = mm.is_left_out
	_hear_the_module(mm)
	var am: AssetManager = _m(AssetManager.ID) as AssetManager
	var pr: ParserManager = _m(ParserManager.ID) as ParserManager
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	if am == null or pm == null or pr == null or rm == null:
		return
	pr.register_from_assets(am.list(pm.parsers_root()))
	rm.register_from_assets(am.list(pm.loaders_root()))
	_register_operators()
	dm.scan()

# The operations of the merge, "+" and the others, are the scripts of their
# folder (`operators` in engine.json): each a ThingOperator, registered by its
# symbol in the format of the content (Content, D14d) before the Defs read
# their Things, which merge with them. Drive reads the folder itself
# (`scripts_of`): a list through the AssetManager would replace the table that
# `script_by_id` reads.
func _register_operators() -> void:
	for script: Script in scripts_of("operators"):
		var op: Object = script.new()
		if op is ThingOperator:
			Content.register_operator(op as ThingOperator)

func _ready() -> void:
	_set_managers()

# Every other manager hears the module change from the ModuleManager, in the
# order they were registered, and then the rest of the game, through
# `active_module_changed`. A manager that keeps something of the module
# overrides `D5Manager.on_module_changed`; the others keep nothing.
func _hear_the_module(mm: ModuleManager) -> void:
	for mgr: D5Manager in _managers.values():
		if mgr != mm:
			mm.module_changed.connect(mgr.on_module_changed)
	mm.module_changed.connect(func(module_id: String, _content_roots: Array[String], _module_roots: Array[String]) -> void:
		_heard(module_id))

# The managers heard the module: a mod of the player that a Thing the DefManager
# could not place came from is left out, and the module is activated again
# without it, before the rest of the game hears of it (D29, pf:R25); with none,
# the rest of the game hears. The content of the game and of the libraries is
# no mod: what is wrong in it stays, and stops the boot.
func _heard(module_id: String) -> void:
	var mm: ModuleManager = _m(ModuleManager.ID) as ModuleManager
	var dm: DefManager = _m(DefManager.ID) as DefManager
	var broke: Dictionary = {}    # the mod -> its lines
	var lines: Array[String] = dm.errors() if dm != null else [] as Array[String]
	var paths: Array[String] = dm.error_paths() if dm != null else [] as Array[String]
	for i: int in range(mini(lines.size(), paths.size())):
		var mod: String = mm.player_mod_of(paths[i])
		if mod == "":
			continue
		if not broke.has(mod):
			broke[mod] = []
		(broke[mod] as Array).append(lines[i])
	if leave_out(broke):
		return    # heard again, without them
	active_module_changed.emit(module_id)

# --- Settings ---

# A key of the configuration, the game's `d5star.json` over the library's
# `engine.json`, such as `chroma`, the game's chroma; `default` when neither
# has it.
func setting(key: String, default: Variant = null) -> Variant:
	return _config.get(key, default)

# --- Module API: the ModuleManager's, passed through ---

func list_modules() -> Array[ModuleInfo]:
	var mm: ModuleManager = _m(ModuleManager.ID) as ModuleManager
	if mm == null:
		return []
	return mm.list_all()

func set_module(id: String) -> bool:
	var mm: ModuleManager = _m(ModuleManager.ID) as ModuleManager
	if mm == null:
		Log.log(self, "error", "Drive: ModuleManager not initialized.")
		return false
	mm.take_back()
	return mm.activate(id)

# --- The player's broken mods (D29, pf:R25) ---
#
# A mod of the player that breaks takes out only itself: the game opens without
# it, and says which and why. A mod is the first entry below a kind of the
# content in the player's layer, `user://modules/<module>/content/things/<mod>`,
# a folder or a file. What is wrong in the content of the game or of a library
# still stops the boot.

## The player's mods the active module left out, in the order they were: each
## { "path": the folder or file of the mod, "reasons": the lines that broke it },
## for the game to show the player. Empty when every mod loaded.
func skipped_mods() -> Array[Dictionary]:
	var mm: ModuleManager = _m(ModuleManager.ID) as ModuleManager
	return mm.left_out() if mm != null else [] as Array[Dictionary]

# The player's mod a path of the content is in; "" when the path is the game's
# or a library's.
func player_mod_of(path: String) -> String:
	var mm: ModuleManager = _m(ModuleManager.ID) as ModuleManager
	return mm.player_mod_of(path) if mm != null else ""

# Leaves out the player's mods, path -> the lines that broke it, says each in the
# log, and activates the active module again without them; false, doing
# nothing, when every one was out already. Each call leaves out one mod more at
# least, so a mod that breaks only without another goes in the next round, and
# the rounds end.
func leave_out(mods: Dictionary) -> bool:
	var mm: ModuleManager = _m(ModuleManager.ID) as ModuleManager
	if mm == null:
		return false
	var fresh: Dictionary = {}
	for path: String in mods:
		if not mm.is_left_out(path):
			fresh[path] = mods[path]
	if not mm.leave_out(fresh):
		return false
	for path: String in fresh:
		Log.log(self, "error", "A mod of the player is left out, %s: %s" % [path, " | ".join(PackedStringArray(fresh[path] as Array))])
	mm.activate(mm.active())
	return true

func _left_out(path: String) -> bool:
	var mm: ModuleManager = _m(ModuleManager.ID) as ModuleManager
	return mm != null and mm.is_left_out(path)

func active_module() -> String:
	var mm: ModuleManager = _m(ModuleManager.ID) as ModuleManager
	if mm == null:
		return ""
	return mm.active()

# The scripts of a folder of the library's layout, by its key in engine.json
# (`validators`, `operators`), sorted by path; an abstract one is left out:
# it is there to be extended. Drive reads them and builds none: what they are
# is the business of who asks, as God's ThingHub runs the validators (D14c).
func scripts_of(key: String) -> Array[Script]:
	var out: Array[Script] = []
	var pm: PathManager = _m(PathManager.ID) as PathManager
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	if pm == null or rm == null:
		return out
	var paths: Array[String] = []
	_scan_files(pm.library_folder(key), "gd", paths)
	paths.sort()
	for path: String in paths:
		var script: Script = rm.load_resource(path) as Script
		if script != null and not script.is_abstract():
			out.append(script)
	return out

# --- The player's files (D14e) ---
#
# The disk is the Drive's: what keeps the player's files, God's saves among
# them, reads and writes them here, as JSON, and never opens a file itself.

# The JSON of a file: a dictionary, a list, or any value; null when there is no
# such file or it does not parse.
func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text: String = file.get_as_text()
	file.close()
	var json := JSON.new()
	return json.data if json.parse(text) == OK else null

# Writes `data` as JSON, indented, in place of the file; false when the file
# cannot be written.
func write_json(path: String, data: Variant) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "  "))
	file.close()
	return true

func has_file(path: String) -> bool:
	return FileAccess.file_exists(path)

# Removes the file; false when there was none, or it stays.
func remove_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK

# --- Asset API ---

func list(asset_path: String) -> Array[Asset]:
	var am: AssetManager = _m(AssetManager.ID) as AssetManager
	if am == null:
		Log.log(self, "error", "Drive: assets not initialized.")
		return []
	return am.list(asset_path)

func lookup(asset_id: String) -> Asset:
	var am: AssetManager = _m(AssetManager.ID) as AssetManager
	if am == null:
		return null
	if am.assets.is_empty():
		var pm: PathManager = _m(PathManager.ID) as PathManager
		if pm == null:
			return null
		am.list(pm.parsers_root())
	return am.lookup(asset_id)

# --- Resource API (Parser-driven typed Resources) ---

func rules() -> Codex:
	return _get_resource("rules") as Codex

func directories() -> Directories:
	return _get_resource("directories") as Directories

# --- Def API ---

func def(def_id: String) -> Def:
	var dm: DefManager = _m(DefManager.ID) as DefManager
	if dm == null:
		return null
	return dm.get_def(def_id)

func defs() -> Array[String]:
	var dm: DefManager = _m(DefManager.ID) as DefManager
	if dm == null:
		return []
	return dm.list_ids()

# The Things the active modules could not place in a Def, one line each with
# its path. Empty when every Thing found its Def.
func def_errors() -> Array[String]:
	var dm: DefManager = _m(DefManager.ID) as DefManager
	if dm == null:
		return []
	return dm.errors()

# The files that wrote a Thing, by its name or its id, every layer: where a
# line about it may come from (D29).
func paths_of(thing_id: String) -> Array[String]:
	var dm: DefManager = _m(DefManager.ID) as DefManager
	return dm.paths_of(thing_id) if dm != null else [] as Array[String]

# A Thing of the active modules as it was written, every key with it, from a
# list or from a file of its own: the last read of its id, which is the
# module's of highest priority. Empty when no module has it.
func thing(thing_id: String) -> Dictionary:
	var dm: DefManager = _m(DefManager.ID) as DefManager
	if dm == null:
		return {}
	return dm.thing(thing_id)

# The layers of that Thing, each as a module wrote it, the lowest priority
# first: the Things of one id and one def, which a mod writes to change only
# what it writes (Mesclar, J188).
func layers(thing_id: String) -> Array[Dictionary]:
	var dm: DefManager = _m(DefManager.ID) as DefManager
	if dm == null:
		return [] as Array[Dictionary]
	return dm.layers(thing_id)

# The name of each Thing the active modules write, a template too, sorted.
func thing_names() -> Array[String]:
	var dm: DefManager = _m(DefManager.ID) as DefManager
	return dm.thing_names() if dm != null else [] as Array[String]

# --- Path API ---

func _all_content_roots() -> Array[String]:
	var pm: PathManager = _m(PathManager.ID) as PathManager
	if pm == null:
		return []
	return pm.content_roots()

func content_path(asset_id: String, extension: String = "json") -> String:
	var pm: PathManager = _m(PathManager.ID) as PathManager
	if pm == null:
		return ""
	return pm.content_path(asset_id, extension)

# Whether `id` is a native Thing, a root some lib registers (J188).
func is_native(id: String) -> bool:
	var pm: PathManager = _m(PathManager.ID) as PathManager
	return pm != null and pm.native_script(id) != ""

# The ids of the native Things, the roots every Thing descends from.
func natives() -> Array[String]:
	var pm: PathManager = _m(PathManager.ID) as PathManager
	return pm.native_ids() if pm != null else [] as Array[String]

# --- Typed media API (Loader-backed) ---
#
# Every method below resolves an id → path via PathManager, then
# delegates to ResourceManager.load_resource which dispatches to the
# right Loader. Callers never see paths and never call load().

func texture(asset_id: String, extension: String = "png") -> Texture2D:
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	if rm == null:
		return null
	var path: String = content_path(asset_id, extension)
	if path == "":
		return null
	return rm.load_resource(path) as Texture2D

func shader(asset_id: String, extension: String = "gdshader") -> Shader:
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	if rm == null:
		return null
	var path: String = content_path(asset_id, extension)
	if path == "":
		return null
	return rm.load_resource(path) as Shader

func sound(asset_id: String, extension: String = "ogg") -> AudioStream:
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	if rm == null:
		return null
	var path: String = content_path(asset_id, extension)
	if path == "":
		return null
	return rm.load_resource(path) as AudioStream

func scene(scene_id: String) -> PackedScene:
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	var pm: PathManager = _m(PathManager.ID) as PathManager
	if rm == null or pm == null:
		return null
	var path: String = pm.scene_path(scene_id, directories())
	if path == "":
		return null
	return rm.load_resource(path) as PackedScene

# class_name → Script via ResourceManager.resolve_class. Used for
# JSON entries like `"class": "CoastStep"`.
func script(class_name_str: String) -> Script:
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	if rm == null:
		return null
	var path: String = rm.resolve_class(class_name_str)
	if path == "":
		push_warning("Drive.script: unknown class_name '%s'" % class_name_str)
		return null
	return rm.load_resource(path) as Script

# The script a Thing is born from, by the Thing's id. D5Star follows the model
# of Caves of Qud: a module brings, for each Thing, its data, its image and its
# behavior, three files named by its id, `<id>.json`, `<id>.png` and `<id>.gd`.
# So the script of a Thing is the `<id>.gd` of the content of the active
# modules, the highest priority first, and a mod's takes the place of the
# game's. A native Thing, such as the library's "thing" and "mechanic", is
# born from the script its lib registers. No other script
# of the project is a Thing's, whatever its name. Null when the Thing has no
# script of its own: the catalog then gives it the base of its kind.
func script_by_id(id: String) -> Script:
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	var pm: PathManager = _m(PathManager.ID) as PathManager
	if rm == null or pm == null:
		return null
	var key: String = String(id).strip_edges().to_lower()
	var path: String = pm.native_script(key)
	if path == "" and key != "":
		path = pm.content_path(key, "gd")
	if path == "":
		return null
	return rm.load_resource(path) as Script

func json(asset_id: String) -> Dictionary:
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	if rm == null:
		return {}
	var path: String = content_path(asset_id, "json")
	if path == "":
		return {}
	var raw: Variant = rm.load_resource(path)
	return raw if raw is Dictionary else {}

# Raw JSON path read — for callers that already resolved the path
# (the content-scan iterators below). Goes through ResourceManager
# so caching + dispatch still apply.
func read_content(path: String) -> Dictionary:
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	if rm == null:
		# Pre-init fallback (should never trigger in normal boot).
		return _bootstrap_json(path)
	var raw: Variant = rm.load_resource(path)
	return raw if raw is Dictionary else {}

# Every Thing across the content roots, as raw JSON. A file holds one Thing
# (an object) or many (an array): the same two shapes DefManager reads.
func list_all_content() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	for root: String in _all_content_roots():
		var paths: Array[String] = []
		_scan_files(root, "json", paths)
		for path: String in paths:
			results.append_array(_read_things(path))
	return results

# The Things of one content file: the file itself when it is an object, each
# of its objects when it is an array. Empty objects are skipped.
func _read_things(path: String) -> Array[Dictionary]:
	var things: Array[Dictionary] = []
	var rm: ResourceManager = _m(ResourceManager.ID) as ResourceManager
	var raw: Variant = rm.load_resource(path) if rm != null else _bootstrap_json(path)
	var entries: Array = raw if raw is Array else [raw]
	for entry: Variant in entries:
		if entry is Dictionary and not (entry as Dictionary).is_empty():
			things.append(entry as Dictionary)
	return things

# PathManager: resolves all filesystem paths for the engine.
extends D5Manager
class_name PathManager

const ID := "paths"

func manager_id() -> String: return ID

const RES_ROOT       := "res://"
const JSON_EXTENSION := "json"
const SCENE_EXTENSION := "tscn"

var engine_root: String = RES_ROOT + "engine"
var game_root: String = RES_ROOT + "game"
var parsers_subpath: String = "globals/drive/parser/parsers"
var loaders_subpath: String = "globals/drive/loader/loaders"
var validators_subpath: String = "globals/god/validator/validators"
var operators_subpath: String = "resources/content/operators"
# The native Things, the roots every Thing descends from, each by its id
# with the path of its script: the library's in engine.json, a composite's
# or the game's in d5star.json (J188). A path is under the library unless it
# opens with res://.
var natives: Dictionary = {}
var scene_dir_id: String = "scene"
var game_config_name: String = "game"

func configure(config: Dictionary) -> void:
	engine_root = RES_ROOT + String(config.get("engine_root", "engine"))
	game_root = RES_ROOT + String(config.get("game_root", "game"))
	parsers_subpath = String(config.get("parsers", parsers_subpath))
	loaders_subpath = String(config.get("loaders", loaders_subpath))
	validators_subpath = String(config.get("validators", validators_subpath))
	operators_subpath = String(config.get("operators", operators_subpath))
	natives = {}
	var given: Variant = config.get("natives", {})
	if given is Dictionary:
		for id: Variant in (given as Dictionary):
			natives[String(id).strip_edges()] = String((given as Dictionary)[id])    # as its class is named, `StarThing` (D70)
	scene_dir_id = String(config.get("scene_dir", scene_dir_id))
	game_config_name = String(config.get("game_config", game_config_name))

var _content_roots: Array[String] = []
# The folders of the active module and of the modules it requires, its own
# first: a scene is looked for in each (D15).
var _module_roots: Array[String] = []
var _resolvers: Dictionary = {}
# The files of each content root by their name, the first the walk of the root
# (`files`, D43) meets: a file of a folder before a file of its folders, each
# by name. Made again when the module changes, so a file written into the
# content after that is found from the next change on.
var _files: Array[Dictionary] = []
## Whether a path of the content is left out, a mod of the player that broke
## (D29, pf:R25): its files are no one's; the Drive hands the ModuleManager's.
var left_out: Callable = Callable()

func set_module_roots(roots: Array[String], module_roots: Array[String]) -> void:
	_content_roots = roots.duplicate()
	_module_roots = module_roots.duplicate()
	_files.clear()
	for root: String in _content_roots:
		var found: Dictionary = {}
		_index(root, found)
		_files.append(found)

# The module changed: its content roots and its folder are the ones to read.
func on_module_changed(_module_id: String, content_roots: Array[String], module_roots: Array[String]) -> void:
	set_module_roots(content_roots, module_roots)

func register_resolver(resource_id: String, fn: Callable) -> void:
	_resolvers[resource_id.to_lower()] = fn

func _make_resolver(resolved_path: String) -> Callable:
	return func() -> String: return resolved_path

func absorb_directories(dirs: Directories) -> void:
	for key: String in dirs.items.keys():
		if not _resolvers.has(key):
			_resolvers[key] = _make_resolver(_module_root() + "/" + dirs.get_dir(key))

func _make_file_name(path: String, extension: String) -> String:
	if path == "" or extension == "":
		return path
	var suffix: String = "." + extension
	if path.ends_with(suffix):
		return path
	return path + suffix

func _index(root: String, found: Dictionary) -> void:
	for path: String in files(root):
		var named: String = path.get_file()
		if not found.has(named):
			found[named] = path

# --- The walk of a folder (D43) ---
#
# The one walk of the library: every manager that reads a folder of the module
# reads it here, through the Callable the Drive hands it at boot, as it hands
# the `left_out` of the ModuleManager. No manager knows another.

## The files under `root` and its folders, as a game reads them: in each
## folder its files first and then its folders, each by name, so a game reads
## its module in the same order on every system. A name that starts with a dot,
## or a path the game left out (a mod of the player that broke, D29), is
## skipped; a file an exported game converted, `x.png.import` or `x.gd.remap`,
## comes once, by the name the game opens, `x.png`. `ext` keeps only the files
## of that extension; "" keeps every one.
func files(root: String, ext: String = "") -> Array[String]:
	var out: Array[String] = []
	_walk(_openable(root), ext.to_lower(), out)
	return out

## The files and the folders of one folder, each by name, with no name that
## starts with a dot: `{ "files": [...], "folders": [...] }`, both empty when
## the folder does not open.
func entries(dir_path: String) -> Dictionary:
	var found_files: Array[String] = []
	var folders: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path) if dir_path != "" else null
	if dir != null:
		dir.list_dir_begin()
		while true:
			var entry: String = dir.get_next()
			if entry == "":
				break
			if entry.begins_with("."):
				continue
			if dir.current_is_dir():
				folders.append(entry)
			else:
				found_files.append(entry)
		dir.list_dir_end()
	found_files.sort()
	folders.sort()
	return { "files": found_files, "folders": folders }

# A root as it opens: itself, or its path on the disk when only that opens
# (a folder of user:// or outside res://); "" when neither does.
func _openable(root: String) -> String:
	if root == "":
		return ""
	if DirAccess.open(root) != null:
		return root
	var global_root: String = ProjectSettings.globalize_path(root)
	return global_root if DirAccess.open(global_root) != null else ""

func _walk(dir_path: String, ext: String, out: Array[String]) -> void:
	if dir_path == "":
		return
	var listed: Dictionary = entries(dir_path)
	var seen: Dictionary = {}
	for entry: String in listed["files"]:
		var named: String = entry
		var path: String = dir_path + "/" + entry
		if entry.ends_with(".import") or entry.ends_with(".remap"):
			named = entry.get_basename()
			path = path.get_basename()
		if seen.has(named):
			continue
		seen[named] = true
		if _is_left_out(path):
			continue
		if ext != "" and named.get_extension().to_lower() != ext:
			continue
		out.append(path)
	for folder: String in listed["folders"]:
		var path: String = dir_path + "/" + folder
		if not _is_left_out(path):
			_walk(path, ext, out)

func _is_left_out(path: String) -> bool:
	return left_out.is_valid() and bool(left_out.call(path))

# A file of the content by its name: the active module's first, then the
# modules it requires, so a mod's file takes the place of the game's.
func _find_content_asset_multi(file_name: String, extension: String) -> String:
	var target: String = _make_file_name(file_name, extension)
	if target == "":
		return ""
	for found: Dictionary in _files:
		if found.has(target):
			return found[target]
	return ""

func parsers_root() -> String:
	return engine_root + "/" + parsers_subpath

func loaders_root() -> String:
	return engine_root + "/" + loaders_subpath

# The folder of the library's layout that engine.json names by `key`: parsers,
# loaders, validators, operators; "" for a key that names none.
func library_folder(key: String) -> String:
	match key:
		"parsers":
			return parsers_root()
		"loaders":
			return loaders_root()
		"validators":
			return validators_root()
		"operators":
			return operators_root()
	return ""

func validators_root() -> String:
	return engine_root + "/" + validators_subpath

# The operations of the merge, one script each: Field's "+" and others.
func operators_root() -> String:
	return engine_root + "/" + operators_subpath

# The script of a native Thing, by its id; "" when no lib registers that id.
func native_script(id: String) -> String:
	var path: String = String(natives.get(String(id).strip_edges(), ""))
	if path == "":
		return ""
	return path if path.begins_with(RES_ROOT) else engine_root + "/" + path

# The ids of the native Things, in the order they were registered.
func native_ids() -> Array[String]:
	var out: Array[String] = []
	for id: Variant in natives:
		out.append(String(id))
	return out

func resolve_resource_path(resource_id: String) -> String:
	var key: String = resource_id.to_lower()
	# "rules" and "directories" both resolve from the active module's game
	# config file. Handled inline so PathManager keeps no self-capturing
	# resolver Callables — those would form a reference cycle and leak.
	if key == "rules" or key == "directories":
		return _find_content_asset_multi(game_config_name, JSON_EXTENSION)
	if _resolvers.has(key):
		return (_resolvers[key] as Callable).call()
	return ""

# The active module's own folder; empty before the first module.
func _module_root() -> String:
	return _module_roots[0] if not _module_roots.is_empty() else ""

func content_root() -> String:
	if _content_roots.is_empty():
		return ""
	return _content_roots[0]

# All active content roots, highest priority first (active module, then
# the modules it requires). Used to scan content across the dependency set.
func content_roots() -> Array[String]:
	return _content_roots.duplicate()

func content_path(asset_id: String, extension: String = JSON_EXTENSION) -> String:
	var key: String = String(asset_id).strip_edges().to_lower()
	if key == "":
		return ""
	return _find_content_asset_multi(key, extension)

func scene_path(scene_id: String, dirs: Directories) -> String:
	if scene_id == "":
		return ""
	if scene_id.begins_with(RES_ROOT):
		return scene_id
	var scene_dir: String = dirs.get_dir(scene_dir_id, scene_dir_id) if dirs else scene_dir_id
	# 1) Scene shipped inside the active module, else inside a module it
	#    requires, nearest first (D15): a mod that only changes numbers
	#    plays on the screens of the game it asks for.
	for module_root: String in _module_roots:
		var in_module: String = module_root + "/" + scene_dir + "/" + scene_id + "/" + scene_id + "." + SCENE_EXTENSION
		if ResourceLoader.exists(in_module):
			return in_module
	# 2) R5 — game-level shell scene for screens that cannot live inside
	#    a module (e.g. a module/campaign selector shown before any
	#    module is active).
	var in_game: String = game_root + "/" + scene_dir_id + "/" + scene_id + "/" + scene_id + "." + SCENE_EXTENSION
	if ResourceLoader.exists(in_game):
		return in_game
	return ""

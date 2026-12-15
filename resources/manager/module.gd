# ModuleManager: discovers the modules of the game, of the libraries and of
# the user, resolves content roots and dependency load order, and keeps the
# active module. A library mounted at `res://addons/<lib>/` brings a module
# when it has `module/module.json` (D4): a game asks for it with `requires`,
# copying nothing; a module of the game with the same id is the one that
# counts, and the user's folder of that id still overrides its content. The
# library's own module, `core` (`d5star`, D13a), brings the common Things, the
# die and the match: every module loads it without asking, below everything
# it asks for. Activating one
# works out its content roots and tells the managers that listen, through
# `module_changed`, so no one else needs to know which managers keep
# something of the module. (Not `changed`: every Resource has that signal.)
extends D5Manager
class_name ModuleManager

const ID := "modules"

# The active module changed: its id, the content roots of it and of the
# modules it requires, highest priority first, and the folders of the same
# modules in the same order, its own first (D15: a scene of a module it
# requires is its scene too).
signal module_changed(module_id: String, content_roots: Array[String], module_roots: Array[String])

func manager_id() -> String: return ID

var _active: String = ""

var native_root: String = "res://game/modules"
var user_root: String = "user://modules"
# Where the libraries are mounted, and the folder of a library that is its
# module: `res://addons/w4v3s/module`.
var library_root: String = "res://addons"
var library_module: String = "module"
var manifest_name: String = "module.json"
# The library's own module, which every other loads first, below the rest
# (D13a): empty for none.
var core: String = "d5star"
var content_subdir: String = "content"

func configure(config: Dictionary) -> void:
	var game_root: String = "res://" + String(config.get("game_root", "game"))
	native_root = game_root + "/" + String(config.get("modules", "modules"))
	user_root = String(config.get("user_modules", user_root))
	library_root = "res://" + String(config.get("libraries", "addons"))
	library_module = String(config.get("library_module", library_module))
	manifest_name = String(config.get("module_manifest", manifest_name))
	core = String(config.get("core_module", core)).strip_edges().to_lower()
	content_subdir = String(config.get("content", content_subdir))

# The player's mods left out of the active module (D29, pf:R25): the path of
# each, -> the lines that broke it, in the order they were left out. A mod of
# the player is the first entry below a kind of the content in the player's
# layer, a folder or a file: `user://modules/<module>/content/things/<mod>`.
var _left_out: Dictionary = {}

var _native: Dictionary = {}
var _user:   Dictionary = {}
var _library: Dictionary = {}
var _libraries_read: bool = false

func _parse_manifest(manifest_path: String, base_path: String) -> ModuleInfo:
	var file: FileAccess = FileAccess.open(manifest_path, FileAccess.READ)
	if file == null:
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return null
	return ModuleInfo.from_dict(parsed as Dictionary, base_path)

func _scan_dir(root: String, cache: Dictionary, is_user: bool) -> Array[ModuleInfo]:
	var results: Array[ModuleInfo] = []
	for entry: String in _folders(root):
		var module_path: String = root + "/" + entry
		var manifest_path: String = module_path + "/" + manifest_name
		var info: ModuleInfo = _parse_manifest(manifest_path, module_path)
		if info == null or info.id == "":
			continue
		if is_user:
			info.user_path = module_path
		results.append(info)
		cache[info.id] = info
	results.sort_custom(func(a: ModuleInfo, b: ModuleInfo) -> bool: return a.order < b.order)
	return results

## The listing of one folder, the PathManager's `entries`, which the Drive hands
## at boot (D43): the modules are read in the same order on every system.
var entries: Callable = Callable()

func _folders(root: String) -> Array:
	if not entries.is_valid():
		push_error("ModuleManager: no listing of a folder; the Drive hands the PathManager's at boot")
		return []
	return entries.call(root)["folders"]

func scan_native() -> Array[ModuleInfo]:
	_native.clear()
	return _scan_dir(native_root, _native, false)

# The modules the libraries bring: each folder of `library_root` with a
# `library_module` folder that has a manifest; a library with none brings
# none.
func scan_libraries() -> Array[ModuleInfo]:
	_library.clear()
	_libraries_read = true
	var results: Array[ModuleInfo] = []
	for lib: String in _folders(library_root):
		var module_path: String = library_root + "/" + lib + "/" + library_module
		var info: ModuleInfo = _parse_manifest(module_path + "/" + manifest_name, module_path)
		if info == null or info.id == "":
			continue
		results.append(info)
		_library[info.id] = info
	results.sort_custom(func(a: ModuleInfo, b: ModuleInfo) -> bool: return a.order < b.order)
	return results

func scan_user() -> Array[ModuleInfo]:
	_user.clear()
	return _scan_dir(user_root, _user, true)

func list_all() -> Array[ModuleInfo]:
	if _native.is_empty():
		scan_native()
	if not _libraries_read:
		scan_libraries()
	if _user.is_empty():
		scan_user()
	var seen: Dictionary = {}
	var results: Array[ModuleInfo] = []
	for info: ModuleInfo in (_native.values() as Array) + (_library.values() as Array):
		if seen.has(info.id):
			continue
		var user_override: String = user_root + "/" + info.id
		if DirAccess.open(user_override) != null:
			info.user_path = user_override
		results.append(info)
		seen[info.id] = true
	for info: ModuleInfo in (_user.values() as Array):
		if not seen.has(info.id):
			results.append(info)
	results.sort_custom(func(a: ModuleInfo, b: ModuleInfo) -> bool: return a.order < b.order)
	return results

func get_module(id: String) -> ModuleInfo:
	var key: String = id.strip_edges().to_lower()
	if _native.is_empty():
		scan_native()
	if _native.has(key):
		return _native[key]
	if not _libraries_read:
		scan_libraries()
	if _library.has(key):
		return _library[key]
	if _user.is_empty():
		scan_user()
	return _user.get(key, null)

func get_content_roots(id: String) -> Array[String]:
	var key: String = id.strip_edges().to_lower()
	var info: ModuleInfo = get_module(key)
	var roots: Array[String] = []
	var user_content: String = user_root + "/" + key + "/" + content_subdir
	if DirAccess.open(user_content) != null:
		roots.append(user_content)
	if info != null and info.native_path != "":
		var native_content: String = info.native_path + "/" + content_subdir
		# A module of the user, in a folder named by its id, is that same folder.
		if not roots.has(native_content) and DirAccess.open(native_content) != null:
			roots.append(native_content)
	return roots

func get_module_root(id: String) -> String:
	var key: String = id.strip_edges().to_lower()
	var info: ModuleInfo = get_module(key)
	if info != null and info.native_path != "":
		return info.native_path
	return ""

# --- The active module ---

# Activates a module and the modules it requires. The content roots come
# highest priority first, the module before its dependencies, so it overrides
# them. With a dependency missing or in a circle, or no content at all,
# nothing changes and it returns false.
func activate(id: String) -> bool:
	var key: String = _key(id)
	if key == "":
		Log.log(self, "error", "ModuleManager: activate called with an empty id.")
		return false
	var load_order: Array[String] = resolve_load_order(key)
	if load_order.is_empty():
		Log.log(self, "error", "ModuleManager: cannot activate module '" + key + "' — missing or cyclic dependencies.")
		return false
	var content_roots: Array[String] = []
	var module_roots: Array[String] = []
	for i: int in range(load_order.size() - 1, -1, -1):
		content_roots.append_array(get_content_roots(load_order[i]))
		var module_root: String = get_module_root(load_order[i])
		if module_root != "":
			module_roots.append(module_root)
	if content_roots.is_empty():
		Log.log(self, "error", "ModuleManager: no content roots found for module: " + key)
		return false
	_active = key
	module_changed.emit(key, content_roots, module_roots)
	return true

# The active module's id; empty before the first activation.
func active() -> String:
	return _active

# --- The player's broken mods (D29, pf:R25) ---

# The player's mod a path of the content is in: the first entry below
# `<user_root>/<module>/<content>/<kind>/`, a folder or a file, the same rule for
# a module of the player's own and for the player's layer over a module of the
# game. "" when the path is not in the player's layer: the content of the game
# and of the libraries is no mod.
func player_mod_of(path: String) -> String:
	var prefix: String = user_root + "/"
	if not path.begins_with(prefix):
		return ""
	var parts: PackedStringArray = path.substr(prefix.length()).split("/")
	if parts.size() < 4 or parts[1] != content_subdir or parts.has(""):
		return ""
	return prefix + "/".join(parts.slice(0, 4))

# Whether a path is a mod of the player left out: the readers of the content
# skip it.
func is_left_out(path: String) -> bool:
	return _left_out.has(path)

# Leaves out the player's mods, path -> the lines that broke it; false when
# every one was out already. It activates nothing: who asks activates again.
func leave_out(mods: Dictionary) -> bool:
	var more: bool = false
	for path: String in mods:
		if _left_out.has(path):
			continue
		_left_out[path] = (mods[path] as Array).duplicate()
		more = true
	return more

# The player's mods left out, in the order they were: { "path", "reasons" }.
func left_out() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for path: String in _left_out:
		out.append({ "path": path, "reasons": (_left_out[path] as Array).duplicate() })
	return out

# Every mod of the player comes back, for a module chosen anew.
func take_back() -> void:
	_left_out.clear()

# --- Dependency resolution (R3 — module.requires) ---

# Returns the module plus its required dependencies, ordered so each
# dependency comes before the module that needs it. Returns an empty
# array if a required module is missing or a dependency cycle exists.
func resolve_load_order(id: String) -> Array[String]:
	var order: Array[String] = []
	var visiting: Dictionary = {}
	var done: Dictionary = {}
	if not _visit(id.strip_edges().to_lower(), order, visiting, done):
		return []
	return order

func _visit(id: String, order: Array[String], visiting: Dictionary, done: Dictionary) -> bool:
	if id == "":
		push_error("ModuleManager: empty module id in dependency graph.")
		return false
	if done.has(id):
		return true
	if visiting.has(id):
		push_error("ModuleManager: dependency cycle involving module: " + id)
		return false
	var info: ModuleInfo = get_module(id)
	if info == null:
		push_error("ModuleManager: required module not found: " + id)
		return false
	visiting[id] = true
	for dep: String in _requires(id, info):
		if not _visit(dep, order, visiting, done):
			return false
	visiting.erase(id)
	done[id] = true
	order.append(id)
	return true

# What a module asks for: the library's own module first, which it never needs
# to name (D13a), when there is one; then its `requires`.
func _requires(id: String, info: ModuleInfo) -> Array[String]:
	var out: Array[String] = []
	if core != "" and id != core and not info.requires.has(core) and get_module(core) != null:
		out.append(core)
	out.append_array(info.requires)
	return out

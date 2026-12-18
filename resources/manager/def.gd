# DefManager: discovers, loads, and manages game definitions (Def subclasses).
#
# A Def is provided or inferred. A provided Def is a script, one `.gd` each,
# its file name the Def's id, in the game's folder of Defs, `game/defs/`
# (`defs` in d5star.json), with an optional `.json` beside it that it loads
# whole. The library provides none of its own.
#
# Every Thing under a module's `things/` writes its whole chain in its id
# (D9b): the first word is its Def, a native or a Def of the game, then the
# Things it inherits from, then its name, `thing.raquete.esquerda`; the folder
# it sits in does not count. The
# provided Def of that id takes the Thing, and must be a KindDef, the only Def
# that holds Things; with none, the Thing goes to a KindDef inferred for that
# id, which lives while its module is active. A Thing with no way to its Def,
# or of a Def that holds no Things, is an error, with its path: `errors()`.
#
# It keeps each Thing as it was written too, for the catalog, which builds a
# Thing of a list as it builds one of a file of its own: `thing()`.
#
# What a Thing has is one list, `"has": [...]` (D9c, D30): the Things
# the catalog makes and puts inside each instance, a mechanic or any other.
# `mechanics`, `parts` and `kind` are no fields any more: an error, with the
# path, and so is `inside`, the name of before. What it has stays in the
# Thing's data, and joins as lists join.
#
# The chain is the only format (D9b, sw1:R4): a Thing writes no `def` and no
# `ancestor`, and its chain must be the whole one, its parent's chain and its
# name: `Raquete.esquerda` is no id when `raquete` is `Thing.raquete`. The root
# is the def, the root type, written and kept with its capital (D19, D70): a
# native Thing that a lib registers (`natives` in engine.json and d5star.json),
# the parent of the Things written right under it; or a Def of the game,
# provided or inferred, which gives its Things no data (`Flow` in
# `Flow.rally_flow`). A Thing is its whole chain, its qualname (D60): its name
# is unique only among its siblings, so `Groove.polka.light` and
# `Groove.baiao.light` both live, and every table here is kept by the qualname.
# A type is no Thing, so `Ref.interval` and `Musician.musician` are Things. The
# declarations of `Ref` are placed apart (D22, sw1:R11): their names are the
# types they speak of, never a Thing's, so `Ref.hexel` and `Hexel.hexel` both
# live, and the catalog never reads a declaration. The qualnames, with the
# module that wrote each, go to `Content.use`, which finds a Thing by a path.
#
# A provided Def that holds Things, a KindDef, is the table of a root type, and
# takes its name from its file as Python names a class in its module (D70):
# `map_template.gd` is the Def `MapTemplate`. A Def of data keeps the name of
# its file, `rules`: it is no type.
#
# Mesclar (J188): the Things read with one name and one def are the layers of
# one Thing, as Caves of Qud merges a blueprint: each changes only what it
# writes, the operators work on what came before it, and the lists join. A
# patch, a Thing whose id has no dot, only its name and
# what it changes, is a layer of the Thing of its name, so a mod changes one
# number without copying the line; a name that two Things have makes it write
# the whole id, which is a layer too (D60). A key written `__x__` is the
# engine's, never the content's (D60): it stops the boot.
extends D5Manager
class_name DefManager

const ID := "defs"
const GD_EXT := "gd"
const JSON_EXT := "json"

# The keys of a Thing that place it, which no Def receives.
const KEY_ID := "id"
const KEY_DEF := "def"
const KEY_ANCESTOR := "ancestor"
const KEY_ABSTRACT := "abstract"
# The keys of before (D9b, D9c, D30): the id writes the chain, and what a
# Thing has is its `has`.
const GONE: Dictionary = {
	"def": "the id writes the whole chain, <def>.<...>.<name> (D9b)",
	"ancestor": "the id writes the whole chain, <def>.<...>.<name> (D9b)",
	"mechanics": "what a Thing has is its 'has' (D9c)",
	"parts": "what a Thing has is its 'has' (D9c)",
	"inside": "what a Thing has is its 'has' (D30): write 'has'",
	"kind": "a Thing is what its chain says, and a mechanic is a heir of 'Mechanic' (D9c)",
}

func manager_id() -> String: return ID

var defs_root: String = "res://game/defs"
var system_subdir: String = "system"
# Subdirectory inside a module's content_root that holds the Things, at any
# depth. Named `def_things` in the config to avoid colliding with the
# engine-level `"things"` (which points at the legacy Thing autoload base).
var def_things_subdir: String = "things"
# The ids of the native Things, the roots of the chains of the format of J188:
# the library's and each composite's, as the configuration registers them.
var natives: Array[String] = []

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

var _scripts: Dictionary = {}
var _files: Dictionary = {}         # def id -> the name of its file, `MapTemplate` -> `map_template` (D70)
var _defs: Dictionary = {}
var _base_json: Dictionary = {}
var _inferred: Array[String] = []    # the KindDefs inferred for the active modules
var _errors: Array[String] = []      # the Things the last activation could not place
var _error_paths: Array[String] = [] # the file of each of those lines, in the same order (D29)
var _things: Dictionary = {}         # qualname -> the layers of the Thing of its last read, as written (D60)
var _paths: Dictionary = {}          # qualname -> the files that wrote it, every layer (D29)
var _by_name: Dictionary = {}        # while it places: name -> the Things of that name that are no patch
var _ranks: Dictionary = {}          # qualname -> the rank of the content root of its first layer, 0 the active module's
var _modules: Dictionary = {}        # qualname -> the module of that root
## The walk of a folder and the listing of one, the PathManager's `files` and
## `entries`, which the Drive hands at boot (D43): what the walk skips, a mod of
## the player that broke (D29), no Thing of it is read.
var files: Callable = Callable()
## Whether its index of the names is the one every reference is found in
## (D60): the Drive's is; one made apart, a test's, keeps its own.
var publishes: bool = false
var _index: Dictionary = {}
var entries: Callable = Callable()

func _read_json(path: String) -> Dictionary:
	if path == "":
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed as Dictionary if parsed is Dictionary else {}

func scan() -> void:
	_scripts.clear()
	_defs.clear()
	_base_json.clear()
	_inferred.clear()
	_errors.clear()
	_error_paths.clear()
	_things.clear()
	_paths.clear()
	_ranks.clear()
	_modules.clear()
	_scan_defs(defs_root)

# The provided Defs: each script of the folder whose instance is a Def. An
# abstract script is left unbuilt: it is there to be extended.
func _scan_defs(root: String) -> void:
	if root == "":
		return
	if not entries.is_valid():
		_error("", "no listing of a folder: the Drive hands the PathManager's at boot")
		return
	for entry: String in entries.call(root)["files"]:
		if entry.get_extension().to_lower() != GD_EXT:
			continue
		var file: String = entry.get_basename().strip_edges().to_lower()
		if file == "":
			continue
		var script_path: String = root + "/" + entry
		var script: GDScript = load(script_path) as GDScript
		if script == null or script.is_abstract():
			continue
		var instance: Object = script.new()
		if not instance is Def:
			continue
		var def: Def = instance as Def
		var def_id: String = Content.type_of_file(file) if def is KindDef else file
		def.def_id = def_id
		_scripts[def_id] = script
		_files[def_id] = file
		var json_path: String = root + "/" + file + "." + JSON_EXT
		var raw: Dictionary = _read_json(json_path)
		_base_json[def_id] = raw
		if not raw.is_empty():
			def.load_data(raw)
		_defs[def_id] = def

func _reset_def(def_id: String) -> void:
	var script: GDScript = _scripts.get(def_id, null)
	if script == null:
		return
	var instance: Object = script.new()
	if not instance is Def:
		return
	var def: Def = instance as Def
	def.def_id = def_id
	var raw: Dictionary = _base_json.get(def_id, {})
	if not raw.is_empty():
		def.load_data(raw)
	_defs[def_id] = def

func _apply_override(def_id: String, content_roots: Array[String]) -> void:
	for root: String in content_roots:
		var script_path: String = root + "/" + system_subdir + "/" + String(_files.get(def_id, def_id)) + "." + GD_EXT
		if not ResourceLoader.exists(script_path):
			continue
		var script: GDScript = load(script_path) as GDScript
		if script == null:
			continue
		var instance: Object = script.new()
		if not instance is Def:
			continue
		var override_def: Def = instance as Def
		override_def.def_id = def_id
		var base_raw: Dictionary = _base_json.get(def_id, {})
		if not base_raw.is_empty():
			override_def.load_data(base_raw)
		_defs[def_id] = override_def
		break
	var overrides: Array[Dictionary] = []
	for root: String in content_roots:
		var json_path: String = root + "/" + system_subdir + "/" + String(_files.get(def_id, def_id)) + "." + JSON_EXT
		var raw: Dictionary = _read_json(json_path)
		if not raw.is_empty():
			overrides.append(raw)
	overrides.reverse()
	var active_def: Def = _defs.get(def_id, null)
	if active_def == null:
		return
	for raw: Dictionary in overrides:
		active_def.merge_data(raw)

# The module changed: its Things, and its overrides of the provided Defs,
# take the last module's place.
func on_module_changed(_module_id: String, content_roots: Array[String], _module_roots: Array[String]) -> void:
	apply_module_overrides(content_roots)

# Content roots come highest priority first: the active module, then the
# modules it requires.
func apply_module_overrides(content_roots: Array[String]) -> void:
	for def_id: String in _inferred:
		_defs.erase(def_id)
	_inferred.clear()
	_errors.clear()
	_error_paths.clear()
	_things.clear()
	_paths.clear()
	_ranks.clear()
	_modules.clear()
	for def_id: String in _scripts.keys():
		_reset_def(def_id)
	for def_id: String in _scripts.keys():
		_apply_override(def_id, content_roots)
	_place(_read_things(content_roots))

# What the last activation could not place, one line each, with its path.
func errors() -> Array[String]:
	return _errors.duplicate()

# The file of each line of `errors()`, in the same order: where the Drive
# looks for the mod of the player that broke (D29).
func error_paths() -> Array[String]:
	return _error_paths.duplicate()

# The files that wrote a Thing, by its name or its id, every layer, in the
# order read: a declaration of `Ref` too. Empty when none did.
func paths_of(thing_id: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(_paths.get(_found(thing_id), []))
	return out

# The qualname a reference finds (D60), or the reference as it is kept when it
# finds none: a declaration of `Ref`, a native.
func _found(ref: String) -> String:
	var key: String = ref.strip_edges()
	if _things.has(key):
		return key
	var q: String = Content.resolve(ref, "", _index)
	return q if q != "" else key

# A Thing of the active modules as its layers write it, with the keys that
# place it: the Thing of the last read of its id, which is the module's of
# highest priority, so the catalog builds a Thing of a list as it builds one of
# a file of its own, with each later layer's keys over the first's (Mesclar,
# J188). A Thing of the format of J188 comes by its name or by its whole id,
# with its id split in its name and its ancestor, the parent. A copy, empty
# when no module has the id.
func thing(thing_id: String) -> Dictionary:
	var written: Array[Dictionary] = layers(thing_id)
	if written.is_empty():
		return {}
	var out: Dictionary = written[0]
	for i: int in range(1, written.size()):
		out = Content.merge(out, written[i]) as Dictionary
	return out

# The layers of that Thing, each as it was written, the lowest priority first
# (Mesclar, J188): the catalog merges each over the one before, over what the
# Thing inherits. Copies; empty when no module has the id.
## The qualname of each Thing the active modules write, a template too, sorted:
## what the catalog compiles at the boot (D28, D60).
func thing_names() -> Array[String]:
	var out: Array[String] = []
	out.assign(_things.keys())
	out.sort()
	return out

func layers(thing_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var key: String = thing_id.strip_edges()
	if Refs.declares(key):
		return out    # a declaration is no Thing of the catalog (D22)
	var written: Variant = _things.get(_found(key), null)
	if not written is Array:
		return out
	for layer: Dictionary in (written as Array):
		out.append(layer.duplicate(true))
	return out

# ─── Reading the Things ───────────────────────────────────────────

# Every Thing of the active modules, lowest priority first, so a Thing of the
# active module takes the place of its dependency's Thing of the same id, and
# a new one goes to the end. Inside a module the walk is the same on every
# machine: files before folders, both sorted, at any depth. One file holds
# one Thing (an object, its id the file name when it names none) or many (a
# list). Each Thing comes as { "thing": Dictionary, "path": String }.
func _read_things(content_roots: Array[String]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not files.is_valid():
		_error("", "no walk of a folder: the Drive hands the PathManager's at boot")
		return found
	for i: int in range(content_roots.size() - 1, -1, -1):
		var from: int = found.size()
		for path: String in files.call(content_roots[i] + "/" + def_things_subdir, JSON_EXT):
			_read_file(path, found)
		for at: int in range(from, found.size()):
			found[at]["rank"] = i
			found[at]["module"] = content_roots[i].get_base_dir().get_file()
	return found

func _read_file(path: String, found: Array[Dictionary]) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		_error(path, "could not be opened")
		return
	var json: JSON = JSON.new()
	if json.parse(file.get_as_text()) != OK:
		_error(path, "not JSON, line %d: %s" % [json.get_error_line(), json.get_error_message()])
		return
	var parsed: Variant = json.data
	if parsed is Dictionary:
		_take(parsed as Dictionary, path, path.get_file().get_basename(), found)
	elif parsed is Array:
		for entry: Variant in (parsed as Array):
			if entry is Dictionary:
				_take(entry as Dictionary, path, "", found)
			else:
				_error(path, "an entry of the list is not an object")
	else:
		_error(path, "not an object nor a list of objects")

func _take(raw: Dictionary, path: String, fallback_id: String, found: Array[Dictionary]) -> void:
	if String(raw.get(KEY_ID, "")).strip_edges() == "":
		if fallback_id == "":
			_error(path, "a Thing without an id")
			return
		raw[KEY_ID] = fallback_id
	var entry: Dictionary = { "thing": raw, "path": path }
	var raw_id: String = String(raw[KEY_ID]).strip_edges()
	if raw_id.contains(Content.ID_DOT) and not Content.is_absolute(raw_id):
		_error(path, "'%s' writes no type: the first word of an id is its type, in CamelCase: write '%s' (D19)" % [
			raw_id, Content.with_capital(raw_id)])
		return
	var capital: String = Content.capital_inside(raw_id)
	if capital != "":
		_error(path, "'%s' writes '%s' with a capital: only the root type has one (D70): write '%s'" % [
			raw_id, capital, raw_id.substr(0, raw_id.find(Content.ID_DOT)) + raw_id.substr(raw_id.find(Content.ID_DOT)).to_lower()])
		return
	var written: String = raw_id
	for key: String in GONE:
		if raw.has(key):
			_error(path, "'%s' writes '%s': %s" % [written, key, GONE[key]])
			return
	for key: Variant in raw:
		if String(key).begins_with("__") and String(key).ends_with("__"):
			_error(path, "'%s' writes '%s': a name written __x__ is the engine's, which writes it; content never does (D60)" % [written, key])
			return
	if written.contains(Content.ID_DOT) and not _split_id(entry, written):
		return
	found.append(entry)

# A Thing writes its chain in its id, `<def>.<...>.<name>`, and no kind: the
# entry takes its name, its parent, the word before it, and the chain. False,
# after saying why, when the id is not so.
func _split_id(entry: Dictionary, written: String) -> bool:
	var chain: PackedStringArray = written.split(Content.ID_DOT)
	if chain.has(""):
		_error(entry["path"], "'%s' is no id: an id is <Type>.<...>.<name>, with no empty word" % _label(entry))
		return false
	var parent: String = chain[chain.size() - 2]
	var own_name: String = chain[chain.size() - 1]
	# A name is never a native's: `mechanic` and the root type `Mechanic` live
	# apart by their capital (D70).
	entry["name"] = own_name
	entry["parent"] = Content.ID_DOT.join(chain.slice(0, chain.size() - 1))    # the parent's qualname (D60)
	entry["q"] = written
	entry["chain"] = chain
	return true

# Whether the chain an entry writes is the whole one: its parent's chain and
# its name, or, right under its root, a root that is no Thing (a native, or a
# Def). Says why, with the path, when it is not.
func _whole_chain(entry: Dictionary, by_id: Dictionary) -> bool:
	var chain: PackedStringArray = entry["chain"]
	var parent: String = entry["parent"]
	var label: String = _label(entry)
	if chain.size() == 2:
		return _a_type(entry)    # the first word is the type, never a Thing (D19)
	if by_id.has(parent):
		return true
	var word: String = chain[chain.size() - 2]
	var named: Array = _by_name.get(word, [])
	if named.size() == 1 and (named[0] as Dictionary).has("chain"):
		var expected: PackedStringArray = (named[0]["chain"] as PackedStringArray).duplicate()
		expected.append(String(entry["name"]))
		_error(entry["path"], "'%s' is not the whole chain: write '%s'" % [label, Content.ID_DOT.join(expected)])
	else:
		_error(entry["path"], "'%s' names '%s' in its chain, and no Thing is '%s'" % [label, word, parent])
	return false

# Whether the type an entry writes right under it is no Thing of another type:
# `Birth.twins` when `birth` is `Mechanic.birth` is a chain cut short, said with
# the chain to write. A declaration of `Ref` has the name of the type it speaks
# of, and a Thing may have the name of its own type, `Musician.musician` (D19).
func _a_type(entry: Dictionary) -> bool:
	var parent: String = entry["parent"]
	if natives.has(parent):
		return true
	for other: Dictionary in _by_name.get(parent.to_snake_case(), []):
		var chain: Variant = other.get("chain", null)
		if not chain is PackedStringArray:
			continue
		if (chain as PackedStringArray)[0] == parent:
			continue
		var whole: PackedStringArray = (chain as PackedStringArray).duplicate()
		whole.append(String(entry["name"]))
		_error(entry["path"], "'%s' writes the type '%s', which is the Thing '%s': write '%s'" % [
			_label(entry), parent, _label(other), Content.ID_DOT.join(whole)])
		return false
	return true

# ─── Placing them ─────────────────────────────────────────────────

# Each Thing to the KindDef it names, in the order read: the one a script
# provides, or one inferred for that id. The Things read with one name and one
# def are the layers of one Thing (Mesclar, J188), placed once, where its first
# layer was read. A template, `abstract`, only gives itself to the Things that
# name it as their ancestor. A Thing of a Def that holds no Things, such as one
# that loads its JSON whole, template or not, goes nowhere, after saying so.
# The declarations of `Ref` are placed apart, their names never a Thing's, and
# only the Things go to the catalog (D22).
func _place(read: Array[Dictionary]) -> void:
	_target_patches(read)
	for entry: Dictionary in read:
		var paths: Array = _paths.get(_name(entry), [])
		if not paths.has(entry["path"]):
			paths.append(entry["path"])
		_paths[_name(entry)] = paths
	var things: Array[Dictionary] = []
	var declarations: Array[Dictionary] = []
	for entry: Dictionary in read:
		if entry.has("chain") and (entry["chain"] as PackedStringArray)[0] == Refs.DEF:
			declarations.append(entry)
		else:
			things.append(entry)
	var placed: int = _place_apart(things, true) + _place_apart(declarations, false)
	_by_name = {}
	_know()
	if not read.is_empty():
		print("[DefManager] %d of %d Things placed; %d Defs, %d of them inferred; %d errors" % [
			placed, read.size(), _defs.size(), _inferred.size(), _errors.size()])

# Each patch to the Thing its name finds (D60): the qualname of the only Thing
# of that name, or, of several, the one its scope finds; said when none does.
func _target_patches(read: Array[Dictionary]) -> void:
	var ranks: Dictionary = {}
	for entry: Dictionary in read:
		if entry.has("q") and (entry["chain"] as PackedStringArray)[0] != Refs.DEF and not ranks.has(entry["q"]):
			ranks[entry["q"]] = int(entry.get("rank", 0))
	var index: Dictionary = Content.index_of(ranks)
	for entry: Dictionary in read:
		if not _is_patch(entry):
			continue
		var ref: String = String(entry["thing"][KEY_ID]).strip_edges()
		var q: String = Content.resolve(ref, "", index)
		if q != "":
			entry["target"] = q
			continue
		var found: Array[String] = Content.candidates(ref, index)
		if found.size() > 1:
			entry["ambiguous"] = true
			_error(entry["path"], "'%s' is a patch of %s: write the whole id of the one it changes (D60)" % [
				_label(entry), " or ".join(found.map(func(q2: String) -> String: return "'%s'" % q2))])

# The index of the names, for `Content.resolve` (D60): each Thing placed, with
# the rank and the module of the content root its first layer came from.
func _know() -> void:
	var ranks: Dictionary = {}
	var modules: Dictionary = {}
	for q: String in _things:
		ranks[q] = int(_ranks.get(q, 0))
		modules[q] = String(_modules.get(q, ""))
	_index = Content.index_of(ranks, modules)
	if publishes:
		Content.use(_index)

# Places the Things of one namespace, `read`, and says how many: the catalog
# reads them when `catalogued`. Their qualnames are unique among them (D60).
func _place_apart(read: Array[Dictionary], catalogued: bool) -> int:
	var found: Array[Dictionary] = []
	for entry: Dictionary in read:
		if not entry.get("ambiguous", false):
			found.append(entry)
	var by_id: Dictionary = {}    # qualname -> its Things that are no patch, in the order read
	_by_name = {}                 # name -> its Things that are no patch, in the order read
	for entry: Dictionary in found:
		if _is_patch(entry):
			continue
		var id: String = _name(entry)
		if not by_id.has(id):
			by_id[id] = []
		(by_id[id] as Array).append(entry)
		var own: String = String(entry.get("name", id))
		if not _by_name.has(own):
			_by_name[own] = []
		(_by_name[own] as Array).append(entry)
	var index: Dictionary = {}    # name -> def -> its Thing, with its layers
	var placed: int = 0
	for thing_of: Dictionary in _layered(found, by_id, index, catalogued):
		var first: Dictionary = thing_of["layers"][0]
		var def_id: String = thing_of["def"]
		var def: Def = _defs.get(def_id, null)
		if def != null and not def is KindDef:
			_error(first["path"], "'%s' takes from its chain the def '%s', which holds no Things" % [_label(first), def_id])
			continue
		if _abstract(thing_of):
			continue
		var data: Variant = _data_of(thing_of, index, [])
		if data == null:
			continue
		var kind: KindDef = def as KindDef
		if kind == null:
			kind = KindDef.new()
			kind.def_id = def_id
			_defs[def_id] = kind
			_inferred.append(def_id)
		var thing: Dictionary = { KEY_ID: _name(first) }
		thing.merge(data as Dictionary)
		kind.add_thing(thing)
		placed += 1
	return placed

# The Things of the active modules, each with its layers (Mesclar, J188): the
# Things read with one name and one def, in the order read. A patch is a layer
# of the Thing of its name, in the one def that has it; one whose name has no
# Thing, or a Thing of two defs, is an error. Each Thing comes once, in the
# order of its first layer, and the catalog reads the layers of the Thing of
# the last read of each name, when they are `catalogued`.
func _layered(found: Array[Dictionary], by_id: Dictionary, index: Dictionary, catalogued: bool) -> Array[Dictionary]:
	var defs_of: Dictionary = {}    # name -> the defs of its Things, in the order read
	for entry: Dictionary in found:
		if _is_patch(entry):
			continue
		var def_id: String = _def_of(entry, by_id, [])
		var own_name: String = _name(entry)
		var defs: PackedStringArray = defs_of.get(own_name, PackedStringArray())
		if def_id != "" and not defs.has(def_id):
			defs.append(def_id)
		defs_of[own_name] = defs    # a packed array is a value: put it back
	var things: Array[Dictionary] = []
	var latest: Dictionary = {}    # name -> the Thing of its last read
	for entry: Dictionary in found:
		var own_name: String = _name(entry)
		var def_id: String = String(entry.get("def", ""))
		if _is_patch(entry):
			var defs: PackedStringArray = defs_of.get(own_name, PackedStringArray())
			if defs.size() == 1:
				def_id = defs[0]
			elif defs.is_empty():
				_error(entry["path"], "'%s' names no def, and has no ancestor to take one from" % _label(entry))
			else:
				_error(entry["path"], "'%s' names no def, and '%s' is a Thing of %s: say its def" % [
					_label(entry), own_name, " and ".join(defs)])
		if def_id == "":
			continue    # said why already: no Thing of the catalog (D60)
		if not index.has(own_name):
			index[own_name] = {}
		if not (index[own_name] as Dictionary).has(def_id):
			var made: Dictionary = { "name": own_name, "def": def_id, "layers": [] }
			index[own_name][def_id] = made
			things.append(made)
		var thing_of: Dictionary = index[own_name][def_id]
		(thing_of["layers"] as Array).append(entry)
		latest[own_name] = thing_of
	if not catalogued:
		return things
	for own_name: String in latest:
		var written: Array[Dictionary] = []
		for layer: Dictionary in latest[own_name]["layers"]:
			written.append(_as_written(layer))
		_things[own_name] = written
		var first: Dictionary = latest[own_name]["layers"][0]
		_ranks[own_name] = int(first.get("rank", 0))
		_modules[own_name] = String(first.get("module", ""))
	return things

# A patch: a Thing that writes no def, no ancestor nor parent, only its name and
# what it changes, a layer of the Thing of its name (Mesclar, J188).
func _is_patch(entry: Dictionary) -> bool:
	return not entry.has("parent")

# A layer's own data, without the keys that place it.
func _own(entry: Dictionary) -> Dictionary:
	var own: Dictionary = {}
	for key: Variant in entry["thing"]:
		if not [KEY_ID, KEY_DEF, KEY_ANCESTOR, KEY_ABSTRACT].has(key):
			own[key] = entry["thing"][key]
	return own

# Whether a Thing is a template: the last of its layers that says.
func _abstract(thing_of: Dictionary) -> bool:
	var out: bool = false
	for layer: Dictionary in thing_of["layers"]:
		if (layer["thing"] as Dictionary).has(KEY_ABSTRACT):
			out = bool(layer["thing"][KEY_ABSTRACT])
	return out

# The layer that says what a Thing inherits from: the last that names an
# ancestor or a parent, or its first.
func _naming(thing_of: Dictionary) -> Dictionary:
	var out: Dictionary = thing_of["layers"][0]
	for layer: Dictionary in thing_of["layers"]:
		if _ancestor(layer) != "":
			out = layer
	return out

# The Thing of an entry, as every table here keeps it (D60): its qualname, or,
# for a patch, the qualname of the Thing it changes, else its name.
func _name(entry: Dictionary) -> String:
	if entry.has("q"):
		return String(entry["q"])
	return String(entry["target"]) if entry.has("target") else String(entry["thing"][KEY_ID]).strip_edges()

# The id of an entry as it was written, for what the boot says.
func _label(entry: Dictionary) -> String:
	return String(entry["thing"][KEY_ID]).strip_edges()

# The Thing an entry inherits from: its ancestor, or the parent in an id of the
# format of J188; "" when none.
func _ancestor(entry: Dictionary) -> String:
	if entry.has("parent"):
		return String(entry["parent"])
	return String(entry["thing"].get(KEY_ANCESTOR, "")).strip_edges()

# How the boot names what an entry inherits from.
func _ancestor_word(entry: Dictionary) -> String:
	return "the parent" if entry.has("parent") else "the ancestor"

# A Thing as the catalog reads it, as it was written: one of the format of J188
# with its id split in its name and its ancestor, the parent.
func _as_written(entry: Dictionary) -> Dictionary:
	if not entry.has("parent"):
		return entry["thing"]
	var out: Dictionary = { KEY_ID: entry["q"] }
	if not entry.get("def_root", false):
		out[KEY_ANCESTOR] = entry["parent"]
	for key: Variant in entry["thing"]:
		if key != KEY_ID:
			out[key] = entry["thing"][key]
	return out

# The id of the Def a Thing names, in itself or up its ancestors; "" when
# there is none, after saying why. A native at the root of the chain is the
# def (J188). Each Thing is worked out once.
func _def_of(entry: Dictionary, by_id: Dictionary, chain: Array) -> String:
	if entry.has("def"):
		return String(entry["def"])
	if entry.has("chain") and not _whole_chain(entry, by_id):
		entry["def"] = ""
		return ""
	var id: String = _name(entry)
	var label: String = _label(entry)
	var ancestor: String = _ancestor(entry)
	var def_id: String = ""
	if ancestor == "":
		_error(entry["path"], "'%s' names no def, and has no ancestor to take one from" % label)
	elif natives.has(ancestor):
		def_id = ancestor
	elif entry.has("chain") and ((entry["chain"] as PackedStringArray).size() == 2 or not by_id.has(ancestor)):
		def_id = ancestor    # the root is a Def of the game, and gives no data; a Thing may share its name (D19)
		entry["def_root"] = true
	elif chain.has(id):
		_error(entry["path"], "'%s' is its own ancestor: %s" % [label, " -> ".join(chain + [id])])
	else:
		var defs: Array[String] = []
		for other: Dictionary in by_id.get(ancestor, []):
			var other_def: String = _def_of(other, by_id, chain + [id])
			if other_def != "" and not defs.has(other_def):
				defs.append(other_def)
		if entry.has("def"):
			return String(entry["def"])    # a circle back to this Thing, said where it closed
		var word: String = _ancestor_word(entry)
		if not by_id.has(ancestor):
			_error(entry["path"], "'%s' names %s '%s', and no Thing is '%s'" % [label, word, ancestor, ancestor])
		elif defs.size() > 1 and entry.has("parent"):
			_error(entry["path"], "'%s' names the parent '%s', a Thing of %s: name a parent of one def" % [
				label, ancestor, " and ".join(defs)])
		elif defs.size() > 1:
			_error(entry["path"], "'%s' names the ancestor '%s', a Thing of %s: say its def" % [label, ancestor, " and ".join(defs)])
		elif defs.is_empty():
			_error(entry["path"], "'%s' names %s '%s', which has no def" % [label, word, ancestor])
		else:
			def_id = defs[0]
	entry["def"] = def_id
	return def_id

# A Thing's data, without the keys that place it: its first layer's own data,
# merged over its ancestor's as D5Star merges Things, the ancestor being the
# Thing of that name in the same Def, and each later layer's merged over it in
# the order read (Mesclar, J188); a native has no data to give. null when the
# ancestor is not there, after saying why. Each Thing is worked out once.
func _data_of(thing_of: Dictionary, index: Dictionary, chain: Array) -> Variant:
	if thing_of.has("data"):
		return thing_of["data"]
	var layers_of: Array = thing_of["layers"]
	var own_name: String = thing_of["name"]
	var def_id: String = thing_of["def"]
	var named: Dictionary = _naming(thing_of)
	var ancestor: String = _ancestor(named)
	var data: Variant = _own(layers_of[0])
	if ancestor != "" and not natives.has(ancestor) and not named.get("def_root", false):
		data = null
		var base: Dictionary = (index.get(ancestor, {}) as Dictionary).get(def_id, {})
		if chain.has(own_name):
			_error(named["path"], "'%s' is its own ancestor: %s" % [_label(named), " -> ".join(chain + [own_name])])
		elif base.is_empty():
			_error(named["path"], "'%s' names %s '%s', which is no Thing of the def '%s'" % [
				_label(named), _ancestor_word(named), ancestor, def_id])
		else:
			var inherited: Variant = _data_of(base, index, chain + [own_name])
			if inherited != null:
				data = Content.merge(inherited, _own(layers_of[0]))
	if data != null:
		for i: int in range(1, layers_of.size()):
			data = Content.merge(data, _own(layers_of[i]))
	thing_of["data"] = data
	return data

func _error(path: String, message: String) -> void:
	var line: String = "%s: %s" % [path, message]
	_errors.append(line)
	_error_paths.append(path)
	push_error("[DefManager] " + line)

func get_def(def_id: String) -> Def:
	var id: String = def_id.strip_edges()
	var def: Def = _defs.get(id, null)
	if def == null and _defs.get(Content.type_of_file(id), null) is KindDef and id != Content.type_of_file(id):
		push_warning("[DefManager] no Def is '%s': the table of a root type has its capital, ask for '%s' (D70)" % [id, Content.type_of_file(id)])
	return def

func list_ids() -> Array[String]:
	var ids: Array[String] = []
	for k: String in _defs.keys():
		ids.append(k)
	return ids

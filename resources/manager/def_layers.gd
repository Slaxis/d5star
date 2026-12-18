# DefLayers: how the layers join (D66). It takes what the DefReader read and fills a DefDatabase, and touches no
# disk: a provided Def, its JSON, then the overrides of the active modules over it; each Thing to the KindDef its
# chain names, with its layers and what it inherits merged. What it refuses is one line of `errors`, with its path.
#
# The root of a chain is the def, the root type (D19, D70): a native Thing that a lib registers (`natives` in
# engine.json and d5star.json), the parent of the Things written right under it; or a Def of the game, provided or
# inferred, which gives its Things no data (`Flow` in `Flow.rally_flow`). A provided Def that holds Things, a KindDef,
# is the table of a root type and takes its name from its file (`map_template.gd` is `MapTemplate`); a Def of data
# keeps the name of its file, `rules`. A Thing with no way to its Def, or of a Def that holds no Things, is an error.
# The chain must be the whole one, its parent's chain and its name (D9b, sw1:R4). A Thing is its whole chain, its
# qualname (D60): its name is unique only among its siblings, so `Groove.polka.light` and `Groove.baiao.light` both
# live. The declarations of `Ref` are placed apart (D22, sw1:R11): their names are the types they speak of.
#
# Mesclar (J188): the Things read with one name and one def are the layers of one Thing, as Caves of Qud merges a
# blueprint: each changes only what it writes, the operators work on what came before it, and the lists join. A
# patch, a Thing whose id has no dot, is a layer of the Thing its name finds, so a mod changes one number without
# copying the line; a name two Things have makes it write the whole id (D60).
#
# In Python it is the MRO and the merging of the `__dict__` of the bases.
class_name DefLayers
extends RefCounted

const KEY_ID := DefReader.KEY_ID
const KEY_DEF := DefReader.KEY_DEF
const KEY_ANCESTOR := DefReader.KEY_ANCESTOR
const KEY_ABSTRACT := DefReader.KEY_ABSTRACT

## The ids of the native Things, the roots of the chains, as the configuration registers them.
var natives: Array[String] = []
## What the placing refused, one line each, and the file of each line, in the same order (D29).
var errors: Array[String] = []
var error_paths: Array[String] = []

var _db: DefDatabase = null
var _by_name: Dictionary = {}    # while it places: name -> the Things of that name that are no patch
var _ranks: Dictionary = {}      # qualname -> the rank of the content root of its first layer, 0 the active module's
var _modules: Dictionary = {}    # qualname -> the module of that root

func _init(given_natives: Array[String] = []) -> void:
	natives = given_natives

# ─── The Defs ─────────────────────────────────────────────────────

## The Def a script makes, named by its file, with its JSON loaded; null when the script makes no Def.
static func provide(script: GDScript, file: String, raw: Dictionary) -> Def:
	var instance: Object = script.new()
	if not instance is Def:
		return null
	var def: Def = instance as Def
	def.def_id = Id.type_of_file(file) if def is KindDef else file
	if not raw.is_empty():
		def.load_data(raw)
	return def

## The Def of a provided id for the active modules: the first override script that makes a Def, else its own script,
## with its JSON loaded, then each override JSON merged over it, the lowest priority first. null when neither makes
## one.
static func layered_def(def_id: String, script: GDScript, raw: Dictionary, overrides: Array[GDScript], over: Array[Dictionary]) -> Def:
	var def: Def = null
	for candidate: GDScript in overrides + [script]:
		var instance: Object = candidate.new()
		if instance is Def:
			def = instance as Def
			break
	if def == null:
		return null
	def.def_id = def_id
	if not raw.is_empty():
		def.load_data(raw)
	for layer: Dictionary in over:
		def.merge_data(layer)
	return def

# ─── The Things ───────────────────────────────────────────────────

## Places what was read in a database, in the order read, and says how many Things it placed. Each Thing goes to
## the KindDef it names: the one the database already has, or one inferred for that id. The Things read with one
## name and one def are the layers of one Thing (Mesclar, J188), placed once, where its first layer was read. A
## template, `abstract`, only gives itself to the Things that name it as their ancestor. A Thing of a Def that holds
## no Things goes nowhere, after saying so. The declarations of `Ref` are placed apart, and only the Things go to the
## catalog (D22). Then the database learns the names (D65).
func place(read: Array[Dictionary], db: DefDatabase) -> int:
	_db = db
	_ranks = {}
	_modules = {}
	_target_patches(read)
	for entry: Dictionary in read:
		var paths: Array = db.paths.get(_name(entry), [])
		if not paths.has(entry["path"]):
			paths.append(entry["path"])
		db.paths[_name(entry)] = paths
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
	_db = null
	return placed

# Each patch to the Thing its name finds (D60): the qualname of the only Thing of that name, or, of several, the one
# its scope finds; said when none does.
func _target_patches(read: Array[Dictionary]) -> void:
	var ranks: Dictionary = {}
	for entry: Dictionary in read:
		if entry.has("q") and (entry["chain"] as PackedStringArray)[0] != Refs.DEF and not ranks.has(entry["q"]):
			ranks[entry["q"]] = int(entry.get("rank", 0))
	var index := Names.new(ranks)
	for entry: Dictionary in read:
		if not _is_patch(entry):
			continue
		var ref: String = String(entry["thing"][KEY_ID]).strip_edges()
		var q: String = index.resolve(ref)
		if q != "":
			entry["target"] = q
			continue
		var found: Array[String] = index.candidates(ref)
		if found.size() > 1:
			entry["ambiguous"] = true
			_error(entry["path"], "'%s' is a patch of %s: write the whole id of the one it changes (D60)" % [
				_label(entry), " or ".join(found.map(func(q2: String) -> String: return "'%s'" % q2))])

# The index of the names (D60, D65): each Thing placed, with the rank and the module of the content root its first
# layer came from.
func _know() -> void:
	var ranks: Dictionary = {}
	var modules: Dictionary = {}
	for q: String in _db.things:
		ranks[q] = int(_ranks.get(q, 0))
		modules[q] = String(_modules.get(q, ""))
	_db.names = Names.new(ranks, modules)

# Places the Things of one namespace, `read`, and says how many: the catalog reads them when `catalogued`. Their
# qualnames are unique among them (D60).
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
		var def: Def = _db.defs.get(def_id, null)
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
			_db.defs[def_id] = kind
			_db.inferred.append(def_id)
		var thing: Dictionary = { KEY_ID: _name(first) }
		thing.merge(data as Dictionary)
		kind.add_thing(thing)
		placed += 1
	return placed

# The Things of one namespace, each with its layers (Mesclar, J188): the Things read with one name and one def, in
# the order read. A patch is a layer of the Thing of its name, in the one def that has it; one whose name has no
# Thing, or a Thing of two defs, is an error. Each Thing comes once, in the order of its first layer, and the
# database keeps the layers of the Thing of the last read of each name, when they are `catalogued`.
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
		_db.things[own_name] = written
		var first: Dictionary = latest[own_name]["layers"][0]
		_ranks[own_name] = int(first.get("rank", 0))
		_modules[own_name] = String(first.get("module", ""))
	return things

# Whether the chain an entry writes is the whole one: its parent's chain and its name, or, right under its root, a
# root that is no Thing (a native, or a Def). Says why, with the path, when it is not.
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
		_error(entry["path"], "'%s' is not the whole chain: write '%s'" % [label, Id.DOT.join(expected)])
	else:
		_error(entry["path"], "'%s' names '%s' in its chain, and no Thing is '%s'" % [label, word, parent])
	return false

# Whether the type an entry writes right under it is no Thing of another type: `Birth.twins` when `birth` is
# `Mechanic.birth` is a chain cut short, said with the chain to write. A declaration of `Ref` has the name of the type
# it speaks of, and a Thing may have the name of its own type, `Musician.musician` (D19).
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
			_label(entry), parent, _label(other), Id.DOT.join(whole)])
		return false
	return true

# A patch: a Thing that writes no def, no ancestor nor parent, only its name and what it changes, a layer of the Thing
# of its name (Mesclar, J188).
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

# The layer that says what a Thing inherits from: the last that names an ancestor or a parent, or its first.
func _naming(thing_of: Dictionary) -> Dictionary:
	var out: Dictionary = thing_of["layers"][0]
	for layer: Dictionary in thing_of["layers"]:
		if _ancestor(layer) != "":
			out = layer
	return out

# The Thing of an entry, as every table keeps it (D60): its qualname, or, for a patch, the qualname of the Thing it
# changes, else its name.
func _name(entry: Dictionary) -> String:
	if entry.has("q"):
		return String(entry["q"])
	return String(entry["target"]) if entry.has("target") else String(entry["thing"][KEY_ID]).strip_edges()

# The id of an entry as it was written, for what the boot says.
func _label(entry: Dictionary) -> String:
	return String(entry["thing"][KEY_ID]).strip_edges()

# The Thing an entry inherits from: its ancestor, or the parent in an id of the format of J188; "" when none.
func _ancestor(entry: Dictionary) -> String:
	if entry.has("parent"):
		return String(entry["parent"])
	return String(entry["thing"].get(KEY_ANCESTOR, "")).strip_edges()

# How the boot names what an entry inherits from.
func _ancestor_word(entry: Dictionary) -> String:
	return "the parent" if entry.has("parent") else "the ancestor"

# A Thing as the catalog reads it, as it was written: one of the format of J188 with its id split in its name and
# its ancestor, the parent.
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

# The id of the Def a Thing names, in itself or up its ancestors; "" when there is none, after saying why. A native
# at the root of the chain is the def (J188). Each Thing is worked out once.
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

# A Thing's data, without the keys that place it: its first layer's own data, merged over its ancestor's as D5Star
# merges Things, the ancestor being the Thing of that name in the same Def, and each later layer's merged over it in
# the order read (Mesclar, J188); a native has no data to give. null when the ancestor is not there, after saying
# why. Each Thing is worked out once.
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
				data = Merge.merge(inherited, _own(layers_of[0]))
	if data != null:
		for i: int in range(1, layers_of.size()):
			data = Merge.merge(data, _own(layers_of[i]))
	thing_of["data"] = data
	return data

func _error(path: String, message: String) -> void:
	var line: String = "%s: %s" % [path, message]
	errors.append(line)
	error_paths.append(path)
	push_error("[DefLayers] " + line)

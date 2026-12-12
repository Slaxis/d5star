# ThingCatalog — loads ThingTypes from JSON, resolves the
# `ancestor` chain via the Species merge, caches prototypes, and
# clones fresh instances on demand.
#
# A Thing whose id says its parent, `<parent>.<name>` (J188), comes from
# DefManager with its id split in its name and its ancestor, and is found
# by either; what it has, a mechanic or any Thing, is its `has`
# (D9c, D30). A Thing a mod changes comes in layers, the lowest priority first,
# and each merges over the one before, over what the Thing inherits
# (Mesclar, J188). What is inside merges by id (J204): each goes in once, a
# writing changes the fields the Thing gives one, and `{"-": [...]}` takes
# one out (`ThingType.plug`).
#
# Instances are pure RefCounted Things, a Mechanic among them, never Nodes —
# materialising in the scene tree is an upstream concern.
extends Resource
class_name ThingCatalog

const KEY_ID := "id"
const KEY_DEF := "def"
const KEY_ANCESTOR := "ancestor"
const KEY_HAS := "has"
const KEY_IS := "is"
const KEY_ABSTRACT := "abstract"

var _assembler: ThingAssembler = null
## Who names each Thing the catalog makes, before its mechanics plug in, so
## its channel opens by its proper name (D6): God's, `namer.call(thing)`.
var namer: Callable = Callable()
var _types: Dictionary = {}
var _resolved: Dictionary = {}
var _prototypes: Dictionary = {}
var _runtime_specs: Dictionary = {}
# The lineages worked out, by the native they must reach ("" for any), then by
# the id asked (J189).
var _lineages: Dictionary = {}
# The definitions of the events of the content, by name, built once (J189);
# null for a name that defines none.
var _definitions: Dictionary = {}

func _init() -> void:
	_assembler = ThingAssembler.new()

func set_assembler(assembler: ThingAssembler) -> void:
	if assembler != null:
		_assembler = assembler

# R4 — clears every cached type and prototype. Called on a module switch
# so entities from one module never leak into the next.
func reset() -> void:
	_types.clear()
	_resolved.clear()
	_prototypes.clear()
	_runtime_specs.clear()
	_forget_chains()

# What was worked out from the types, which a type registered at runtime may change.
func _forget_chains() -> void:
	_lineages.clear()
	_definitions.clear()

func _is_thing_payload(raw: Dictionary) -> bool:
	if not raw.has(KEY_ID):
		return false
	return raw.size() > 1

func _merge_data(base: Dictionary, extra: Dictionary) -> Dictionary:
	return Species.merge_fields(base, extra)

# The script a Thing is born from: the `<id>.gd` of the content of the active
# modules, a mod's before the game's.
func _script(script_id: String) -> Script:
	return Drive.script_by_id(script_id)

func _has_script(script_id: String) -> bool:
	if script_id == "":
		return false
	return _script(script_id) != null

# Resolves which Script the instance should `script.new()` from.
# Order (J188): its own script → its ancestor's, the script of the type it
# inherits from, or the ancestor itself when it is only a script, a native
# among them → the native `thing`.
#
# Its own script: the `<id>.gd` of the content of the active modules
# (`Drive.script_by_id`), the model of Caves of Qud — a Thing with
# `"id": "lamp"` is born from the `lamp.gd` its module brings, a script
# that extends Thing, and a mod's `lamp.gd` takes the place of the game's.
# A heir with no script of its own is born from its ancestor's.
func _resolve_script_id(base: ThingType, parent: ThingType) -> String:
	if base == null:
		return ""
	if _has_script(base.type_id):
		return base.type_id
	if parent != null and parent.script_id != "":
		return parent.script_id
	if base.ancestor != "" and _has_script(base.ancestor):
		return base.ancestor
	var base_name: String = "thing"
	if _has_script(base_name):
		return base_name
	Log.log(self, "error", "ThingCatalog: base script '%s' not found." % base_name)
	return ""

func _parse_type(raw: Dictionary) -> ThingType:
	var type: ThingType = ThingType.new()
	type.type_id = String(raw.get(KEY_ID, "")).strip_edges().to_lower()
	type.ancestor = String(raw.get(KEY_ANCESTOR, "")).strip_edges().to_lower()
	type.is_abstract = bool(raw.get(KEY_ABSTRACT, false))
	_plug(type, raw)
	var data: Dictionary = {}
	var reserved: Dictionary = {
		KEY_ID: true,
		KEY_DEF: true,
		KEY_ANCESTOR: true,
		KEY_HAS: true,
		KEY_IS: true,
		KEY_ABSTRACT: true,
	}
	for key in raw.keys():
		if reserved.has(key):
			continue
		data[String(key)] = raw[key]
	type.data = data
	return type

func _get_type(type_id: String) -> ThingType:
	var key: String = String(type_id).strip_edges().to_lower()
	if key == "":
		return null
	if _types.has(key):
		return _types[key]
	var written: Array[Dictionary] = Drive.layers(key)
	if written.is_empty() or (written.size() == 1 and not _is_thing_payload(written[0])):
		return null
	var parsed: ThingType = _parse_type(written[0])
	if parsed.type_id == "":
		return null
	for i: int in range(1, written.size()):
		_layer(parsed, written[i])
	_types[key] = parsed
	return parsed

# What one layer writes in `has` and in `is` (D31), plugged over what it has
# and is before it and kept, for the catalog to plug again over what the Thing
# inherits (J204).
func _plug(type: ThingType, raw: Dictionary) -> void:
	for key: String in [KEY_HAS, KEY_IS]:
		if raw.has(key):
			type.plugs.append([raw[key], key == KEY_IS])
			type.plug(raw[key], key == KEY_IS)

# A later layer of a Thing over its type (Mesclar, J188): its data merges
# over the data before it when the type is resolved, what it puts inside plugs
# over what was before by id (J204), and an ancestor or a flag of template it
# writes takes the place of the one before.
func _layer(type: ThingType, raw: Dictionary) -> void:
	var layer: ThingType = _parse_type(raw)
	if layer.ancestor != "":
		type.ancestor = layer.ancestor
	if raw.has(KEY_ABSTRACT):
		type.is_abstract = layer.is_abstract
	_plug(type, raw)
	type.layers.append(layer.data)

func _resolve_type(type_id: String) -> ThingType:
	var key: String = String(type_id).strip_edges().to_lower()
	if key == "":
		return null
	if _resolved.has(key):
		return _resolved[key]
	var base: ThingType = _get_type(key)
	if base == null:
		return null
	if base.type_id != key:
		# Asked by its whole id, `<parent>.<name>` (J188): the type of its name.
		var named: ThingType = _resolve_type(base.type_id)
		if named != null:
			_resolved[key] = named
		return named
	var resolved: ThingType = _resolve(base)
	if resolved != null:
		_resolved[key] = resolved
	return resolved

# A type with its ancestor's data under its own, then each of its later
# layers, and the script it is born from. The ancestor is a type when one
# has its id, and gives its data, what it puts inside and its script; or only
# a script, a native among them (J188). Its own writings of `has` plug over
# the ancestor's, so it changes a field of one it inherits, or takes one out
# (J204). Null, after saying so, when it is neither.
func _resolve(base: ThingType) -> ThingType:
	var parent: ThingType = null
	if base.ancestor != "":
		parent = _resolve_type(base.ancestor)
		if parent == null and not _has_script(base.ancestor):
			Log.log(self, "error", "ThingCatalog: ancestor type not found: " + base.ancestor)
			return null
	var script_id: String = _resolve_script_id(base, parent)
	if script_id == "":
		return null
	if parent == null and base.layers.is_empty():
		base.script_id = script_id
		return base
	var merged: ThingType = ThingType.new()
	merged.type_id = base.type_id
	merged.ancestor = base.ancestor
	# `abstract` is per-Thing — RimWorld semantics: a concrete child
	# does NOT inherit the flag from its abstract parent. Take only
	# the base's own value.
	merged.is_abstract = base.is_abstract
	merged.script_id = script_id
	merged.data = base.data.duplicate(true) if parent == null else _merge_data(parent.data, base.data)
	for layer: Dictionary in base.layers:
		merged.data = _merge_data(merged.data, layer)
	if parent == null:
		merged.plug_from(base)
	else:
		merged.plug_from(parent)
		for written: Array in base.plugs:
			merged.plug(written[0], written[1])
	return merged

# Instantiates a Thing (or a Mechanic) via `script.new()`, the script
# the resolved ThingType names.
func _instantiate(script_id: String) -> RefCounted:
	var script: Script = _script(script_id)
	if script == null:
		return null
	return script.new()

func _build_prototype(type: ThingType) -> RefCounted:
	var instance: RefCounted = _instantiate(type.script_id)
	if instance == null:
		return null
	if instance.has_method("_apply_data"):
		instance.call("_apply_data", type.type_id, type.ancestor, type.data)
	return instance

func register_runtime_type(spec: Dictionary, replace: bool = true) -> ThingType:
	if spec.is_empty():
		return null
	var raw: Dictionary = spec.duplicate(true)
	var type_id: String = String(raw.get(KEY_ID, "")).strip_edges().to_lower()
	if type_id == "":
		return null
	_forget_chains()
	if type_id.contains(Thing.ID_DOT):
		# An id that says its parent, `<parent>.<name>` (J188).
		raw[KEY_ANCESTOR] = Thing.parent_of(type_id)
		type_id = Thing.name_of(type_id)
	raw[KEY_ID] = type_id
	if raw.has(KEY_ANCESTOR):
		raw[KEY_ANCESTOR] = String(raw.get(KEY_ANCESTOR, "")).strip_edges().to_lower()
	if _runtime_specs.has(type_id):
		if not replace:
			return _resolved.get(type_id, null) as ThingType
		_runtime_specs.erase(type_id)
		_resolved.erase(type_id)
		_types.erase(type_id)
		_prototypes.erase(type_id)
	_runtime_specs[type_id] = raw
	var base: ThingType = _parse_type(raw)
	if base.type_id == "":
		return null
	var resolved: ThingType = _resolve(base)
	if resolved == null:
		return null
	_resolved[type_id] = resolved
	return resolved

func load_runtime_types(specs: Array, replace: bool = true) -> void:
	for entry in specs:
		if entry is Dictionary:
			register_runtime_type(entry as Dictionary, replace)

func runtime_specs() -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	var keys: Array = _runtime_specs.keys()
	keys.sort()
	for key in keys:
		var entry: Variant = _runtime_specs.get(key, null)
		if entry is Dictionary:
			specs.append((entry as Dictionary).duplicate(true))
	return specs

func clear_runtime_types() -> void:
	for key in _runtime_specs.keys():
		var type_id: String = String(key)
		_resolved.erase(type_id)
		_types.erase(type_id)
		_prototypes.erase(type_id)
	_runtime_specs.clear()
	_forget_chains()

func has_runtime_type(type_id: String) -> bool:
	var key: String = String(type_id).strip_edges().to_lower()
	if key == "":
		return false
	return _runtime_specs.has(key)

func get_runtime_spec(type_id: String) -> Dictionary:
	var key: String = String(type_id).strip_edges().to_lower()
	if key == "":
		return {}
	var entry: Variant = _runtime_specs.get(key, null)
	if entry is Dictionary:
		return (entry as Dictionary).duplicate(true)
	return {}

# The name of a Thing and the names it inherits, the closest first, up to the
# native at the root of its chain: `[&"melee", &"attack", &"event"]` for
# `attack.melee` (J189). A whole id gives the parent of a Thing no module
# wrote. With `root`, a chain that does not reach that native is only its name:
# an event of before, `pain`, is heard only as itself. Worked out once per id;
# the array is shared, so read it and never change it.
func lineage(id: String, root: String = "") -> Array[StringName]:
	var of_root: Dictionary = _lineages.get(root, {})
	if of_root.has(id):
		return of_root[id]
	var chain: Array[StringName] = []
	var name: String = Thing.name_of(id)
	var parent: String = Thing.parent_of(id)
	while name != "" and not chain.has(StringName(name)):
		chain.append(StringName(name))
		if Drive.is_native(name):
			break
		var type: ThingType = get_type(name)
		if type == null:
			type = resolve_type(name)   # a type registered at runtime
		var up: String = type.ancestor if type != null and type.ancestor != "" else parent
		parent = ""
		name = Thing.name_of(up)
	if root != "" and (chain.is_empty() or chain.back() != StringName(root)):
		chain = [StringName(Thing.name_of(id))] as Array[StringName]
	of_root[id] = chain
	_lineages[root] = of_root
	return chain

# The Thing that defines an event of the content, by its lineage, built once
# with its mechanics and shared by every time it happens; null when the
# lineage does not reach `event` or no module wrote its name (J189).
func definition(lineage: Array[StringName]) -> Thing:
	if lineage.size() < 2 or lineage.back() != StringName(Event.NATIVE):
		return null
	var name: StringName = lineage[0]
	if not _definitions.has(name):
		var defined: Thing = null
		if resolve_type(String(name)) != null:
			defined = create(String(name)) as Thing
		_definitions[name] = defined
	return _definitions[name]

func get_type(type_id: String) -> ThingType:
	return _get_type(type_id)

func resolve_type(type_id: String) -> ThingType:
	return _resolve_type(type_id)

# Public factory. Returns a Thing, a Mechanic when its script is one,
# with what its type puts inside it. Returns null for abstract types
# (template-only; only their descendants can be instantiated —
# RimWorld-style Abstract flag).
func create(type_id: String) -> RefCounted:
	var type: ThingType = _resolve_type(type_id)
	if type == null:
		return null
	if type.is_abstract:
		Log.log(self, "warning",
			"ThingCatalog: cannot instantiate abstract type '%s' (template only)" % type.type_id)
		return null
	if _prototypes.has(type.type_id):
		var proto: RefCounted = _prototypes[type.type_id]
		if proto and proto.has_method("clone"):
			var copy: RefCounted = proto.call("clone") as RefCounted
			if copy:
				_name(copy)
				(_assembler as ThingAssembler).assemble(copy, type, self)
				return copy
	var prototype: RefCounted = _build_prototype(type)
	if prototype == null:
		return null
	_prototypes[type.type_id] = prototype
	if prototype.has_method("clone"):
		var cloned: RefCounted = prototype.call("clone") as RefCounted
		if cloned:
			_name(cloned)
			(_assembler as ThingAssembler).assemble(cloned, type, self)
			return cloned
	_name(prototype)
	(_assembler as ThingAssembler).assemble(prototype, type, self)
	return prototype

func build_instance(thing_id: String, script_id: String, data: Dictionary, has: Array[String]) -> RefCounted:
	var instance: RefCounted = _instantiate(script_id)
	if instance == null:
		return null
	if instance.has_method("_apply_data"):
		instance.call("_apply_data", thing_id, "", data)
	var type: ThingType = ThingType.new()
	type.type_id = thing_id
	type.data = data
	type.has = has
	_name(instance)
	(_assembler as ThingAssembler).assemble(instance, type, self)
	return instance

func _name(made: RefCounted) -> void:
	if namer.is_valid() and made is Thing:
		namer.call(made)

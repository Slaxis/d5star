# ThingCatalog — loads ThingTypes from JSON, resolves the
# `ancestor` chain via the Field merge, caches prototypes, and
# clones fresh instances on demand.
#
# A Thing comes from the DefManager by its qualname (D60), `groove.polka.light`,
# with its ancestor's; every table here is kept by the qualname, as the library
# keeps it, and a reference finds it through its `names` (D65): its qualname, a
# path that only it ends with, or the one its scope finds. What it has, a
# mechanic or any Thing, is its `has`
# (D9c, D30). A Thing a mod changes comes in layers, the lowest priority first,
# and each merges over the one before, over what the Thing inherits
# (Mesclar, J188). What is inside merges by id (J204): each goes in once, a
# writing changes the fields the Thing gives one, and `{"-": [...]}` takes
# one out (`Type.plug`).
#
# Instances are pure RefCounted Things, a Mechanic among them, never Nodes —
# materialising in the scene tree is an upstream concern.
#
# The content is compiled, then only read (D28, pf:R22). At the boot, after the
# validation, `compile` works out all that comes from the content: each type
# resolved, the prototype of each Thing, the lineages, the definitions of the
# events, the Field and the names. Each table is a Kept: closed after the
# boot, nobody writes it again, so a Thing is made and an event is sent on any
# thread with no lock; an id no module wrote goes in a table apart, under one.
# The definition of an event is shared by every time it happens, so it is
# frozen: it takes no Thing and loses none. A type registered at runtime
# compiles again, on the main thread, with no other thread among the Things.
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
## The index of the names its references are found in (D65): God hands the game's at each module change; a
## catalog made apart, a test's, keeps its own, and a type registered at runtime joins it.
var names: Names = Names.new()
var _types: Kept = Kept.new()
var _resolved: Kept = Kept.new()
var _prototypes: Kept = Kept.new()
var _runtime_specs: Dictionary = {}
# The lineages worked out, by the id asked (J189): of any Thing, and of the
# events, which must reach the native `event`. A lineage that must reach
# another native is worked out each time.
var _lineages: Kept = Kept.new()
var _event_lineages: Kept = Kept.new()
# The definitions of the events of the content, by name, built once (J189);
# `false` for a name that defines none.
var _definitions: Kept = Kept.new()
# The qualname each id asked finds, as content writes it (D60): an event made
# by its name knows who it is without asking the index again.
var _qualnames: Kept = Kept.new()
# The key each reference finds with no Thing near, `bola` -> `thing.bola`,
# worked out at the boot: a Thing made by its name never searches the scope.
var _found: Kept = Kept.new()
# The `__mro__` of each qualname, as the library keeps it (D60), worked out at
# the boot: an `is_` of a path reads it every event.
var _mros: Kept = Kept.new()
# The names of the Things of the content, as the last `compile` took them, and
# whether it compiled: a type registered after it compiles again.
var _names: Array[String] = []
var _compiled: bool = false
var _holding: bool = false

func _init() -> void:
	_assembler = ThingAssembler.new()

func set_assembler(assembler: ThingAssembler) -> void:
	if assembler != null:
		_assembler = assembler

# R4 — clears every cached type and prototype. Called on a module switch
# so entities from one module never leak into the next.
func reset() -> void:
	_types.wipe()
	_resolved.wipe()
	_prototypes.wipe()
	_runtime_specs.clear()
	_names = []
	_compiled = false
	_forget_chains()

# What was worked out from the types, which a type registered at runtime may change.
func _forget_chains() -> void:
	_lineages.wipe()
	_event_lineages.wipe()
	_definitions.wipe()
	_qualnames.wipe()
	_found.wipe()
	_mros.wipe()

# --- The compilation (D28) ---

## Compiles the content: `names`, the name of each Thing of the active modules,
## and `written`, the id of each as its module writes it, `Mechanic.voo`, which
## is how a `has` asks for it. Each type is resolved and its prototype made, a
## template's never; each lineage is worked out, by its name and by its whole
## id; each Field is read; each event of the content gets its definition,
## frozen; and the names are learned. Then every table closes: from here on
## they are only read. The hub calls it at the boot, after the validation, on
## the main thread.
func compile(names: Array[String]) -> void:
	_names = names.duplicate()
	_compiled = true
	_compile()

# Compiles again what the last `compile` took, and the types registered since.
func _compile() -> void:
	for table: Kept in _tables():
		table.open()
	_forget_chains()
	Thing._names_open()
	Field._open()
	var all: Array[String] = []
	all.assign(_names)
	for key: Variant in _runtime_specs:
		if not all.has(String(key)):
			all.append(String(key))
	var events: Array[String] = []
	var kinds: Array[String] = Field.TYPES.duplicate()
	var learned: Array[String] = []
	for name: String in all:
		var type: Type = _resolve_type(name)
		if type == null or type.__qualname__ != name:
			continue
		learned.append(name)
		learned.append(Id.name_of(name))
		var chain: Array[StringName] = lineage(name)
		lineage(name, Event.NATIVE)
		if names.resolve(Id.name_of(name)) == name:
			lineage(Id.name_of(name))
			lineage(Id.name_of(name), Event.NATIVE)
		if type.is_abstract:
			continue
		if _prototypes.find(name) == null:
			var prototype: RefCounted = _build_prototype(type)
			if prototype != null:
				_prototypes.keep(name, prototype)
		if chain.size() > 1 and chain.back() == StringName(Event.NATIVE):
			events.append(name)
		elif chain.has(StringName(Field.NATIVE)):
			kinds.append(name)
	for id: String in learned:
		_found.keep(id, _q(id))
		qualname_of(id)
		mro(id)
	Thing._learn(learned)
	Field._learn(kinds)
	for name: String in events:
		definition(name)
	for table: Kept in _tables():
		table.close()
	Thing._names_close()
	Field._close()

# What a change of what is known asks (a type registered, a Field handed):
# compile again, when the content was compiled; nothing before the boot.
func recompile() -> void:
	if _compiled and not _holding:
		_compile()

func _tables() -> Array[Kept]:
	return [_types, _resolved, _prototypes, _lineages, _event_lineages, _definitions, _qualnames, _found, _mros]

## How many keys came to the tables after the boot: ids the content did not
## write, which went in the tables apart, under their lock.
func late() -> int:
	var n: int = 0
	for table: Kept in _tables():
		n += table.late()
	return n

## Those keys, for who asks why.
func late_keys() -> Array:
	var keys: Array = []
	for table: Kept in _tables():
		keys.append_array(table.late_keys())
	return keys

func _is_thing_payload(raw: Dictionary) -> bool:
	if not raw.has(KEY_ID):
		return false
	return raw.size() > 1

func _merge_data(base: Dictionary, extra: Dictionary) -> Dictionary:
	return Field.merge_fields(base, extra)

# The script a Thing is born from: the `<id>.gd` of the content of the active
# modules, a mod's before the game's.
func _script(script_id: String) -> Script:
	return Drive.script_by_id(script_id)

# The script id of a qualname (D60): `light.gd` for a name no other Thing has;
# for a name two have, the file of the longest end of its chain first,
# `polka.light.gd`, then the shorter ones, then its name. "" when none.
func _script_for(q: String) -> String:
	var words: PackedStringArray = q.split(Thing.ID_DOT)
	if words.is_empty() or q == "":
		return ""
	var name: String = words[words.size() - 1]
	if words.size() > 2 and names.candidates(name).size() > 1:
		for n: int in range(words.size() - 1, 1, -1):
			var end: String = Thing.ID_DOT.join(words.slice(words.size() - n))
			if _has_script(end):
				return end
	return name if _has_script(name) else ""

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
func _resolve_script_id(base: Type, parent: Type) -> String:
	if base == null:
		return ""
	var own: String = _script_for(base.__qualname__)
	if own != "":
		return own
	if parent != null and parent.script_id != "":
		return parent.script_id
	var above: String = _script_for(base.__base__) if base.__base__ != "" else ""
	if above != "":
		return above
	var base_name: String = "Thing"
	if _has_script(base_name):
		return base_name
	Log.log(self, "error", "ThingCatalog: base script '%s' not found." % base_name)
	return ""

func _parse_type(raw: Dictionary) -> Type:
	var type: Type = Type.new()
	type.__qualname__ = String(raw.get(KEY_ID, "")).strip_edges()
	type.__base__ = String(raw.get(KEY_ANCESTOR, "")).strip_edges()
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

# The qualname a reference names (D60), as the library keeps it: itself when it
# is one, else the one `names.resolve` finds from `near`; else the reference
# as it is kept, a native or an id no module wrote.
func _q(ref: String, near: String = "") -> String:
	if near == "":
		var hit: Variant = _found.find(ref)
		if hit != null:
			return hit
	var k: String = ref.strip_edges()
	if k == "" or names.knows(k) or _runtime_specs.has(k) or Drive.is_native(k):
		return k
	var found: String = names.resolve(k, near)
	return found if found != "" else k

# The type of a qualname, as its layers write it: never of another reference.
func _get_type(key: String) -> Type:
	if key == "":
		return null
	var known: Variant = _types.find(key)
	if known != null:
		return known
	if not names.knows(key):
		return null
	var written: Array[Dictionary] = DefManager.current().layers(key)
	if written.is_empty() or (written.size() == 1 and not _is_thing_payload(written[0])):
		return null
	var parsed: Type = _parse_type(written[0])
	if parsed.__qualname__ == "":
		return null
	for i: int in range(1, written.size()):
		_layer(parsed, written[i])
	_types.keep(key, parsed)
	return parsed

# What one layer writes in `has` and in `is` (D31), plugged over what it has
# and is before it and kept, for the catalog to plug again over what the Thing
# inherits (J204).
func _plug(type: Type, raw: Dictionary) -> void:
	for key: String in [KEY_HAS, KEY_IS]:
		if raw.has(key):
			type.plugs.append([raw[key], key == KEY_IS])
			type.plug(raw[key], key == KEY_IS)

# A later layer of a Thing over its type (Mesclar, J188): its data merges
# over the data before it when the type is resolved, what it puts inside plugs
# over what was before by id (J204), and an ancestor or a flag of template it
# writes takes the place of the one before.
func _layer(type: Type, raw: Dictionary) -> void:
	var layer: Type = _parse_type(raw)
	if layer.__base__ != "":
		type.__base__ = layer.__base__
	if raw.has(KEY_ABSTRACT):
		type.is_abstract = layer.is_abstract
	_plug(type, raw)
	type.layers.append(layer.data)

# The type of a qualname, resolved; null when no module wrote it.
func _resolve_type(key: String) -> Type:
	if key == "":
		return null
	var known: Variant = _resolved.find(key)
	if known != null:
		return known
	var base: Type = _get_type(key)
	if base == null:
		return null
	var resolved: Type = _resolve(base)
	if resolved != null:
		var found: Dictionary = {}
		for id: String in resolved.has + resolved.tags:
			var q: String = _q(id, key)
			if names.knows(q) or _runtime_specs.has(q) or Drive.is_native(q):
				found[id] = q
		resolved.found = found    # whole, in one step: a thread may read it
		_resolved.keep(key, resolved)
	return resolved

# A type with its ancestor's data under its own, then each of its later
# layers, and the script it is born from. The ancestor is a type when one
# has its id, and gives its data, what it puts inside and its script; or only
# a script, a native among them (J188). Its own writings of `has` plug over
# the ancestor's, so it changes a field of one it inherits, or takes one out
# (J204). Null, after saying so, when it is neither.
func _resolve(base: Type) -> Type:
	var parent: Type = null
	if base.__base__ != "":
		parent = _resolve_type(base.__base__)
		if parent == null and _script_for(base.__base__) == "":
			Log.log(self, "error", "ThingCatalog: ancestor type not found: " + base.__base__)
			return null
	var script_id: String = _resolve_script_id(base, parent)
	if script_id == "":
		return null
	if parent == null and base.layers.is_empty():
		base.script_id = script_id
		return base
	var merged: Type = Type.new()
	merged.__qualname__ = base.__qualname__
	merged.__base__ = base.__base__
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
# the resolved Type names.
func _instantiate(script_id: String) -> RefCounted:
	var script: Script = _script(script_id)
	if script == null:
		return null
	return script.new()

func _build_prototype(type: Type) -> RefCounted:
	var instance: RefCounted = _instantiate(type.script_id)
	if instance == null:
		return null
	if instance.has_method("_apply_data"):
		instance.call("_apply_data", type.__qualname__, type.data)
	return instance

func register_runtime_type(spec: Dictionary, replace: bool = true) -> Type:
	if spec.is_empty():
		return null
	var raw: Dictionary = spec.duplicate(true)
	var type_id: String = String(raw.get(KEY_ID, "")).strip_edges()
	if type_id == "":
		return null
	for table: Kept in _tables():
		table.open()
	_forget_chains()
	# Its qualname (D60): what it inherits from, found as any reference is, and
	# its name; an id that says its parent, `<parent>.<name>` (J188), says it.
	var above: String = ""
	if type_id.contains(Thing.ID_DOT):
		above = type_id.substr(0, type_id.rfind(Thing.ID_DOT))
		type_id = Thing.name_of(type_id)
	elif raw.has(KEY_ANCESTOR):
		above = String(raw[KEY_ANCESTOR]).strip_edges()
	if above != "":
		above = _q(above)
		raw[KEY_ANCESTOR] = above
		type_id = above + Thing.ID_DOT + type_id
	raw[KEY_ID] = type_id
	names.learn(type_id)
	if _runtime_specs.has(type_id):
		if not replace:
			var kept: Type = _resolved.find(type_id) as Type
			recompile()
			return kept
		_runtime_specs.erase(type_id)
		_resolved.forget(type_id)
		_types.forget(type_id)
		_prototypes.forget(type_id)
	_runtime_specs[type_id] = raw
	var base: Type = _parse_type(raw)
	var resolved: Type = _resolve(base) if base.__qualname__ != "" else null
	if resolved != null:
		_resolved.keep(type_id, resolved)
	recompile()
	return resolved

func load_runtime_types(specs: Array, replace: bool = true) -> void:
	_holding = true
	for entry in specs:
		if entry is Dictionary:
			register_runtime_type(entry as Dictionary, replace)
	_holding = false
	recompile()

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
	for table: Kept in _tables():
		table.open()
	for key in _runtime_specs.keys():
		var type_id: String = String(key)
		_resolved.forget(type_id)
		_types.forget(type_id)
		_prototypes.forget(type_id)
	_runtime_specs.clear()
	_forget_chains()
	recompile()

func has_runtime_type(type_id: String) -> bool:
	var key: String = _q(type_id)
	if key == "":
		return false
	return _runtime_specs.has(key)

func get_runtime_spec(type_id: String) -> Dictionary:
	var key: String = _q(type_id)
	if key == "":
		return {}
	var entry: Variant = _runtime_specs.get(key, null)
	if entry is Dictionary:
		return (entry as Dictionary).duplicate(true)
	return {}

# The name of a Thing and the names it inherits, the closest first, up to the
# native at the root of its chain: `[&"melee", &"attack", &"event"]` for
# `attack.melee` (J189); what `is_`, the ears and the Tags compare. The walk goes
# by the qualnames (D60), `mro`: the names are their last words. With `root`, a
# chain that does not reach that native is only its name: an event of before,
# `pain`, is heard only as itself. Worked out once per id; the array is shared,
# so read it and never change it.
func lineage(id: String, root: String = "") -> Array[StringName]:
	var kept: Kept = _lineages if root == "" else (_event_lineages if root == Event.NATIVE else null)
	if kept != null:
		var known: Variant = kept.find(id)
		if known != null:
			return known
	var chain: Array[StringName] = []
	var whole: Array[String] = mro(id)
	for q: String in whole:
		chain.append(StringName(Id.name_of(q)))
	if root != "" and (chain.is_empty() or chain.back() != StringName(root)):
		chain = [StringName(Thing.name_of(id))] as Array[StringName]
	if kept != null:
		kept.keep(id, chain)
	return chain

## The qualname an id finds, as content writes it (D60), `Event.born` for
## `born`; the id itself when it finds none. Kept once worked out.
func qualname_of(id: String) -> String:
	var known: Variant = _qualnames.find(id)
	if known != null:
		return known
	var q: String = _q(id)
	var out: String = q if names.knows(q) or _runtime_specs.has(q) else id
	_qualnames.keep(id, out)
	return out

## The qualnames a Thing inherits, itself first, as content writes them (D70),
## up to the native at the root of its chain (D60), Python's `__mro__`:
## `["Groove.polka.light", "Groove.polka", "Groove"]`, `["Mechanic.voo", "Mechanic"]`.
## A Thing right under a Def of the game ends with the Def. A reference no
## module wrote gives itself and the parent its id says.
func mro(id: String, near: String = "") -> Array[String]:
	var q: String = _q(id, near)
	var known: Variant = _mros.find(q)
	if known != null:
		return known
	var first_q: String = q
	var out: Array[String] = []
	var first: bool = true
	while q != "" and not out.has(q):
		out.append(q)
		if Drive.is_native(q):
			break
		var type: Type = _resolve_type(q)
		var up: String = type.__base__ if type != null else ""
		if up == "" and first and q.contains(Thing.ID_DOT):
			up = q.substr(0, q.rfind(Thing.ID_DOT))    # the parent its id says, a Def of the game
		first = false
		q = up
	if names.knows(first_q):
		_mros.keep(first_q, out)
	return out

# The Thing that defines an event of the content, by its id, built once with its
# mechanics and shared by every time it happens; null when its lineage does not
# reach `event` or no module wrote it (J189). Shared by every thread too, so it
# is frozen (D28): all it reads of itself is read here, and it takes no Thing
# and loses none after.
func definition(id: String) -> Thing:
	var lineage: Array[StringName] = lineage(id, Event.NATIVE)
	if lineage.size() < 2 or lineage.back() != StringName(Event.NATIVE):
		return null
	var q: String = _q(id)
	var known: Variant = _definitions.find(q)
	if known == null:
		var defined: Thing = null
		if _resolve_type(q) != null:
			defined = create(q) as Thing
		if defined != null:
			for start: Variant in Event._starts(defined):
				(start as Thing)._freeze()
			defined._freeze()
		known = defined if defined != null else false
		_definitions.keep(q, known)
	return known as Thing if known is Thing else null

# The id a reference in snake case was meant to be, `Thing.bola` for
# `thing.bola`, when a Thing has it (D70); else "".
func _snake(ref: String) -> String:
	var text: String = ref.strip_edges()
	if not text.contains(Thing.ID_DOT) or Id.is_absolute(text):
		return ""
	var meant: String = Id.with_capital(text)
	return meant if names.knows(meant) or _runtime_specs.has(meant) or Drive.is_native(meant) else ""

func get_type(type_id: String) -> Type:
	return _get_type(_q(type_id))

## The type a reference names (D60), from `near` when two Things end with it.
func resolve_type(type_id: String, near: String = "") -> Type:
	return _resolve_type(_q(type_id, near))

# Public factory. Returns a Thing, a Mechanic when its script is one,
# with what its type puts inside it. Returns null for abstract types
# (template-only; only their descendants can be instantiated —
# RimWorld-style Abstract flag).
# With `near`, the qualname of the Thing that wrote the reference, a path that
# two Things end with finds the one of its scope (D60); one it cannot tell apart
# makes nothing, and says both.
func create(type_id: String, near: String = "") -> RefCounted:
	var type: Type = resolve_type(type_id, near)
	if type == null:
		var found: Array[String] = names.candidates(type_id)
		if found.size() > 1 and not names.knows(type_id):
			Log.log(self, "error", "ThingCatalog: '%s' is %s: write the path that tells them apart (D60)" % [
				type_id, " or ".join(found.map(func(q: String) -> String: return "'%s'" % q))])
		elif found.is_empty() and _snake(type_id) != "":
			Log.log(self, "error", "ThingCatalog: no Thing is '%s': a root type has a capital, write '%s' (D70)" % [
				type_id, _snake(type_id)])
		return null
	if type.is_abstract:
		Log.log(self, "warning",
			"ThingCatalog: cannot instantiate abstract type '%s' (template only)" % type.__qualname__)
		return null
	var key: String = type.__qualname__
	var proto: RefCounted = _prototypes.find(key) as RefCounted
	if proto != null:
		if proto.has_method("clone"):
			var copy: RefCounted = proto.call("clone") as RefCounted
			if copy:
				_name(copy)
				(_assembler as ThingAssembler).assemble(copy, type, self)
				return copy
	var prototype: RefCounted = _build_prototype(type)
	if prototype == null:
		return null
	_prototypes.keep(key, prototype)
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
		instance.call("_apply_data", thing_id, data)
	var type: Type = Type.new()
	type.__qualname__ = thing_id
	type.data = data
	type.has = has
	_name(instance)
	(_assembler as ThingAssembler).assemble(instance, type, self)
	return instance

func _name(made: RefCounted) -> void:
	if namer.is_valid() and made is Thing:
		namer.call(made)

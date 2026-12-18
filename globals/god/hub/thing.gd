# ThingHub — owns the Thing system end-to-end: the ThingCatalog
# (types + prototypes + runtime registrations), Thing instantiation,
# and Thing-specific content lookup. One of the three Hubs that compose
# God; see god.gd for the coordinator.
#
# Module-scoped state: it keeps the catalog of the module, so it overrides
# `D5Hub.on_module_changed`, and hears the change first, before MediaHub,
# which builds its chromas and palettes from the catalog.
extends D5Hub
class_name ThingHub

## The key of a draw that names a template: `{ "from": "event.weather" }` (J205).
const DRAW_FROM := "from"
## The field of what a Thing weighs in a draw (J205).
const WEIGHT := "weight"

var _catalog: ThingCatalog = null
# The families worked out, by the name of their template (J205).
var _families: Dictionary = {}
var _families_lock: Mutex = Mutex.new()
# The validators of the content, built once from the folder engine.json names
# (`validators`): a validator reads this hub, so it is of God's layer (D14c).
var _validators: Array[Validator] = []
var _validators_read: bool = false
# What the last validation found that stops the boot (D12c).
var _broken: Array[String] = []

func _init() -> void:
	_catalog = ThingCatalog.new()
	_catalog.namer = _name

# R4 — wipe types/prototypes/indices on module switch so entities
# from one module don't leak into the next. Then validate the content,
# so broken references (typos, missing base types, unknown class_names)
# surface at once: as warnings, and as errors what stops the boot. Then
# compile it (D28), when nothing stops the boot: from here on the content is
# only read, on any thread.
func on_module_changed(_module_id: String) -> void:
	if _catalog != null:
		_catalog.reset()
		# The index of the names of the module now (D65): the validators and the compile find references in it.
		_catalog.names = DefManager.current().names
	# A Field is a Thing of the content: the ones of the module before go
	# with its catalog.
	Field.forget()
	_forget_families()
	_run_validation()
	# A content that stops the boot is not compiled: the game does not open, and
	# what a mod of the player broke is read again without it (D29).
	if _catalog != null and _broken.is_empty():
		var names: Array[String] = DefManager.current().thing_names()
		for name: String in _names():
			if not names.has(name):
				names.append(name)
		_catalog.compile(names)

func _run_validation() -> void:
	for issue: String in validate():
		Log.log(self, "warning", "[CrossRef] " + issue)
	for broken: String in _broken:
		Log.log(self, "error", "[CrossRef] " + broken)

# --- Validation (D14c) ---

# The validators of the content, one of each script of their folder, sorted by
# path: an abstract one is left out. The list is the hub's own: a test may add
# one to it for a while.
func validators() -> Array[Validator]:
	if not _validators_read:
		_validators_read = true
		for script: Script in Drive.scripts_of("validators"):
			var made: Object = script.new()
			if made is Validator:
				_validators.append(made as Validator)
	return _validators

# Runs every validator over the content: what each finds is said, one line
# each; what stops the boot, an id that points to nothing (D12c), is kept for
# `broken()`.
func validate() -> Array[String]:
	_broken.clear()
	for v: Validator in validators():
		_broken.append_array(v.stops(self))
	var issues: Array[String] = []
	for v: Validator in validators():
		issues.append_array(v.validate(self))
	return issues

# What the last validation found that stops the boot, one line each.
func broken() -> Array[String]:
	return _broken.duplicate()

# --- Lifecycle ---

# The Things God made of each name, for their proper names (D6); one thread at
# a time counts (D28), so no two Things share a name whatever thread made them.
var _born: Dictionary = {}
var _born_lock: Mutex = Mutex.new()

## Makes a Thing of a reference (D60): its qualname, `Groove.polka.light`, or a
## path only it ends with, `polka.light`, `light`. With `near`, the qualname of
## the Thing that wrote the reference, a path two Things end with finds the one
## of its scope, its sibling first.
func create(type_id: String, near: String = "") -> RefCounted:
	return _catalog.create(type_id, near)

# Names each Thing the catalog makes, before its mechanics plug in (D6, "god
# cria e nomeia concatenando"): its name and the count of the Things of that
# name God made, `scrapper#12`; its mechanics are made, and named, the same
# way. The count runs for the life of the game, so no two living Things share
# a name.
func _name(thing: Thing) -> void:
	var key: String = thing.__name__ if thing.__name__ != "" else "thing"
	_born_lock.lock()
	var count: int = int(_born.get(key, 0)) + 1
	_born[key] = count
	_born_lock.unlock()
	thing.proper_name = StringName("%s#%d" % [key, count])

func build_instance(thing_id: String, script_id: String, payload: Dictionary, has: Array[String]) -> RefCounted:
	return _catalog.build_instance(thing_id, script_id, payload, has)

# --- Type registry ---

## Registers a type at runtime. The catalog compiles again (D28): the main
## thread's, with no other thread among the Things.
func register_type(spec: Dictionary, replace: bool = true) -> Type:
	_forget_families()
	return _catalog.register_runtime_type(spec, replace)

func load_types(specs: Array) -> void:
	_forget_families()
	_catalog.load_runtime_types(specs)

func resolve_type(type_id: String, near: String = "") -> Type:
	return _catalog.resolve_type(type_id, near)

# The catalog of the module: God hands it to the Things at boot (`Thing.catalog`),
# so that a Thing finds what it inherits and makes what it lends without calling
# God, a layer above it (D14a).
func catalog() -> ThingCatalog:
	return _catalog

# The name of a Thing and the names it inherits, up to the native at the root of
# its chain: the catalog's (`ThingCatalog.lineage`).
func lineage(id: String, root: String = "") -> Array[StringName]:
	return _catalog.lineage(id, root)

## The qualnames a Thing inherits, itself first, as content writes them, up to
## the native at the root of its chain (D60): Python's `__mro__`.
func mro(id: String) -> Array[String]:
	return _catalog.mro(id).duplicate()

## The qualname a reference finds, as content writes it (D60): `Groove.polka.light`
## for `polka.light`; the reference itself when no Thing has it.
func qualname(id: String) -> String:
	return _catalog.qualname_of(id)

# The Thing that defines an event of the content, by its id: the catalog's
# (`ThingCatalog.definition`).
func definition(id: String) -> Thing:
	return _catalog.definition(id)

# --- Draws (J205) ---
#
# A draw names a template, not a list, as the population tables of Caves of
# Qud do: `{ "from": "event.weather" }` is one of the Things of the family of
# `weather`, so a new climate, arena or card joins the draw by existing, a
# mod's too, and nobody edits a list.

# The family of a template: the qualnames, as content writes them (D60), of the
# Things of the active modules, and of the types registered at runtime, whose
# chain passes through `id`, sorted, so a draw does not hang on the file or the
# module a Thing comes from. A Thing written `abstract` is never one of them,
# and the Thing `id` names is, when it is not. Worked out once per template; the
# array is shared, so read it and never change it.
func family(id: String) -> Array[StringName]:
	var q: String = _catalog.qualname_of(id)
	_families_lock.lock()
	var known: Variant = _families.get(q)
	_families_lock.unlock()
	if known != null:
		return known
	var out: Array[StringName] = []
	if q != "":
		for candidate: String in _names():
			if not _catalog.mro(candidate).has(q):
				continue
			var type: Type = _catalog.resolve_type(candidate)
			if type != null and not type.is_abstract:
				out.append(StringName(type.__qualname__))
	_families_lock.lock()
	_families[q] = out
	_families_lock.unlock()
	return out

func _forget_families() -> void:
	_families_lock.lock()
	_families = {}
	_families_lock.unlock()

# One Thing drawn from `draw` with `rng`, by what each weighs: its qualname
# (D60), or "" when nothing weighs. `{ "from": "<template>" }` draws from the family of the
# template, a list from the Things it names, and a name is that Thing. A Thing
# weighs its `weight`, as written over its ancestors', 1 when it writes none,
# and one that weighs 0 is never drawn. It takes the rng it is given, as a die
# does, the seeded rng of a match, so the same seed draws the same.
func pick(draw: Variant, rng: RandomNumberGenerator) -> String:
	if rng == null:
		Log.log(self, "warning", "ThingHub.pick: no rng to draw %s with" % str(draw))
		return ""
	var names: Array[StringName] = _drawn_from(draw)
	var weights: Array[float] = []
	var total: float = 0.0
	for name: StringName in names:
		var weight: float = _weight(name)
		weights.append(weight)
		total += weight
	if total <= 0.0:
		return ""
	var roll: float = rng.randf() * total
	var drawn: String = ""
	for i: int in names.size():
		if weights[i] <= 0.0:
			continue
		drawn = String(names[i])
		roll -= weights[i]
		if roll < 0.0:
			break
	return drawn

# The Things a draw draws from: the family of `{ "from": id }`, the Things a
# list names, once each, or the Thing a name names; a template never.
func _drawn_from(draw: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if draw is Dictionary:
		var from: Variant = (draw as Dictionary).get(DRAW_FROM, null)
		return family(String(from)) if from is String or from is StringName else out
	for one: Variant in (draw as Array if draw is Array else [draw]):
		if not (one is String or one is StringName):
			continue
		var type: Type = _catalog.resolve_type(String(one))
		var name: StringName = StringName(type.__qualname__) if type != null else &""
		if type != null and not type.is_abstract and not out.has(name):
			out.append(name)
	return out

# What a Thing weighs in a draw: its `weight`, as written over its ancestors',
# never less than 0; 1 when it writes none, or writes no number.
func _weight(name: StringName) -> float:
	var type: Type = _catalog.resolve_type(String(name))
	if type == null:
		return 0.0
	var weight: Variant = type.data.get(WEIGHT, 1.0)
	return maxf(0.0, float(weight)) if weight is int or weight is float else 1.0

# The qualnames of the Things of the active modules, each Thing a Def holds,
# and of the types registered at runtime, as the library keeps them: once each,
# sorted (D60).
func _names() -> Array[String]:
	var seen: Dictionary = {}
	for def_id: String in defs():
		var kind: KindDef = def(def_id) as KindDef
		if kind != null and def_id != Refs.DEF:    # a declaration is no Thing (D22)
			for q: String in kind.qualnames():
				seen[q] = true
	for spec: Dictionary in _catalog.runtime_specs():
		seen[String(spec.get("id", "")).strip_edges()] = true
	seen.erase("")
	var out: Array[String] = []
	out.assign(seen.keys())
	out.sort()
	return out

# --- Script lookup (Thing-specific) ---
#
# The script a Thing is born from, by its id: the `<id>.gd` of the content of
# the active modules, a mod's before the game's (`Drive.script_by_id`). Not the
# same as `God.media.script(class_name)`, which resolves a Godot class_name,
# for a `"class"` field of the data.
func script(script_id: String) -> Script:
	return Drive.script_by_id(script_id)

# --- Content lookup (Thing-specific) ---

# A Thing as the active modules give it, with every key it was written with,
# from a list or from a file of its own.
func content(thing_id: String) -> Dictionary:
	return DefManager.current().thing(thing_id)

# The layers of a Thing, each as a module wrote it, the lowest priority
# first, which the catalog merges over what the Thing inherits (Mesclar, J188).
func layers(thing_id: String) -> Array[Dictionary]:
	return DefManager.current().layers(thing_id)

# --- The definitions (D67): what the Drive answered, asked here ---

## The table of a root type, `God.things.def("Flow")`, a KindDef, or a Def of data the game provides, by its name;
## null when the active modules have none.
func def(def_id: String) -> Def:
	return DefManager.current().get_def(def_id)

## The ids of every Def of the active modules: the provided first, then the root types inferred.
func defs() -> Array[String]:
	return DefManager.current().list_ids()

## The Things the active modules could not place in a Def, one line each with its path: they stop the boot. Empty
## when every Thing found its place.
func errors() -> Array[String]:
	return DefManager.current().errors()

## The files that wrote a Thing, by its name or its id, every layer: where a line about it may come from (D29).
func paths_of(thing_id: String) -> Array[String]:
	return DefManager.current().paths_of(thing_id)

## The qualname of each Thing the active modules write, a template too, sorted.
func names() -> Array[String]:
	return DefManager.current().thing_names()

## A layer over another, with the operators of the content, `"+1"` over 2 is 3 (Mesclar, D65): what a game merges
## as the library merges its Things.
func merge(base: Variant, extra: Variant) -> Variant:
	return Merge.merge(base, extra)

# Unified lookup: runtime-registered spec first, then the modules' Thing.
# Use this when displaying arbitrary Thing data that may have been
# injected at runtime by a generator rather than shipped as a file.
## The type of a Thing of the content, its data merged over its ancestors'
## (D12a); null when no Thing has that name.
func type_of(thing_id: String) -> Type:
	return _catalog.resolve_type(thing_id)

func data(thing_id: String) -> Dictionary:
	var runtime: Dictionary = _catalog.get_runtime_spec(thing_id)
	if not runtime.is_empty():
		return runtime
	return DefManager.current().thing(thing_id)

# ThingType — the static type/template for a Thing or a Mechanic.
# Resolved from JSON by the ThingCatalog, with the chain's inheritance
# applied via Species.merge_fields before storage. What it is born from is
# its script, its own or one up its chain, a native at the root.
#
# What it has goes by id (D9c, J204, D30): `"has": [...]` names each
# Thing the catalog makes and puts inside an instance, a mechanic or any
# other, once, by its name; it may give one fields of its own,
# `"has": {"work": {"dc": 12}}`, which merge over that Thing's data when it
# goes in. `plug()` reads one writing of `has` over the ones before it.
#
# What it is by role goes the same way (D31): `"is": [...]` names each Tag the
# catalog makes and puts on an instance, and an heir inherits it, changes it
# and takes one out as it does its `has`.
extends Resource
class_name ThingType

## Its whole chain as content writes it, `Groove.polka.light` (D60): who it is.
var __qualname__: String = ""
## What it inherits from, its qualname, or the native at the root of its chain,
## `mechanic`; "" when it inherits from none, right under a Def of the game.
var __base__: String = ""
var script_id: String = ""
var is_abstract: bool = false        # true = template, cannot be instantiated (see ThingCatalog.create)
var data: Dictionary = {}
var has: Array[String] = []       # the ids of the Things the catalog puts inside an instance, each once
# The fields the Thing gives each Thing inside it, by that Thing's name (J204):
# the writings in order, the ancestors' first, each merged over its own data
# when it goes in, so "+2" works on its number.
var parameters: Dictionary = {}      # name -> Array[Dictionary]
var tags: Array[String] = []      # the ids of the Tags the catalog puts in an instance's `is`, each once (D31)
var tag_parameters: Dictionary = {}
# The qualname each id of `has` and `tags` finds from this type, by its scope
# (D60): worked out once, when the catalog resolves the type, so an instance
# never searches again. An id that finds none is not in it.
var found: Dictionary = {}  # name -> Array[Dictionary], the fields given to each Tag
# What the Thing's own layers write in `has` and in `is`, in order, each
# [writing, whether it is of `is`]: the catalog plugs them over what the Thing
# inherits (J204).
var plugs: Array = []
# The data of the Thing's later layers, which a mod writes over it, each
# merged over the data before it when the type is resolved (Mesclar, J188).
var layers: Array[Dictionary] = []

## Plugs over what it has what one writing of `has` says (J204). A
## list names Things, each once, where it first came. A map names each with
## the fields the Thing gives it, `{"work": {"dc": 12}}`: a writing over one
## already there changes those fields and no other.
## In a map, the symbol of an operation of lists over a list works on the
## names: `{"-": ["work"]}` takes work out, with its fields.
## With `role`, the writing is of `is`, and it plugs over the Tags (D31).
func plug(written: Variant, role: bool = false) -> void:
	if role:
		_swap()
	_plug(written)
	if role:
		_swap()

func _plug(written: Variant) -> void:
	if written is Array:
		for one: Variant in (written as Array):
			_plug_one(one, null)
	elif written is Dictionary:
		for key: Variant in (written as Dictionary):
			var value: Variant = (written as Dictionary)[key]
			var op: ThingOperator = Content.operator(String(key))
			if op != null and op.handles_lists() and value is Array:
				_operate(op, value as Array)
			else:
				_plug_one(key, value)

## Starts from what is inside `other`, and the fields it gives them: where an
## heir stands before it plugs its own writings.
func plug_from(other: ThingType) -> void:
	has = other.has.duplicate()
	parameters = other.parameters.duplicate(true)
	tags = other.tags.duplicate()
	tag_parameters = other.tag_parameters.duplicate(true)

# What it has and its Tags change places, for one writing of `is` to plug
# over the Tags as one of `has` plugs over what it has.
func _swap() -> void:
	var listed: Array[String] = has
	has = tags
	tags = listed
	var given: Dictionary = parameters
	parameters = tag_parameters
	tag_parameters = given

# One Thing, by its id, put in unless one of its name is there, and the
# fields given to it, a writing after those before.
func _plug_one(one: Variant, fields: Variant) -> void:
	var id: String = String(one).strip_edges().to_lower()
	if id == "":
		return
	var name: String = Thing.name_of(id)
	if _at(name) < 0:
		has.append(id)
	if fields is Dictionary and not (fields as Dictionary).is_empty():
		var written: Array = parameters.get(name, [])
		written.append((fields as Dictionary).duplicate(true))
		parameters[name] = written

# An operation of lists on the names of what is inside: what is left goes in
# the order the operation gives, each once; a name it takes out takes its
# fields with it.
func _operate(op: ThingOperator, items: Array) -> void:
	var names: Array = []
	for id: String in has:
		names.append(Thing.name_of(id))
	var given: Array = []
	var spelled: Dictionary = {}    # name -> the id as the operation wrote it
	for one: Variant in items:
		var id: String = String(one).strip_edges().to_lower()
		if id != "":
			given.append(Thing.name_of(id))
			spelled[Thing.name_of(id)] = id
	var result: Variant = op.join(names, given)
	var kept: Array[String] = []
	var seen: Dictionary = {}
	for one: Variant in (result as Array if result is Array else []):
		var name: String = Thing.name_of(String(one))
		if name == "" or seen.has(name):
			continue
		seen[name] = true
		var at: int = _at(name)
		kept.append(has[at] if at >= 0 else String(spelled.get(name, name)))
	for name: Variant in parameters.keys():
		if not seen.has(name):
			parameters.erase(name)
	has = kept

# Where the Thing of a name is in what it has, or -1.
func _at(name: String) -> int:
	for i: int in range(has.size()):
		if Thing.name_of(has[i]) == name:
			return i
	return -1

func attr(key: String, default_value: Variant = null) -> Variant:
	if key == "":
		return default_value
	var value: Variant = data.get(key, default_value)
	return Thing.format_attr(value)

func text(key: String, default_value: String = "") -> String:
	if key == "":
		return default_value
	var value: Variant = data.get(key, default_value)
	return Lang.text(value, default_value)

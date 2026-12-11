# HasValidator — verifies that every entry of what a Thing has, its `has`
# (D9c; `inside` before D30, sw1:R16),
# by name or by whole id, names a Thing of the content or a native, as the
# catalog would build it. Catches typos (the id doesn't exist).
#
# `has` may be a map, each Thing with the fields the Thing gives it,
# `{"work": {"dc": 12}}` (J204), and a list of ids under the symbol of an
# operation of lists, `{"-": ["work"]}`: every id of it is checked the same
# way, and each field given must be one that Thing has, or one the library
# reads of every mechanic.
#
# What makes no sense in what a Thing has is a warning too (D17): a heir of
# `event`, which happens and is gone, or of `universe`, which holds a game
# and sits inside nothing, a Match too (D11a, D13a); an effect lands through an
# event, and a Thing goes in a universe with `Universe.put`.
#
# What a Thing is by role, its `is` (D31, sw1:R15), it checks too, and what is
# wrong there stops the boot, as the keys of before do: a Tag written in `has`
# ("write it in 'is'"), a Thing in `is` that is no Tag, a Tag in `is` that does
# not reach the Thing (its `reaches`, read over the Thing's chain and the Tags
# before it), an Effect that writes `lends` ("write 'has'"), and a Tag that is
# no Effect writing what only an Effect has, `turns`, `stack` or `around`.
extends Validator
class_name HasValidator

const KEY := "has"
const ROLE := "is"
# What only an Effect writes, a Tag with time and an aura (D31).
const OF_EFFECT: Array[String] = ["turns", "stack", "around"]
# The fields of every mechanic, read when it plugs in, which it need not write.
const EARS: Array[String] = ["listens", "priority"]
# What no Thing has, with why (D17): a Thing whose native's
# script is one of these, or a heir of one, as a Match is a Universe (D11a, D13a).
const NEVER_HAD: Dictionary = {
	&"event": "an event happens and is gone",
	&"universe": "a universe holds a game and sits inside nothing",
}

func validate(hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	var all_content: Array[Dictionary] = content()
	var by_name: Dictionary = things_by_name(all_content)
	for raw: Dictionary in all_content:
		issues.append_array(issues_of(raw, by_name, hub))
	return issues

## What it says of one Thing as written, `raw`, among the Things `by_name`
## (`Validator.things_by_name`).
func issues_of(raw: Dictionary, by_name: Dictionary, hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	var id: String = String(raw.get("id", "")).strip_edges().to_lower()
	if id == "":
		return issues
	for named: String in _listed(raw, KEY):
		var name: String = Thing.name_of(named)
		if not by_name.has(name) and not Drive.is_native(name):
			issues.append("Thing '%s': '%s', in its has, is no Thing" % [id, named])
			continue
		var root: Array[StringName] = hub.lineage(named) if hub != null else [] as Array[StringName]
		var never: StringName = _never_had(root.back()) if not root.is_empty() else &""
		if never != &"":
			issues.append("Thing '%s': '%s', in its has, is a heir of '%s': %s" % [id, named, never, NEVER_HAD[never]])
		else:
			issues.append_array(_fields(hub, id, named, raw.get(KEY)))
	return issues

# The ids a field of a Thing names, lowercased: the items of a list; or, of a
# map, its keys and the items of each list under the symbol of an operation of
# lists (J204).
func _listed(raw: Dictionary, field: String) -> Array[String]:
	var out: Array[String] = []
	var listed: Variant = raw.get(field, [])
	var items: Array = []
	if listed is Array:
		items = listed as Array
	elif listed is Dictionary:
		for key: Variant in (listed as Dictionary):
			var value: Variant = (listed as Dictionary)[key]
			if _operates(String(key), value):
				items.append_array(value as Array)
			else:
				items.append(key)
	for one: Variant in items:
		var id: String = String(one).strip_edges().to_lower()
		if id != "" and not out.has(id):
			out.append(id)
	return out

# Whether a key of a map of `has` is the symbol of an operation of lists
# over a list, `"-"` over `["work"]`, and not a Thing.
func _operates(key: String, value: Variant) -> bool:
	var op: ThingOperator = Content.operator(key)
	return op != null and op.handles_lists() and value is Array

# The fields a Thing gives one it has, in a map of `has`, each one that
# Thing has, or one the library reads of every mechanic (J204).
func _fields(hub: ThingHub, id: String, named: String, written: Variant) -> Array[String]:
	var out: Array[String] = []
	if not written is Dictionary:
		return out
	var given: Variant = null
	for key: Variant in (written as Dictionary):
		if String(key).strip_edges().to_lower() == named and not _operates(String(key), (written as Dictionary)[key]):
			given = (written as Dictionary)[key]
	if given == null:
		return out
	if not given is Dictionary:
		out.append("Thing '%s': '%s', in its has, takes a map of its fields" % [id, named])
		return out
	var type: ThingType = hub.resolve_type(named) if hub != null else null
	if type == null:
		return out
	for field: Variant in (given as Dictionary):
		var name: String = String(field)
		if not type.data.has(name) and not EARS.has(name):
			out.append("Thing '%s': '%s', in its has, takes %s, a field it does not have" % [id, named, name])
	return out

# Which of NEVER_HAD the native `root` is, by its script and the scripts it
# extends; &"" when none.
func _never_had(root: StringName) -> StringName:
	var born: Script = Drive.script_by_id(String(root))
	for never: StringName in NEVER_HAD:
		var base: Script = Drive.script_by_id(String(never))
		if born != null and base != null and extends_script(born, base):
			return never
	return &""

# What stops the boot in what a Thing is (D31): one line per Thing and Tag.
func stops(hub: ThingHub) -> Array[String]:
	var out: Array[String] = []
	var all_content: Array[Dictionary] = content()
	var by_name: Dictionary = things_by_name(all_content)
	for raw: Dictionary in all_content:
		out.append_array(stops_of(raw, by_name, hub))
	return out

## What stops the boot in one Thing as written, `raw`, among the Things
## `by_name` (`Validator.things_by_name`).
func stops_of(raw: Dictionary, by_name: Dictionary, hub: ThingHub) -> Array[String]:
	var out: Array[String] = []
	var id: String = String(raw.get("id", "")).strip_edges().to_lower()
	if id == "" or hub == null:
		return out
	for named: String in _listed(raw, KEY):
		if _is_tag(hub, named):
			out.append("Thing '%s': '%s', in its has, is a Tag: write it in 'is'" % [id, named])
	for named: String in _listed(raw, ROLE):
		if not by_name.has(Thing.name_of(named)) and not Drive.is_native(Thing.name_of(named)) and hub.resolve_type(named) == null:
			out.append("Thing '%s': '%s', in its is, is no Thing" % [id, named])
		elif not _is_tag(hub, named):
			out.append("Thing '%s': '%s', in its is, is no Tag: write it in 'has'" % [id, named])
	var own: Array[StringName] = hub.lineage(id)
	if not own.is_empty() and _extends(own.back(), Tag.NATIVE):
		if _extends(own.back(), "effect"):
			if raw.has("lends"):
				out.append("Thing '%s': an Effect writes 'lends': what it brings is its 'has' (D31): write 'has'" % id)
		else:
			for key: String in OF_EFFECT:
				if raw.has(key):
					out.append("Thing '%s': a Tag writes '%s', which only an Effect has, a Tag with time (D31)" % [id, key])
	elif not Validator.is_patch(raw):
		out.append_array(_reach(hub, id))
	return out

# The Tags in the `is` of the Thing `id`, as it inherits them, each that does
# not reach it: over its chain and the Tags before it.
func _reach(hub: ThingHub, id: String) -> Array[String]:
	var out: Array[String] = []
	var type: ThingType = hub.resolve_type(Thing.name_of(id))
	if type == null or type.tags.is_empty():
		return out
	var names: Array[StringName] = hub.lineage(id).duplicate()
	for tag_id: String in type.tags:
		var tag: ThingType = hub.resolve_type(Thing.name_of(tag_id))
		var reaches: Array[StringName] = Thing._names(tag.data.get(Tag.REACHES, [])) if tag != null else [] as Array[StringName]
		if not reaches.is_empty() and not reaches.any(func(one: StringName) -> bool: return names.has(one)):
			var said: Array[String] = []
			for one: StringName in reaches:
				said.append(String(one))
			out.append("Thing '%s': '%s', in its is, does not reach it: it reaches only %s" % [id, tag_id, ", ".join(said)])
		var chain: Array[StringName] = hub.lineage(tag_id)
		for at: int in range(chain.size() - 1):
			names.append(chain[at])
	return out

# Whether the Thing `named` is a Tag, an Effect among them: its chain ends at
# a native whose script is the Tag's or extends it.
func _is_tag(hub: ThingHub, named: String) -> bool:
	var root: Array[StringName] = hub.lineage(named)
	return not root.is_empty() and _extends(root.back(), Tag.NATIVE)

# Whether the native `root` is `native` or a heir of it, by their scripts.
func _extends(root: StringName, native: String) -> bool:
	var born: Script = Drive.script_by_id(String(root))
	var base: Script = Drive.script_by_id(native)
	return born != null and base != null and extends_script(born, base)

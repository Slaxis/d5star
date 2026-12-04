# InsideValidator — verifies that every entry of a Thing's `inside` (D9c),
# by name or by whole id, names a Thing of the content or a native, as the
# catalog would build it. Catches typos (the id doesn't exist).
#
# `inside` may be a map, each Thing with the fields the Thing gives it,
# `{"work": {"dc": 12}}` (J204), and a list of ids under the symbol of an
# operation of lists, `{"-": ["work"]}`: every id of it is checked the same
# way, and each field given must be one that Thing has, or one the library
# reads of every mechanic.
#
# What makes no sense inside a Thing is a warning too (D17): a heir of
# `event`, which happens and is gone, or of `universe`, which holds a game
# and sits inside nothing, a Match too (D11a, D13a); an effect lands through an
# event, and a Thing goes in a universe with `Universe.put`.
extends Validator
class_name InsideValidator

const KEY := "inside"
# The fields of every mechanic, read when it plugs in, which it need not write.
const EARS: Array[String] = ["listens", "weights", "on"]
# What never goes inside another Thing, with why (D17): a Thing whose native's
# script is one of these, or a heir of one, as a Match is a Universe (D11a, D13a).
const NEVER_INSIDE: Dictionary = {
	&"event": "an event happens and is gone",
	&"universe": "a universe holds a game and sits inside nothing",
}

func validate(hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	var all_content: Array[Dictionary] = Drive.list_all_content()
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
			issues.append("Thing '%s': '%s', inside it, is no Thing" % [id, named])
			continue
		var root: Array[StringName] = hub.lineage(named) if hub != null else [] as Array[StringName]
		var never: StringName = _never_inside(root.back()) if not root.is_empty() else &""
		if never != &"":
			issues.append("Thing '%s': '%s', inside it, is a heir of '%s': %s" % [id, named, never, NEVER_INSIDE[never]])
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

# Whether a key of a map of `inside` is the symbol of an operation of lists
# over a list, `"-"` over `["work"]`, and not a Thing.
func _operates(key: String, value: Variant) -> bool:
	var op: ThingOperator = Species.operator(key)
	return op != null and op.handles_lists() and value is Array

# The fields a Thing gives one inside it, in a map of `inside`, each one that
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
		out.append("Thing '%s': '%s', inside it, takes a map of its fields" % [id, named])
		return out
	var type: ThingType = hub.resolve_type(named) if hub != null else null
	if type == null:
		return out
	for field: Variant in (given as Dictionary):
		var name: String = String(field)
		if not type.data.has(name) and not EARS.has(name):
			out.append("Thing '%s': '%s', inside it, takes %s, a field it does not have" % [id, named, name])
	return out

# Which of NEVER_INSIDE the native `root` is, by its script and the scripts it
# extends; &"" when none.
func _never_inside(root: StringName) -> StringName:
	var born: Script = Drive.script_by_id(String(root))
	for never: StringName in NEVER_INSIDE:
		var base: Script = Drive.script_by_id(String(never))
		if born != null and base != null and extends_script(born, base):
			return never
	return &""

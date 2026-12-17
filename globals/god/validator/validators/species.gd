# SpeciesValidator — the species of the fields (D12a): for every Thing of the
# content, as its chain merges it, it warns of
#
#   - a field declared in `species` of a name that is no species, neither a
#     word of `Species.TYPES` nor a Thing heir of `species`;
#   - a value that is not of the type of its field's species, `"x": "dez"` for
#     an `int`;
#   - a species whose `type` is none of the words;
#   - of an event that declares its marks (D12b), a `{mark}` of its text, or the
#     mark its `effect.on` names, that it does not declare;
#   - a field that ends its chain in a number operation with no number below
#     it (D49), `"speed": "*0.5"` with no speed under it, which reads as a
#     text: not in `mods`, where an operation is a change, and not of a species
#     that combines on its own, as `box`, which works the operation itself.
#
# And it stops the boot (D12c, sw1:R1) for a field of a `ref` that names no
# Thing, or a Thing whose chain does not reach the `of` of its species; and
# for a field declared of a value that is no text (D20, pf:R18), `species`
# written as a field of the game, as in 0.17: the key is reserved. It never
# crashes on a value that is no text.
extends Validator
class_name SpeciesValidator

# The words of `effect.on` that are no mark.
const ON_WORDS: Array[String] = ["target", "source"]

var _filled: RegEx = RegEx.create_from_string("\\{(\\w+)\\}")

func validate(hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	var by_name: Dictionary = things_by_name(content())
	for name: String in by_name:
		var type: ThingType = hub.type_of(name)
		if type != null:
			var id: String = String((by_name[name] as Dictionary).get("id", name))
			issues.append_array(issues_of(id, type.data, hub))
			if not type.is_abstract:
				issues.append_array(pending_of(id, type.data))
	return issues

func stops(hub: ThingHub) -> Array[String]:
	var found: Array[String] = []
	var by_name: Dictionary = things_by_name(content())
	for name: String in by_name:
		var type: ThingType = hub.type_of(name)
		if type != null:
			found.append_array(broken_of(String((by_name[name] as Dictionary).get("id", name)), type.data, hub))
	return found

## The fields of a `ref` of one Thing, `id`, that point to nothing, by its
## merged `data`: no Thing has the name, or its chain does not reach the `of`.
func broken_of(id: String, data: Dictionary, hub: ThingHub) -> Array[String]:
	var found: Array[String] = []
	var declared: Variant = data.get(Species.KEY)
	if not declared is Dictionary:
		return found
	for field: Variant in (declared as Dictionary):
		var written: Variant = (declared as Dictionary)[field]
		if not (written is String or written is StringName):
			found.append("Thing '%s': '%s' declares the species of its fields, and '%s' is %s, no species: the key is reserved (0.18), rename the field" \
				% [id, Species.KEY, field, JSON.stringify(written)])
			continue
		var kind: Species = Species.find(String(written))
		var value: Variant = data.get(field)
		if kind == null or kind.type_word() != "ref" or not (value is String or value is StringName) or String(value) == "":
			continue
		var chain: Array[StringName] = hub.lineage(String(value))
		var of: String = Thing.name_of(str(kind.data.get("of", "")))
		var named: String = Thing.name_of(String(value))
		if hub.type_of(named) == null and not Drive.is_native(named):
			found.append("Thing '%s': the field '%s' names '%s', which is no Thing" % [id, field, value])
		elif of != "" and not chain.has(StringName(of)):
			found.append("Thing '%s': the field '%s' names '%s', which is no %s" % [id, field, value, of])
	return found

## What it says of one Thing, `id`, by its merged `data`.
func issues_of(id: String, data: Dictionary, hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	var chain: Array[StringName] = hub.lineage(id)
	if not chain.is_empty() and chain.back() == StringName(Species.KEY) and data.has("type") \
			and not Species.TYPES.has(str(data["type"]).strip_edges().to_lower()):
		issues.append("Species '%s': its type '%s' is none of %s" % [id, str(data["type"]), ", ".join(Species.TYPES)])
	var declared: Variant = data.get(Species.KEY)
	if declared == null:
		return issues
	if not declared is Dictionary:
		issues.append("Thing '%s': its %s is no dictionary of fields" % [id, Species.KEY])
		return issues
	if not chain.is_empty() and chain.back() == StringName(Event.NATIVE):
		issues.append_array(_marks_of(id, data, declared as Dictionary))
	for field: Variant in (declared as Dictionary):
		# A value that is no text stops the boot: `broken_of` says it.
		if not ((declared as Dictionary)[field] is String or (declared as Dictionary)[field] is StringName):
			continue
		var named: String = String((declared as Dictionary)[field])
		var kind: Species = Species.find(named)
		if kind == null:
			issues.append("Thing '%s': the field '%s' is of '%s', which is no species" % [id, field, named])
		elif data.has(field) and data[field] != null and not kind.fits(data[field]):
			issues.append("Thing '%s': the field '%s' is %s, which is no %s" % [id, field, JSON.stringify(data[field]), kind.__name__])
	return issues

## The fields of one Thing, `id`, that end its chain, its merged `data`, in a
## number operation that waits for a number (D49): what no Thing reads as a
## number. Not `mods`, where an operation is a Tag's change, and not a field of
## a species that combines on its own, which works the operation itself.
func pending_of(id: String, data: Dictionary) -> Array[String]:
	var issues: Array[String] = []
	var declared: Variant = data.get(Species.KEY)
	for field: Variant in data:
		if String(field) == Tag.MODS or Content.pending(data[field]).is_empty():
			continue
		if declared is Dictionary and ((declared as Dictionary).get(field) is String or (declared as Dictionary).get(field) is StringName):
			var kind: Species = Species.find(String((declared as Dictionary)[field]))
			if kind != null and kind.combines_on_its_own():
				continue
		issues.append("Thing '%s': the field '%s' ends its chain in \"%s\", an operation with no number below it (D49), which reads as a text" \
			% [id, field, data[field]])
	return issues

# The marks an event's text fills and its effect lands on, that it does not
# declare.
func _marks_of(id: String, data: Dictionary, declared: Dictionary) -> Array[String]:
	var issues: Array[String] = []
	var texts: Array = []
	var text: Variant = data.get("text")
	if text is Dictionary:
		texts = (text as Dictionary).values()
	elif text is String:
		texts = [text]
	var said: Dictionary = {}
	for one: Variant in texts:
		for found: RegExMatch in _filled.search_all(String(one)):
			var mark: String = found.get_string(1)
			if not declared.has(mark) and not said.has(mark):
				said[mark] = true
				issues.append("Event '%s': its text fills '{%s}', a mark it does not declare" % [id, mark])
	var effect: Variant = data.get("effect")
	if effect is Dictionary:
		var on: String = String((effect as Dictionary).get("on", "target"))
		if not ON_WORDS.has(on) and not declared.has(on):
			issues.append("Event '%s': its effect lands on '%s', a mark it does not declare" % [id, on])
	return issues

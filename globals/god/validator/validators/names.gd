# NamesValidator — the names in the tree (D60, SPEC 25): a Thing is its whole
# chain, and its name is unique only among its siblings, so a reference is a
# path that its scope finds, `light` or `polka.light`. What a Thing has and what
# it is (`has`, `is`) name Things so: one that two Things end with at the same
# distance from the Thing that wrote it finds neither, and stops the boot, with
# both, as Python stops at a name it cannot tell apart.
extends Validator
class_name NamesValidator

const FIELDS: Array[String] = ["has", "is"]

func validate(_hub: ThingHub) -> Array[String]:
	return []

func stops(_hub: ThingHub) -> Array[String]:
	var out: Array[String] = []
	for q: String in Drive.thing_names():
		var thing: Dictionary = Drive.thing(q)
		for field: String in FIELDS:
			for ref: String in _named(thing.get(field)):
				if Drive.is_native(Content.key(ref)) or Content.resolve(ref, q) != "":
					continue
				var found: Array[String] = Content.candidates(ref)
				if found.size() > 1:
					out.append("Thing '%s': '%s', in its %s, is %s: write the path that tells them apart (D60)" % [
						Content.written(q), ref, field,
						" or ".join(found.map(func(one: String) -> String: return "'%s'" % Content.written(one)))])
	return out

# The ids a `has` or an `is` names: the items of a list, or the keys of a map and
# the items of each list under the symbol of an operation of lists (J204).
static func _named(written: Variant) -> Array[String]:
	var out: Array[String] = []
	if written is Array:
		for one: Variant in (written as Array):
			if one is String or one is StringName:
				out.append(String(one))
	elif written is Dictionary:
		for key: Variant in (written as Dictionary):
			var value: Variant = (written as Dictionary)[key]
			if Content.operator(String(key)) != null and value is Array:
				out.append_array(_named(value))
			else:
				out.append(String(key))
	return out

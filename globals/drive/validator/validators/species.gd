# SpeciesValidator — the species of the fields (D12a): for every Thing of the
# content, as its chain merges it, it warns of
#
#   - a field declared in `species` of a name that is no species, neither a
#     word of `Species.TYPES` nor a Thing heir of `species`;
#   - a value that is not of the type of its field's species, `"x": "dez"` for
#     an `int`;
#   - a species whose `type` is none of the words.
extends Validator
class_name SpeciesValidator

func validate(hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	var by_name: Dictionary = things_by_name(Drive.list_all_content())
	for name: String in by_name:
		var type: ThingType = hub.type_of(name)
		if type != null:
			issues.append_array(issues_of(String((by_name[name] as Dictionary).get("id", name)), type.data, hub))
	return issues

## What it says of one Thing, `id`, by its merged `data`.
func issues_of(id: String, data: Dictionary, hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	var chain: Array[StringName] = hub.lineage(id)
	if not chain.is_empty() and chain.back() == StringName(Species.KEY) and data.has("type") \
			and not Species.TYPES.has(String(data["type"]).strip_edges().to_lower()):
		issues.append("Species '%s': its type '%s' is none of %s" % [id, String(data["type"]), ", ".join(Species.TYPES)])
	var declared: Variant = data.get(Species.KEY)
	if declared == null:
		return issues
	if not declared is Dictionary:
		issues.append("Thing '%s': its %s is no dictionary of fields" % [id, Species.KEY])
		return issues
	for field: Variant in (declared as Dictionary):
		var named: String = String((declared as Dictionary)[field])
		var kind: Species = Species.find(named)
		if kind == null:
			issues.append("Thing '%s': the field '%s' is of '%s', which is no species" % [id, field, named])
		elif data.has(field) and data[field] != null and not kind.fits(data[field]):
			issues.append("Thing '%s': the field '%s' is %s, which is no %s" % [id, field, JSON.stringify(data[field]), kind.thing_id])
	return issues

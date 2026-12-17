# StarValidator — what is written wrong in the parts of a node (StarThings, D37): for every Thing of the content that
# has a StarThing, and only for those, it makes the Thing once, as the catalog would, and asks each of its parts
# (`StarThing.problems`), with no idea of what a part is; and it says a Thing with two bodies, two parts that answer
# `node()`, where the first written mounts. A template (`abstract`) is never made, and is not asked.
extends Validator
class_name StarValidator

func validate(hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	if hub == null:
		return issues
	var done: Dictionary = {}
	for raw: Dictionary in content():
		var id: String = String(raw.get("id", "")).strip_edges().to_lower()
		var name: String = Thing.name_of(id)
		if name == "" or done.has(name) or not raw.has(HasValidator.KEY):
			continue
		done[name] = true
		var type: ThingType = hub.resolve_type(name)
		if type == null or type.is_abstract or not _has_a_part(hub, type):
			continue
		var made: Object = hub.create(name)
		if made is Thing:
			issues.append_array(issues_of(id, made as Thing))
	return issues

## What it says of `thing`, written `id`: what each of its parts finds wrong in itself, and two bodies.
func issues_of(id: String, thing: Thing) -> Array[String]:
	var issues: Array[String] = []
	var bodies: Array[String] = []
	for part: StarThing in StarThing.parts_of(thing):
		for problem: String in part.problems():
			issues.append("Thing '%s': %s" % [id, problem])
		var node: Node2D = part.node()
		if node != null:
			bodies.append(part.__name__)
			node.free()
	if bodies.size() > 1:
		issues.append("Thing '%s': has %d bodies, %s; a Thing is one node, and '%s' mounts"
			% [id, bodies.size(), ", ".join(bodies), bodies[0]])
	return issues

# Whether the Thing of `type` has a StarThing, by the chain of each Thing it has: only those are made.
func _has_a_part(hub: ThingHub, type: ThingType) -> bool:
	for named: String in type.has:
		var chain: Array[StringName] = hub.lineage(named)
		if not chain.is_empty() and chain.back() == &"star_thing":
			return true
	return false

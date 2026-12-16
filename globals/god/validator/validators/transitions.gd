# TransitionValidator — the transitions of the Flow are written right (D53,
# tcs:R9). It warns of a Transition whose mask, curve, direction or seconds are
# none the cover knows, and of a flow that names, as its own `transition` or in
# the `with` of an exit, a transition no Thing of the def `transition` is. A
# typo would otherwise fall back to nothing at the swap and say so only then.
extends Validator
class_name TransitionValidator

const DEF := "transition"
const FLOW := "flow"
# The keys of a flow that name a transition, as the Flow reads them (`Flow.TRANSITION`, `Flow.WITH`): the Flow is a
# layer above.
const OWN := "transition"
const WITH := "with"

func validate(hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	for raw: Dictionary in content():
		var written: String = String(raw.get("id", "")).strip_edges().to_lower()
		if written.begins_with(DEF + "."):
			issues.append_array(Transition.problems(written, raw))
		elif written.begins_with(FLOW + "."):
			for named: String in _named(raw):
				if not _is_transition(hub, named):
					issues.append("Thing '%s': its transition '%s' is no Thing of the def `transition`" % [written, named])
	return issues

# The transitions a flow names: its own, and the `with` of each exit of its steps.
func _named(flow: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if flow.has(OWN):
		out.append(String(flow[OWN]))
	var steps: Variant = flow.get("steps", [])
	if steps is Array:
		for step: Variant in (steps as Array):
			if not step is Dictionary:
				continue
			var exits: Variant = (step as Dictionary).get("transitions", {})
			if not exits is Dictionary:
				continue
			for key: Variant in (exits as Dictionary):
				var exit: Variant = (exits as Dictionary)[key]
				if exit is Dictionary and (exit as Dictionary).has(WITH):
					out.append(String((exit as Dictionary)[WITH]))
	return out

func _is_transition(hub: ThingHub, name: String) -> bool:
	var key: String = name.strip_edges().to_lower()
	return hub.resolve_type(key) != null and hub.lineage(key).has(StringName(DEF))

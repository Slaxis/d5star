# EarsValidator — what a Thing writes of how it hears and of where an event
# goes (D27, sw1:R9). It stops the boot at the keys of before, which no longer
# say what they said:
#
#   - `on`, the list of public channels a mechanic's Thing heard on (an `on` of
#     another Thing, or one that is no list, is the game's own field, as the
#     `"on": "every"` of a layer of the w4v3s): a Thing hears only
#     what reaches it down its tree, and a screen hears a universe on the
#     universe's channel;
#   - `weights` that name events, the heaviest first: their place is `order`
#     now, from 0, the next, to 100, the farthest.
#
# It warns of a `priority` that is no number from 0 to 100, of an `order` map
# whose places are not (an `order` that is no map, as the list of sections of
# a form of the w4v3s, is the game's own field, and `order(e)` reads no place
# in it), and
# of a `route` that is not a list of mechanics, or that a Thing which is no
# event writes.
extends Validator
class_name EarsValidator

const ON := "on"
const WEIGHTS := "weights"

func validate(hub: ThingHub) -> Array[String]:
	return check(content(), hub)

## What it warns of in `rows`, Things as the content writes them.
func check(rows: Array[Dictionary], hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	for raw: Dictionary in rows:
		var id: String = String(raw.get("id", "")).strip_edges().to_lower()
		if id == "":
			continue
		if raw.has(Thing.PRIORITY) and not _in_range(raw[Thing.PRIORITY]):
			issues.append("Thing '%s': priority %s is no number from 0 to %d" % [id, JSON.stringify(raw[Thing.PRIORITY]), Thing.ORDER_MAX])
		var order: Variant = raw.get(Thing.ORDER)
		if order is Dictionary:
			for key: Variant in (order as Dictionary):
				if not _in_range((order as Dictionary)[key]):
					issues.append("Thing '%s': the order of %s is no number from 0 to %d" % [id, key, Thing.ORDER_MAX])
		if raw.has(Event.ROUTE):
			issues.append_array(_route(id, raw[Event.ROUTE], hub))
	return issues

func stops(hub: ThingHub) -> Array[String]:
	var found: Array[String] = []
	for raw: Dictionary in content():
		var id: String = String(raw.get("id", "")).strip_edges().to_lower()
		if id == "":
			continue
		if raw.get(ON) is Array and _is_mechanic(id, hub):
			found.append("Thing '%s': `on` is gone (D27): a Thing hears what reaches it down its tree, and a screen hears a universe on Channel.of(universe.proper_name)" % id)
		var weights: Variant = raw.get(WEIGHTS)
		if weights is Dictionary and _names_events(weights as Dictionary):
			found.append("Thing '%s': `weights` of events is `order` now (D27), from 0, the next, to %d, the farthest" % [id, Thing.ORDER_MAX])
	return found

# Whether `id` is a mechanic, by its chain.
static func _is_mechanic(id: String, hub: ThingHub) -> bool:
	var chain: Array[StringName] = hub.lineage(id) if hub != null else [] as Array[StringName]
	return not chain.is_empty() and chain.back() == &"mechanic"

# Whether a map names an event, or every event.
static func _names_events(written: Dictionary) -> bool:
	for key: Variant in written:
		var text: String = String(key).strip_edges().to_lower()
		if text == String(Channel.ANY) or text.begins_with(Event.NATIVE + Thing.ID_DOT):
			return true
	return false

static func _in_range(value: Variant) -> bool:
	return (value is int or value is float) and float(value) >= 0.0 and float(value) <= float(Thing.ORDER_MAX)

# What is wrong with the `route` of `id`: a list of mechanics, on an event.
func _route(id: String, written: Variant, hub: ThingHub) -> Array[String]:
	var out: Array[String] = []
	var chain: Array[StringName] = hub.lineage(id) if hub != null else [] as Array[StringName]
	if not chain.is_empty() and chain.back() != StringName(Event.NATIVE):
		out.append("Thing '%s': writes a route and is no event" % id)
		return out
	if not written is Array:
		out.append("Thing '%s': its route is a list of mechanics, [\"Mechanic.route\"]" % id)
		return out
	for one: Variant in (written as Array):
		var named: String = String(one)
		var lineage: Array[StringName] = hub.lineage(named) if hub != null else [] as Array[StringName]
		if lineage.is_empty() or lineage.back() != &"mechanic":
			out.append("Thing '%s': '%s', in its route, is no mechanic" % [id, named])
	return out

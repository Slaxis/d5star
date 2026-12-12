# Effect — a Tag with time (J189, D31, sw1:R15, "um Effect é um Tag mais algo
# de temporalidade no contrato"): what a Tag does, its `has`, `mods`, `blocks`
# and `reaches`, while it lasts. While a Thing carries it, the Thing is it,
# `coisa.is_(&"burning")`. One instance per application. Only an Effect has
# time, `turns` and `stack`, and only it has an aura, `around`:
#
#   {
#     "id": "Effect.fortified",
#     "turns": 2,                  how many turns it lasts; -1, the default, forever
#     "stack": "renew",            when it lands again on a Thing that carries it:
#                                  renew (the default), add, or keep
#     "around": true,              it counts for the Things inside its host too,
#                                  at any depth; false, the default, its host only
#     "mods": { "defense": "+2" }, "blocks": ["job"], "reaches": ["metal"],
#     "has": ["Card.march"]        what it plugs into its host while it lasts
#   }
#
# It lands with `add`, in the `is` of its host, as an event's `effect` lands
# it; each turn of a match counts it down, and one that runs out leaves its
# host (Match). The union of what reaches a Thing, its Tags and the effects
# `around` of its hosts, is one Effect, `Thing.effect()`, which `attribute()`
# reads (Tag).
extends Tag
class_name Effect

const STACK_RENEW := "renew"
const STACK_ADD := "add"
const STACK_KEEP := "keep"
## The field of its aura.
const AROUND := "around"

## Moves each time a Thing or a Tag comes or goes: a Thing whose union, or a
## mechanic whose universe, was worked out before works it out again.
static var epoch: int = 0

# --- Data ---

## The turns it has left; -1 forever. Set when it lands, from `turns`.
var left: int = -1

# --- Tools ---

## The union of two Tags: one Effect that changes each field as both do. It
## commutes, so the order of the Tags never matters.
static func union(a: Tag, b: Tag) -> Tag:
	if a == null:
		return b
	if b == null:
		return a
	a._work()
	b._work()
	var out := Effect.new()
	out._worked = true
	out._fields = Tag._joined(a._fields, b._fields)
	for name: StringName in a._of_mechanics.keys() + b._of_mechanics.keys():
		if not out._of_mechanics.has(name):
			out._of_mechanics[name] = Tag._joined(a._of_mechanics.get(name, {}), b._of_mechanics.get(name, {}))
	out._blocks = a._blocks.merged(b._blocks)
	return out

## The union of many Tags, a list of Tags or of Effects; null for none.
static func union_of(tags: Array) -> Tag:
	var out: Tag = null
	for one: Variant in tags:
		if one is Tag:
			out = union(out, one as Tag)
	return out

## Whether it counts for the Things inside its host too, `around` (D31).
func around() -> bool:
	return bool(data.get(AROUND, false))

## One turn passes: true when it has just run out. An effect forever never does.
func tick() -> bool:
	if left < 0:
		return false
	left = maxi(0, left - 1)
	return left == 0

# --- Library ---

# It goes only on a Thing it reaches; and an effect of the same id already on
# the Thing decides, by `stack`, whether this one joins: renew gives the one
# there the turns of the longer, add puts this one on too, keep leaves the one
# there as it is.
func _joins(t: Thing) -> bool:
	if not super(t):
		return false
	var stack: String = String(data.get("stack", STACK_RENEW)).strip_edges().to_lower()
	if stack == STACK_ADD or thing_id == "":
		return true
	for there: Tag in t._is:
		if there is Effect and there.thing_id == thing_id and there != self:
			if stack == STACK_RENEW:
				var turns: int = _turns()
				var kept := there as Effect
				kept.left = -1 if turns < 0 or kept.left < 0 else maxi(kept.left, turns)
			return false
	return true

func _attached() -> void:
	left = _turns()
	super()

# The turns it lasts, as its JSON writes them.
func _turns() -> int:
	var written: Variant = data.get("turns", -1)
	return int(written) if written is int or written is float else -1

# Table — a universe of turns (J189, D11a): a Universe, with its space and its
# seeded draw, and on top of it its dice and its phases, the facts it sends in
# order on each turn.
#
#   {
#     "id": "table.match",
#     "phases": ["event.pre", "event.turn", "event.post"],
#     "dice": "dice.d5"
#   }
#
# The table runs no mechanic by itself: whatever moves in a phase is a mechanic
# that listens to the phase, and the channel calls them by their weight, the
# agenda of the table. At the end of each turn every effect on the table counts
# a turn down, and one that runs out leaves its Thing, which sends
# `effect_over`, with the name of the effect in the mark `effect`; the module
# gives that event its text.
extends Universe
class_name Table

## The fact of an effect that ran out.
const EFFECT_OVER := "effect_over"

# --- Data ---

## The die every action throws, from `dice`; the native d5*, twice, when it
## names none.
var dice: Dice = null
## The turns played.
var turn: int = 0

# --- Tools ---

## Sets the table: the universe opened (`Universe.start`), its dice, and no
## turn played. Every throw of its dice takes the universe's draw.
func start(match_seed: int) -> void:
	super(match_seed)
	turn = 0
	if dice != null:
		remove(dice)
	var named: String = String(attribute("dice", ""))
	dice = God.things.create(Thing.name_of(named)) as Dice if named != "" else null
	if dice == null:
		dice = Dice.new()
	add(dice)

## Plays one turn: each phase, in order, is a fact in its space, with the turn
## in its mark `turn`; then each effect on the table counts a turn down.
func play_turn() -> void:
	var phases: Variant = attribute("phases", [])
	for phase: Variant in (phases as Array if phases is Array else []):
		send(String(phase), { "turn": turn })
	_count_down()
	turn += 1

# --- Library ---

# Each Thing on the table, the table first, then what is inside it, at any
# depth, in the order it came; a mechanic is no Thing on the table.
func _count_down() -> void:
	var on_table: Array[Thing] = []
	_gather(self, on_table)
	for thing: Thing in on_table:
		var over: Array[Effect] = []
		for mechanic: Mechanic in thing.mechanics:
			if mechanic is Effect and (mechanic as Effect).tick():
				over.append(mechanic as Effect)
		for ran_out: Effect in over:
			thing.remove(ran_out)
			thing.send(EFFECT_OVER, { "effect": ran_out.thing_id }, thing)

static func _gather(at: Thing, out: Array[Thing]) -> void:
	out.append(at)
	for one: Thing in at.inside:
		if not one is Mechanic:
			_gather(one, out)

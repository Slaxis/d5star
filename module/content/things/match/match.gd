# Match — a universe of turns (J189, D11a), a common Thing of the library's own
# module (D13a; the Table before: "eu quero mudar o nome table, acho q faz
# sentido pro sw1 mas nao eh um bom nome generico"): a Universe, the root of
# its Things and its seeded draw, and on top of it its dice and its phases, the facts it
# sends in order on each turn. A game names its own as a heir:
#
#   {
#     "id": "Universe.match.mesa",
#     "phases": ["event.pre", "event.turn", "event.post"],
#     "dice": "Thing.dice.d5"
#   }
#
# The match runs no mechanic by itself: whatever moves in a phase is a mechanic
# that listens to the phase, and the phase goes down from the match to each,
# in the order each host gave the Things inside it (D27), the agenda of the
# match. At the end of each turn, on each Thing on it, every box that fills
# again by itself fills by its `refill` (D52, `Box.refill_all`), and then every
# effect in its `is` (D31) counts a turn down, and one that runs out leaves its
# Thing, which sends `effect_over`, with the name of the effect in the mark
# `effect`; the module gives that event its text. A mechanic finds the match it
# plays on as its universe, `universe() as Match`.
extends Universe
class_name Match

## The fact of an effect that ran out.
const EFFECT_OVER := "effect_over"

# --- Data ---

## The die every action throws, from `dice`; the native d5*, twice, when it
## names none.
var dice: Dice = null
## The turns played.
var turn: int = 0

# --- Tools ---

## Plays one turn: each phase, in order, is a fact that goes down from it, with the turn
## in its mark `turn`; then each box on the match fills by its `refill`, and each
## effect on it counts a turn down.
func play_turn() -> void:
	var phases: Variant = attribute("phases", [])
	for phase: Variant in (phases as Array if phases is Array else []):
		send(String(phase), { "turn": turn })
	_count_down()
	turn += 1

## Both sides throw its dice, with its draw: the margin is the actor's, and a
## tie goes to who resists. Null, after saying so, before it starts.
func versus(actor: int, resister: int) -> D5.Outcome:
	if dice == null:
		push_warning("Match.versus: %s has not started." % __name__)
		return null
	return dice.versus(actor, resister, rng)

## `base` and a throw of its dice against a fixed `difficulty`. Null, after
## saying so, before it starts.
func against(base: int, difficulty: int) -> D5.Outcome:
	if dice == null:
		push_warning("Match.against: %s has not started." % __name__)
		return null
	return dice.against(base, difficulty, rng)

## The roll in two steps (D51), with its dice and its draw: `base` against a
## fixed `dc` says whether it succeeds; only then `power` says how much, `prize`
## and one more per whole `step`, the die's degree when 0. Null, after saying
## so, before it starts.
func attempt(base: int, dc: int, power: int, prize: int = 1, step: int = 0) -> D5.Attempt:
	if dice == null:
		push_warning("Match.attempt: %s has not started." % __name__)
		return null
	return dice.attempt(base, dc, power, rng, prize, step)

## The roll in two steps where the other side throws too: `base` against
## `resister`, then `power` against `armor`. Null, after saying so, before it
## starts.
func attempt_versus(base: int, resister: int, power: int, armor: int, prize: int = 1,
		step: int = 0) -> D5.Attempt:
	if dice == null:
		push_warning("Match.attempt_versus: %s has not started." % __name__)
		return null
	return dice.attempt_versus(base, resister, power, armor, rng, prize, step)

# --- Library ---

# Opened as a universe (`Universe.start`), the match takes its dice and no turn
# is played, before `started`. Every throw of its dice takes the universe's draw.
func _opened() -> void:
	turn = 0
	if dice != null:
		remove(dice)
	var named: String = String(attribute("dice", ""))
	dice = God.things.create(Thing.name_of(named)) as Dice if named != "" else null
	if dice == null:
		dice = Dice.new()
	add(dice)

# The end of a turn on each Thing on the match, the match first, then what is
# inside it, at any depth, in the order it came; a mechanic is no Thing on the
# match, and a Tag is in the `is` of one: its boxes fill, then its effects
# count down.
func _count_down() -> void:
	var on_match: Array[Thing] = []
	_gather(self, on_match)
	for thing: Thing in on_match:
		Box.refill_all(thing)
		var over: Array[Effect] = []
		for tag: Tag in thing._is:
			if tag is Effect and (tag as Effect).tick():
				over.append(tag as Effect)
		for ran_out: Effect in over:
			thing.remove(ran_out)
			thing.send(EFFECT_OVER, { "effect": ran_out.__name__ }, thing)

static func _gather(at: Thing, out: Array[Thing]) -> void:
	out.append(at)
	for one: Thing in at._has:
		if not one is Mechanic:
			_gather(one, out)

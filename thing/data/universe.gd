# Universe — the Thing that holds a game (D11a, "o Universe é o agregado e o
# World é uma cena daquele Universe"): the Things of a match are inside it, at
# any depth; its space, `<its proper name>/space`, is the public channel every
# Thing put in it shares, closed when it dies; and it has the seeded draw of the
# match, `rng`. A universe sits inside nothing.
#
#   { "id": "universe.festa" }
#
# A game with no turns plays on a universe; a game of turns plays on a Table,
# a universe with phases, turns and a die. A mechanic finds the universe its
# Thing is in with `universe()`.
extends Thing
class_name Universe

# --- Data ---

## The draw of the match: whatever is drawn takes it, so the same seed plays
## the same game.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# --- Tools ---

## Opens the universe: a space of its own and the draw seeded by `match_seed`.
func start(match_seed: int) -> void:
	if space == Channel.AIR:
		space = StringName(String(proper_name) + Channel.SPACE)
	rng.seed = match_seed

## Puts a Thing in the universe: in its space, and inside `under`, or inside
## the universe itself, so that the effects of its hosts reach it (D9a).
func put(thing: Thing, under: Thing = null) -> void:
	thing.space = space
	(under if under != null else self).add(thing)

# --- Library ---

# Its space dies with it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _proper_name != &"" and space == StringName(String(_proper_name) + Channel.SPACE):
		Channel.close(space)

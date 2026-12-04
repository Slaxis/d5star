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
#
# The module names its universe in its `game.json`, `"universe": "festa"`, and
# the Game makes it and starts it at the boot (D11b). Once open, the universe
# sends the fact `started` about itself: a mechanic inside it that listens to
# `started` is the boot of the module, and a mod that puts another mechanic in
# it, or takes one out, boots differently (sw1:R6).
extends Thing
class_name Universe

## The fact a universe sends about itself once it is open: the boot of the
## module, to whoever inside it listens.
const STARTED := "started"

# --- Data ---

## The draw of the match: whatever is drawn takes it, so the same seed plays
## the same game.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# --- Tools ---

## Opens the universe: a space of its own and the draw seeded by `match_seed`;
## then it sends `started` about itself.
func start(match_seed: int) -> void:
	if space == Channel.AIR:
		space = StringName(String(proper_name) + Channel.SPACE)
	rng.seed = match_seed
	_opened()
	send(STARTED, {}, self)

## Puts a Thing in the universe: in its space, and inside `under`, or inside
## the universe itself, so that the effects of its hosts reach it (D9a).
func put(thing: Thing, under: Thing = null) -> void:
	thing.space = space
	(under if under != null else self).add(thing)

# --- Library ---

# What an heir sets up when it opens, before `started`: a Table, its dice.
func _opened() -> void:
	pass

# Its space dies with it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _proper_name != &"" and space == StringName(String(_proper_name) + Channel.SPACE):
		Channel.close(space)

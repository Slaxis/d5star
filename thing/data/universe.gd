# Universe — the Thing that holds a game (D11a, "o Universe é o agregado e o
# World é uma cena daquele Universe"): the Things of a match are inside it, at
# any depth, and it is the root their facts go down from (D27); it has the
# seeded draw of the match, `rng`. A universe sits inside nothing. A screen
# hears what happens in it on its channel, `Channel.of(universe.proper_name)`,
# where each fact that went down from it is told when its walk ends; the
# channel closes when the universe dies.
#
#   { "id": "Universe.festa" }
#
# A game with no turns plays on a universe; a game of turns plays on a Match,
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

## Opens the universe: the draw seeded by `match_seed`; then it sends `started`
## about itself.
func start(match_seed: int) -> void:
	rng.seed = match_seed
	_opened()
	send(STARTED, {}, self)

## Puts a Thing in the universe: inside `under`, or inside the universe
## itself, so that the effects of its hosts reach it (D9a) and the facts of
## the universe go down to it (D27).
func put(thing: Thing, under: Thing = null) -> void:
	(under if under != null else self).add(thing)

# --- Library ---

# What an heir sets up when it opens, before `started`: a Match, its dice.
func _opened() -> void:
	pass

# Its channel dies with it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _proper_name != &"":
		Channel.close(_proper_name)

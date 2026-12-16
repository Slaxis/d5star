# Box — a store of something, a common species of the library's own module
# (D13b, "Box (Um variable com min, max, atual e função pra encher e
# esvaziar)"): a field of it holds how much there is now and its bounds,
#
#   "species": { "vida": "box" },  "vida": { "now": 3, "max": 5 }
#
# `min` is 0 when it says none, and a box with no `max` has no top. What a box
# reads always has its `now` between its `min` and its `max` (`settle`).
#
# It combines its own way (`combine`): a number, or the text of an operation,
# written over a box goes to its `now`, so an effect of `"mods": { "vida": "+2" }`
# fills it, and `"-1"` empties it, never past its bounds; a map written over it,
# a heir's, merges key by key, so `{ "max": "+2" }` grows it. A Thing fills or
# empties a box of its own with `Box.fill` and `Box.empty`, which say how much
# went in or came out.
#
# A box that fills again by itself (D52, sw1:R21) says how much comes back each
# step, its `refill`, as a herd the hunt empties grows back:
#
#   "herd": { "now": 6, "max": 6, "refill": 1 }
#
# A step is a turn of a match, at its end, for each Thing on it (`Match`); a
# game with no turns steps a Thing's boxes on its own tick, `Box.refill_all`. A
# box never fills past its `max`, and one with no `refill` never fills again.
extends Species
class_name Box

## The key of how much there is now.
const NOW := "now"
## The key of its bottom, 0 when it says none.
const MIN := "min"
## The key of its top; none, no top.
const MAX := "max"
## The key of how much comes back each step; none, nothing does.
const REFILL := "refill"

## A box is a map, and its `refill`, when it writes one, a number: the boot
## says a box whose refill is anything else, which would never fill it.
func fits(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var back: Variant = (value as Dictionary).get(REFILL, 0)
	return back is int or back is float

## A number or an operation over a box goes to its `now`; a map merges.
func combine(base: Variant, written: Variant) -> Variant:
	if not base is Dictionary or written is Dictionary or written == null:
		return Content.merge(base, written)
	var out: Dictionary = (base as Dictionary).duplicate(true)
	out[NOW] = Content.merge(out.get(NOW, 0.0), written)
	return out

## Its `now` between its `min` and its `max`.
func settle(value: Variant) -> Variant:
	if not value is Dictionary:
		return value
	var out: Dictionary = (value as Dictionary).duplicate()
	out[NOW] = clampf(float(out.get(NOW, 0.0)), _bottom(out), _top(out))
	return out

## Puts up to `amount` in the box `field` of `thing`, never past its `max` as
## the Thing reads it, its effects too: how much went in.
static func fill(thing: Thing, field: String, amount: float) -> float:
	var kept: Variant = thing.data.get(field)
	return _put(kept as Dictionary, thing.attr(field), amount) if kept is Dictionary else 0.0

## Takes up to `amount` out of the box `field` of `thing`, never below its
## `min`: how much came out.
static func empty(thing: Thing, field: String, amount: float) -> float:
	var kept: Variant = thing.data.get(field)
	var read: Variant = thing.attr(field)
	if not kept is Dictionary or not read is Dictionary:
		return 0.0
	var now: float = float((kept as Dictionary).get(NOW, 0.0))
	var got: float = clampf(amount, 0.0, maxf(float((read as Dictionary)[NOW]) - _bottom(read), 0.0))
	if got > 0.0:
		(kept as Dictionary)[NOW] = now - got
	return got

## One step of the box `field` of `thing`: it fills by its `refill`, never
## past its `max` as the Thing reads it; how much went in.
static func refill(thing: Thing, field: String) -> float:
	var kept: Variant = thing.data.get(field)
	if not kept is Dictionary or not (kept as Dictionary).has(REFILL):
		return 0.0
	var read: Variant = thing.attr(field)
	var back: Variant = (read as Dictionary).get(REFILL) if read is Dictionary else null
	return _put(kept as Dictionary, read, float(back)) if back is int or back is float else 0.0

## One step of every box of `thing`, in the order its `species` declares them:
## each fills by its `refill`. How much went in, all of them together. What a
## match calls on each Thing on it at the end of each turn: a Thing with no box
## that fills again costs it a look at its declarations.
static func refill_all(thing: Thing) -> float:
	var declared: Variant = thing.data.get(Species.KEY)
	if not declared is Dictionary:
		return 0.0
	var put: float = 0.0
	for field: Variant in (declared as Dictionary):
		var kept: Variant = thing.data.get(field)
		if kept is Dictionary and (kept as Dictionary).has(REFILL) and thing.species_of(str(field)) is Box:
			put += refill(thing, str(field))
	return put

# Puts up to `amount` in a box, `kept` as the Thing keeps it and `read` as it
# reads it, never past the `max` it reads: how much went in.
static func _put(kept: Dictionary, read: Variant, amount: float) -> float:
	if not read is Dictionary:
		return 0.0
	var put: float = clampf(amount, 0.0, maxf(_top(read) - float((read as Dictionary)[NOW]), 0.0))
	if put > 0.0:
		kept[NOW] = float(kept.get(NOW, 0.0)) + put
	return put

static func _bottom(box: Dictionary) -> float:
	var low: Variant = box.get(MIN)
	return float(low) if low is int or low is float else 0.0

static func _top(box: Dictionary) -> float:
	var high: Variant = box.get(MAX)
	return float(high) if high is int or high is float else INF

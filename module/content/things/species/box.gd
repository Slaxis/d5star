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
extends Species
class_name Box

## The key of how much there is now.
const NOW := "now"
## The key of its bottom, 0 when it says none.
const MIN := "min"
## The key of its top; none, no top.
const MAX := "max"

## A number or an operation over a box goes to its `now`; a map merges.
func combine(base: Variant, written: Variant) -> Variant:
	if not base is Dictionary or written is Dictionary or written == null:
		return Species.merge(base, written)
	var out: Dictionary = (base as Dictionary).duplicate(true)
	out[NOW] = Species.merge(out.get(NOW, 0.0), written)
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
	var read: Variant = thing.attr(field)
	if not kept is Dictionary or not read is Dictionary:
		return 0.0
	var now: float = float((kept as Dictionary).get(NOW, 0.0))
	var put: float = clampf(amount, 0.0, maxf(_top(read) - float((read as Dictionary)[NOW]), 0.0))
	if put > 0.0:
		(kept as Dictionary)[NOW] = now + put
	return put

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

static func _bottom(box: Dictionary) -> float:
	var low: Variant = box.get(MIN)
	return float(low) if low is int or low is float else 0.0

static func _top(box: Dictionary) -> float:
	var high: Variant = box.get(MAX)
	return float(high) if high is int or high is float else INF

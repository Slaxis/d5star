# SubtractOperator: "-". Takes from a number: "-0.5" over 2 is 1.5. Over a
# text or a yes or no, the operand stands in. With nothing inherited, "-5"
# waits, as written, for a number to take 5 from (D49). A list, {"-": [...]}, loses
# each item given, every time it comes, and keeps the rest in its order
# (J204): `"has": {"-": ["shelter"]}` takes one Thing out and leaves the others.
extends ThingOperator
class_name SubtractOperator

func _init() -> void:
	on_number(_subtract)
	on(TYPE_STRING, operand_as_text)
	on(TYPE_BOOL, operand_as_bool)
	on_list(_without)

func symbol() -> String:
	return "-"

func counts(operand: float) -> PackedFloat64Array:
	return PackedFloat64Array([-operand, 1.0])

func _subtract(base: float, operand: float) -> Variant:
	return base - operand

func _without(base: Array, items: Array) -> Array:
	var kept: Array = []
	for one: Variant in base:
		if not items.has(one):
			kept.append(one)
	return kept

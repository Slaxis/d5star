# Mechanic.route.source — the event starts at the Thing that sent it, and what is inside it (D27): a thought.
extends Mechanic

func _on_sent(e: Event) -> void:
	e.later(e.source)

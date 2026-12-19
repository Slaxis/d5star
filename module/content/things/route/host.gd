# Mechanic.route.host — the event starts at the Thing that sent it, and what is inside it, and then goes to the
# host of that Thing, and what is inside it (D81): what a Thing tells of itself to the one that has it, as its
# going, `Event.self_destruct`. It goes up no further.
extends Mechanic

func _on_sent(e: Event) -> void:
	if e.source == null:
		return
	e.later(e.source)
	e.later(e.source.host)

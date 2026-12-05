# Mechanic.route.other — the event starts at the other Thing, the one it is about, its target, and what is inside
# it (D27; "about" until the author named it "other"): the
# directed message of before, `send_to`, and, with `Mechanic.route` after it, a fact its target hears first and may
# change or hold, as a Caves of Qud handler that returns false (D10c).
extends Mechanic

func _on_sent(e: Event) -> void:
	e.later(e.target)

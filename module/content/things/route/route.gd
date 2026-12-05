# Mechanic.route — where an event starts (D27, sw1:R9, "E que resolve pra onde ele vai"): a mechanic that an
# event's definition writes in its `route`, in order, each putting addresses in the event's route when it is
# sent. This one, the way an event goes when its definition writes none: its definition, where its effect lands,
# then the root of the sender's tree, from where it goes down to every Thing that listens.
#
#   { "id": "Event.attack", "route": ["Mechanic.route.other", "Mechanic.route"] }
#
# A new way to start is a heir with its script, which writes `_on_sent` with `e.later(thing)` and `e.now(thing)`:
# a heir of `route` writes its `route` whole, it does not join the one it inherits.
extends Mechanic

func _on_sent(e: Event) -> void:
	e.later(e.definition())
	e.later(e.root())

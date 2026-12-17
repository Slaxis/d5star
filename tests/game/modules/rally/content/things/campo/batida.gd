# Mechanic.batida — counts the touches its Thing hears and keeps the name of the last Thing it touched (StarThings,
# D37): what a touch of physics gives a mechanic, with no signal wired by hand.
extends Mechanic

func _on_received(e: Event) -> void:
	host.data["batidas"] = int(host.data.get("batidas", 0)) + 1
	host.data["contra"] = String(e.target.__name__) if e.target != null else "?"

# Mechanic.volante — the state of a cart (D42): it hears the command its Thing is driven by, once a frame, and keeps
# only what it accepts (`accepts`), as a state of a game would.
extends Mechanic

func _on_received(e: Event) -> void:
	host.data["comandos"] = int(host.data.get("comandos", 0)) + 1
	host.data["visto"] = Driver.only(e.data.get(Driver.ACTIONS, {}) as Dictionary, attr("accepts", []) as Array)

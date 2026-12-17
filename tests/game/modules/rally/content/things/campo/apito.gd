# Mechanic.apito — counts what enters its Thing, an area, and what leaves it (StarThings, D37).
extends Mechanic

func _on_received(e: Event) -> void:
	var key: String = "apitos" if e.is_(&"body_entered") else "saidas"
	host.data[key] = int(host.data.get(key, 0)) + 1

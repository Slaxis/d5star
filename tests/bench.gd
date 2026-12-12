# The measure of time (T18): a match of rally with no screen, TURNS turns, played RUNS times; its median is kept in
# `bench.json`, and a change that makes it more than LIMIT times slower is red. It is the proof that the Channel
# (D5, D7) does not make the library slower. The events are counted in a run of their own, so the count costs the
# timed runs nothing. Time depends on the machine: the one kept is of the author's PC.
#
#   python tools/host.py --run res://addons/d5star/tests/bench.tscn            measure, against the kept one
#   python tools/host.py --run res://addons/d5star/tests/bench.tscn record     keep this one
extends Node

const MODULE: String = "rally"
const SEED: int = 7
const TURNS: int = 20000
const RUNS: int = 5
const LIMIT: float = 1.25
const KEPT: String = "res://addons/d5star/tests/bench.json"
const PARTIDA: String = "res://addons/d5star/tests/game/modules/rally/scene/quadra/partida.gd"

func _ready() -> void:
	if not Drive.set_module(MODULE):
		print("bench: the module %s does not activate" % MODULE)
		get_tree().quit(1)
		return
	var events: int = _count()
	var times: Array[float] = []
	for _run: int in RUNS:
		var game: RefCounted = (load(PARTIDA) as Script).new()
		game.start(SEED)
		var t0: int = Time.get_ticks_usec()
		game.play(TURNS)
		times.append((Time.get_ticks_usec() - t0) / 1000.0)
	times.sort()
	var median: float = times[RUNS / 2]
	print("bench: %d turns, %d events, median %.0f ms (%.1f µs an event), runs %s" % [TURNS, events, median, median * 1000.0 / events, times])
	if OS.get_cmdline_user_args().has("record"):
		var file := FileAccess.open(KEPT, FileAccess.WRITE)
		file.store_string(JSON.stringify({ "turns": TURNS, "events": events, "median_ms": snappedf(median, 0.1),
			"godot": Engine.get_version_info()["string"], "version": _library_version() }, "  ", false) + "\n")
		print("bench: kept in ", KEPT)
		get_tree().quit(0)
		return
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(KEPT))
	if not kept is Dictionary:
		print("bench: nothing kept in %s; run with record" % KEPT)
		get_tree().quit(1)
		return
	var ratio: float = median / float(kept["median_ms"])
	print("bench: %.2f times the kept one (%s ms, %s, %d events)" % [ratio, kept["median_ms"], kept["version"], int(kept["events"])])
	if int(kept["events"]) != events:
		print("bench: the match changed (%d events, kept %d): the time is of another match" % [events, int(kept["events"])])
	get_tree().quit(1 if ratio > LIMIT else 0)

# The events of one match told on the court's channel, as the telemetry sees them (D5, D27).
func _count() -> int:
	var game: RefCounted = (load(PARTIDA) as Script).new()
	game.start(SEED)
	var space: StringName = game.court.proper_name
	var seen: Array[int] = [0]
	var count: Callable = func(_e: Event, channel: StringName) -> void:
		if channel == space:
			seen[0] += 1
	Channel.tap(count)
	game.play(TURNS)
	Channel.untap(count)
	return seen[0]

func _library_version() -> String:
	var cfg := ConfigFile.new()
	return String(cfg.get_value("plugin", "version", "")) if cfg.load("res://addons/d5star/plugin.cfg") == OK else ""

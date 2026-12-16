# Who drives a Thing (D42, tcs:R5): "pelo formalismo da maquina de estado o objeto controlado (player) nao deveria ser
# acessivel. Só os estados deveriam oferecer controles, e a transição de estados limitaria os controles"; "Control.drive
# emite eventos que são capturados pelo estado do palhaço, e o estado acessa a interface do palhaço" (Diego, 2026-12-13).
#
# A Driver is a part the Thing has (`has`), one per Thing and never a singleton, so many Things are driven at once
# (the pilots, the rival, the swarm). Once a frame `Driver.drive(thing, delta)` asks it for the command, each action
# and its value: an axis from -1 to 1, a button held, or a press that counts once. It sends the command to the Thing as
# `Event.command`, which starts at the Thing and goes down what it has, so its state hears it; and it returns it, for a
# game whose states are not yet parts of the Thing. A state sees only what it accepts (`Driver.only`). Nobody outside
# writes on the Thing.
#
# The driver of the lib's module: `Driver.keys`, the keys of each action in data; `Driver.hands`, the plain driver,
# which holds what a test or a tool presses. A game's pilot extends Driver and writes `fill`.
extends Thing
class_name Driver

## The hook a game's pilot overrides; its other methods stay its own (HookValidator, D47).
const OPEN_HOOKS: Array[String] = ["fill"]
const COMMAND := "command"
const ACTIONS := "actions"

var _held: Dictionary = {}
var _pressed: Dictionary = {}

## The driver of `host`: the first Driver it has; null when nobody drives it.
static func of(host: Thing) -> Driver:
	if host == null:
		return null
	for inside: Thing in host.has_():
		if inside is Driver:
			return inside as Driver
	return null

## The command of this frame of `host`, from its driver, sent to it as `Event.command` and returned. A muted driver,
## or none, gives an empty command, which is still sent: the state hears that nobody presses anything.
static func drive(host: Thing, delta: float) -> Dictionary:
	var command: Dictionary = {}
	var driver: Driver = of(host)
	if driver != null:
		driver.fill(command, host, delta)
		driver._spend(command)
		if bool(driver.attr("muted", false)):
			command = {}
	if host != null:
		host.send(COMMAND, { ACTIONS: command })
	return command

## The part of `command` a state accepts, the actions named in `accepts`; the others are as if nobody pressed them.
static func only(command: Dictionary, accepts: Array) -> Dictionary:
	var out: Dictionary = {}
	for action: Variant in command:
		if accepts.has(action):
			out[action] = command[action]
	return out

## Writes the value of each action this frame. The plain driver writes what was pressed and held on it.
func fill(_command: Dictionary, _host: Thing, _delta: float) -> void:
	pass

## A press of `action`, given once, in the next command.
func press(action: String) -> void:
	_pressed[action] = true

## `action` held at `value` (true for a button, -1 to 1 for an axis) until it is released.
func hold(action: String, value: Variant = true) -> void:
	_held[action] = value

func release(action: String) -> void:
	_held.erase(action)

# What was pressed and held on it, under what `fill` wrote; a press is spent.
func _spend(command: Dictionary) -> void:
	for action: Variant in _held:
		if not command.has(action):
			command[action] = _held[action]
	for action: Variant in _pressed:
		command[action] = true
	_pressed.clear()

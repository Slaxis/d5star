# Thing2D — a node of Godot that holds a Thing (StarThings, D37, tcs:R4): the plain one, a Node2D, for a Thing that
# only stands somewhere, and the place of `mount`, which every node of the shelf shares.
#
#   var node: Node2D = Thing2D.mount(God.things.create("moco"))   # the node its body gives, with its parts on it
#   Thing2D.mount(thing, MocoBody.new())                            # on a node of the game's own, that extends one
#
# The node holds the Thing (`thing`); the Thing is data and never knows its node. Who builds what is each part's:
# `mount` only asks the StarThings the Thing has, in the order it wrote them (StarThing). A node mounts on the main
# thread only, as every node of Godot; the Thing may be played on another, and what it says reaches the screen by
# its channel (D34).
#
# The shelf: Thing2D (Node2D), RigidThing2D (RigidBody2D), StaticThing2D (StaticBody2D), AreaThing2D (Area2D),
# CharacterThing2D (CharacterBody2D), LightThing2D (PointLight2D), SpriteThing2D (Sprite2D). A touch of physics
# reaches the Thing as an event, `Event.body_entered` and `Event.body_exited`, whose target is the Thing of the other
# node (null when that node holds none); a mechanic of the Thing hears it as any event, and nobody wires a signal by
# hand.
extends Node2D
class_name Thing2D

## The event of a touch that begins.
const ENTERED := "Event.body_entered"
## The event of a touch that ends.
const EXITED := "Event.body_exited"

## The Thing this node is.
var thing: Thing = null

## Mounts `thing` on a node and returns it: on `on` when given, a node of the game's own; else on the node its body
## answers (`StarThing.node`), or a Thing2D when it has no body. Each StarThing it has then puts its piece on the
## node, in the order written. Null, with an error, off the main thread or on a node that holds no Thing.
static func mount(of: Thing, on: Node2D = null) -> Node2D:
	if OS.get_thread_caller_id() != OS.get_main_thread_id():
		push_error("Thing2D.mount: '%s' mounts on the main thread only, as every node of Godot" % _named(of))
		return null
	if of == null:
		push_error("Thing2D.mount: no Thing to mount")
		return null
	var parts: Array[StarThing] = StarThing.parts_of(of)
	var root: Node2D = on
	if root == null:
		for part: StarThing in parts:
			root = part.node()
			if root != null:
				break
	if root == null:
		root = Thing2D.new()
	if not "thing" in root:
		push_error("Thing2D.mount: '%s' mounts on a node of the shelf, which holds a Thing; %s holds none"
			% [_named(of), root.get_class()])
		return null
	root.set("thing", of)
	if String(of.proper_name) != "":
		root.name = String(of.proper_name)
	for part: StarThing in parts:
		part.mount(root)
	return root

## Sets again the numbers of every part of the Thing of `node`, after the game changed a field.
static func refresh(node: Node2D) -> void:
	var held: Thing = thing_of(node)
	if held == null:
		return
	for part: StarThing in StarThing.parts_of(held):
		part.refresh(node)

## The Thing a node holds; null for a node that holds none.
static func thing_of(node: Object) -> Thing:
	if node == null or not is_instance_valid(node):
		return null
	var held: Variant = node.get("thing")
	return held as Thing if held is Thing else null

## The child of `on` a part put there, the node that holds the part; null when it put none.
static func piece_of(on: Node, part: Thing) -> Node:
	if on == null:
		return null
	for child: Node in on.get_children():
		if thing_of(child) == part:
			return child
	return null

## A touch between `node` and `other`, as Godot said it to `node`: its Thing hears `Event.body_entered`, or
## `Event.body_exited` when `entered` is false, with the Thing of `other` as the target. A StaticThing2D, which Godot
## tells nothing, hears it too, with the Thing of `node` as the target: so a platform knows who stands on it.
static func touched(node: Node, other: Node, entered: bool = true) -> void:
	var mine: Thing = thing_of(node)
	var theirs: Thing = thing_of(other)
	var id: String = ENTERED if entered else EXITED
	if mine != null:
		mine.send(id, {}, theirs)
	if theirs != null and other is StaticBody2D:
		theirs.send(id, {}, mine)

static func _named(of: Thing) -> String:
	if of == null:
		return "null"
	return String(of.proper_name) if String(of.proper_name) != "" else String(of.thing_id)

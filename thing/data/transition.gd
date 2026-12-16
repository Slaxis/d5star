# How the Flow covers the screen and uncovers it when it swaps scenes (D53, tcs:R9). The author, 2026-12-16: "eu acho a
# cortina uma transição pcs. então o flow generico tem q ter uma transição default e permitir injetar transições";
# "ja que o flow controla pros jogos / modulos, ele tb fica com essa responsa e os modulos so injetam comportamento
# eventualmente".
#
# A Transition is a Thing of a module. The Flow keeps one cover in front of everything (the HUD too), and at each swap
# asks the transition of that swap to `close` it, swaps the scene in a frame of its own (never inside the physics step
# that asked: J108 of the tcs), and asks it to `open` it. What a transition is, is data (the shader `cover.gdshader`
# draws them all):
#
#   mask       none (the whole cover at once: the fade, the cut), linear (a wipe), radial (the iris, and with
#              `aspect` < 1 the eye), split (the stage curtain), angle (the clock), pattern (the blinds), noise (the
#              dissolve), image (the grey of the Transition's own `<name>.png`, black first), slide (the cover slides in)
#   direction  where the cover travels: "left", "right", "up", "down", or an angle in degrees (0 is right, 90 down);
#              for `split`, the axis the halves close along ("left" and "right" are the same curtain)
#   center     [x, y] from 0 to 1, of `radial` and `angle`; aspect, of `radial`: 1 a circle, less a flatter ellipse
#   color      the cover's colour, "#rrggbb" or a name of Color; texture, an image of the module for its look
#   edge       how soft the border of the mask is, 0 to 1; count, the stripes of `pattern`; cells, the cells of `noise`
#   close, open, hold   seconds to cover, to uncover, and to stay shut in between
#   curve      the easing of both moves: "linear", "in", "out", "in_out"
#
# The lib brings `cut`, `fade` (the Flow's default: no transition written is a fade), `curtain`, `eye`, `iris`,
# `wipe`, `clock_wipe` and `dissolve`. A module brings its own as data; one that moves in a way the data cannot say
# writes `<name>.gd`, extends Transition and overrides `close` and `open` (its OPEN_HOOKS), which get the cover, a
# TextureRect over the whole screen, and return when the move is done.
extends Thing
class_name Transition

## The hooks a module's transition overrides; its other methods stay its own (HookValidator).
const OPEN_HOOKS: Array[String] = ["close", "open"]
## The transition of a flow that names none.
const DEFAULT := "fade"
## The shader of the cover, `cover.gdshader` of the lib's module: a module may bring its own under the same name.
const SHADER := "cover"
const MASKS: Array[String] = ["none", "linear", "radial", "split", "angle", "pattern", "noise", "image", "slide"]
const CURVES: Array[String] = ["linear", "in", "out", "in_out"]
const DIRECTIONS: Dictionary = { "left": Vector2(-1, 0), "right": Vector2(1, 0), "up": Vector2(0, -1), "down": Vector2(0, 1),
	"x": Vector2(1, 0), "y": Vector2(0, 1) }
## The cover's progress, the shader parameter: 0 open, 1 shut.
const PROGRESS := "progress"
## What a Transition with no data does: the fade.
const FALLBACK: Dictionary = { "mask": "none", "color": "black", "close": 0.25, "open": 0.25, "hold": 0.0, "edge": 0.04,
	"curve": "in_out", "aspect": 1.0, "count": 8.0, "cells": 24.0 }

static var _shader: Shader = null
static var _white: ImageTexture = null

## Covers the screen: the cover goes from where it is to shut. A module's transition overrides it.
func close(cover: TextureRect) -> void:
	dress(cover)
	await move(cover, 1.0, float(_field("close")))

## Uncovers the screen, after staying shut for `hold`. A module's transition overrides it.
func open(cover: TextureRect) -> void:
	dress(cover)
	var hold: float = float(_field("hold"))
	if hold > 0.0 and cover.is_inside_tree():
		await cover.get_tree().create_timer(hold, true).timeout
	await move(cover, 0.0, float(_field("open")))

## Puts the look of this transition on the cover: its mask, colour, texture and shape, leaving the progress as it is.
func dress(cover: TextureRect) -> void:
	var material: ShaderMaterial = cover.material as ShaderMaterial
	if material == null:
		material = ShaderMaterial.new()
		material.shader = shader()
		cover.material = material
	if cover.texture == null:
		cover.texture = white()
	material.set_shader_parameter("mask", maxi(0, MASKS.find(String(_field("mask")))))
	material.set_shader_parameter("tint", color_of(_field("color")))
	material.set_shader_parameter("direction", direction_of(_field("direction")))
	var center: Variant = _field("center")
	material.set_shader_parameter("center", Vector2(float(center[0]), float(center[1])) if center is Array and (center as Array).size() == 2 else Vector2(0.5, 0.5))
	material.set_shader_parameter("aspect", float(_field("aspect")))
	material.set_shader_parameter("edge", float(_field("edge")))
	material.set_shader_parameter("count", float(_field("count")))
	material.set_shader_parameter("cells", float(_field("cells")))
	var look: Texture2D = Drive.texture(String(_field("texture"))) if String(_field("texture")) != "" else null
	material.set_shader_parameter("has_look", look != null)
	material.set_shader_parameter("look", look)
	material.set_shader_parameter("grey", Drive.texture(thing_id) if String(_field("mask")) == "image" else null)

## Moves the cover's progress to `to` in `seconds`, with the curve of this transition; at once with no time.
func move(cover: TextureRect, to: float, seconds: float) -> void:
	var material: ShaderMaterial = cover.material as ShaderMaterial
	if material == null:
		return
	cover.visible = true
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	if seconds <= 0.0 or not cover.is_inside_tree():
		material.set_shader_parameter(PROGRESS, to)
	else:
		var tween: Tween = cover.create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.set_ease(_ease()).set_trans(Tween.TRANS_LINEAR if String(_field("curve")) == "linear" else Tween.TRANS_SINE)
		var step: Callable = func(value: float) -> void: material.set_shader_parameter(PROGRESS, value)
		tween.tween_method(step, progress_of(cover), to, seconds)
		await tween.finished
	if to <= 0.0:
		cover.visible = false
		cover.mouse_filter = Control.MOUSE_FILTER_IGNORE

## How shut the cover is, 0 open and 1 shut.
static func progress_of(cover: TextureRect) -> float:
	var material: ShaderMaterial = cover.material as ShaderMaterial
	return float(material.get_shader_parameter(PROGRESS)) if material != null and material.get_shader_parameter(PROGRESS) != null else 0.0

## A field of this transition, or the fade's when it writes none.
func _field(key: String) -> Variant:
	return attr(String(key), FALLBACK.get(String(key), ""))

func _ease() -> Tween.EaseType:
	match String(_field("curve")):
		"in":
			return Tween.EASE_IN
		"out":
			return Tween.EASE_OUT
	return Tween.EASE_IN_OUT

static func shader() -> Shader:
	if _shader == null:
		_shader = Drive.shader(SHADER)
	return _shader

## A white pixel, stretched over the screen: a TextureRect draws nothing without a texture, and the shader tints it.
static func white() -> ImageTexture:
	if _white == null:
		var image: Image = Image.create(1, 1, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(image)
	return _white

static func color_of(written: Variant) -> Color:
	var text: String = String(written) if written != null else "black"
	if text.begins_with("#") or text.is_valid_html_color():
		return Color.html(text)
	return Color.from_string(text, Color.BLACK)

static func direction_of(written: Variant) -> Vector2:
	if written is int or written is float:
		return Vector2.RIGHT.rotated(deg_to_rad(float(written)))
	return DIRECTIONS.get(String(written) if written != null else "left", Vector2(-1, 0))

## What is wrong in the data of a transition, one line each; empty when nothing is.
static func problems(label: String, data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if data.has("mask") and not MASKS.has(String(data["mask"])):
		out.append("Transition '%s': its mask '%s' is none of %s" % [label, String(data["mask"]), ", ".join(MASKS)])
	if data.has("curve") and not CURVES.has(String(data["curve"])):
		out.append("Transition '%s': its curve '%s' is none of %s" % [label, String(data["curve"]), ", ".join(CURVES)])
	if data.has("direction") and not (data["direction"] is int or data["direction"] is float or DIRECTIONS.has(String(data["direction"]))):
		out.append("Transition '%s': its direction '%s' is no angle and none of %s" % [label, str(data["direction"]), ", ".join(DIRECTIONS.keys())])
	for key: String in ["close", "open", "hold"]:
		if data.has(key) and not ((data[key] is int or data[key] is float) and float(data[key]) >= 0.0):
			out.append("Transition '%s': its %s is no number of seconds" % [label, key])
	return out

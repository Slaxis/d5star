# LightThing2D — the PointLight2D of the shelf (StarThings, D38): the light a Thing has, put on its node by the part
# `point_light`, which it holds.
extends PointLight2D
class_name LightThing2D

## The part this light is: its `point_light`.
var thing: Thing = null

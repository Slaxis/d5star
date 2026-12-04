# Tag — what a Thing is, as a Thing inside it (D9d, sw1:R3): a native with no
# hook and no data, which the content names as a heir, and puts inside what
# it marks.
#
#   { "id": "tag.metal" },
#   { "id": "thing.espada", "inside": ["tag.metal"] }
#
# `coisa.is_a(&"metal")` asks, and an effect with `"reaches": ["metal"]`
# reaches only the Things that are metal. A tag goes in and out as any Thing,
# `add` and `remove`; there is no `"tags"` shortcut. It is no mechanic: it
# hears nothing, and gives its host no field.
extends Thing
class_name Tag

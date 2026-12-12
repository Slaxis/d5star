# Species.swap — a list that a heir writes whole (D27): its value takes the place of the one it inherits, where a
# list of the content joins it. An event's `route` is of it, so a heir of an event says where it starts in full.
extends Species

func combine(base: Variant, written: Variant) -> Variant:
	return (written as Array).duplicate(true) if written is Array else Content.merge(base, written)

# ThingAssembler — given an instance and its resolved ThingType, makes
# each Thing the type says it has (D9c, D30) and puts it in, `owner.add`: a
# mechanic among them plugs in. No scene
# tree involvement.
#
# What goes inside is a Thing too, so it may hold Things of its own, and
# they go inside it the same way.
#
# A Tag is made with nothing in it: what its type says it has, it brings to
# the Thing that carries it (D31, Tag).
#
# The fields the Thing gives one it has (J204), `"has": {"work":
# {"dc": 12}}`, merge over that Thing's own data before it goes in, each
# writing over the one before, as a layer of the Mesclar does: so a
# mechanic's `listens`, `order` and `priority` may come from the Thing too.
extends RefCounted
class_name ThingAssembler

func _put_inside(owner: Thing, type: ThingType, catalog: ThingCatalog) -> void:
	if owner == null:
		return
	_put(owner, type, type.has, type.parameters, catalog, "has")
	_put(owner, type, type.tags, type.tag_parameters, catalog, "is")

# Makes each Thing of `ids`, gives it its fields, and puts it in `owner`: in its
# `has`, or, a Tag, in its `is` (D31). One that does not go in is said.
func _put(owner: Thing, type: ThingType, ids: Array[String], given: Dictionary, catalog: ThingCatalog, key: String) -> void:
	var type_id: String = type.__qualname__
	for id: String in ids:
		# By the scope of its host (D60), found when the type was resolved.
		var made: RefCounted = catalog.create(type.found.get(id, id), Content.key(type_id))
		if not made is Thing:
			Log.log(self, "warning", "ThingAssembler: '%s', in the %s of '%s', is no Thing." % [id, key, type_id])
			continue
		var thing: Thing = made as Thing
		for fields: Variant in given.get(Thing.name_of(id), []):
			thing.data = Species.merge_fields(thing.data, fields as Dictionary) if fields is Dictionary else thing.data
		if not owner.add(thing):
			Log.log(self, "warning", "ThingAssembler: '%s', in the %s of '%s', does not go in." % [id, key, type_id])

func assemble(instance: RefCounted, type: ThingType, catalog: ThingCatalog) -> RefCounted:
	if instance == null or type == null:
		return instance
	if instance is Tag:
		# A Tag has nothing of its own: it brings its `has` to the Thing that
		# carries it, when it goes on (D31).
		(instance as Tag)._brings = type.has.duplicate()
		(instance as Tag)._given = type.parameters.duplicate(true)
	elif instance is Thing:
		_put_inside(instance as Thing, type, catalog)
	return instance

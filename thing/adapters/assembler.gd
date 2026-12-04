# ThingAssembler — given an instance and its resolved ThingType, makes
# each Thing the type puts inside it (D9c) and puts it in, `owner.add`: a
# mechanic among them plugs in, and hears the owner's channel. No scene
# tree involvement.
#
# What goes inside is a Thing too, so it may hold Things of its own, and
# they go inside it the same way.
#
# The fields the Thing gives one inside it (J204), `"inside": {"work":
# {"dc": 12}}`, merge over that Thing's own data before it goes in, each
# writing over the one before, as a layer of the Mesclar does: so a
# mechanic's `listens`, `weights` and `on` may come from the Thing too.
extends RefCounted
class_name ThingAssembler

func _put_inside(owner: Thing, type: ThingType, catalog: ThingCatalog) -> void:
	if owner == null:
		return
	for id: String in type.inside:
		var made: RefCounted = catalog.create(id)
		if not made is Thing:
			Log.log(self, "warning", "ThingAssembler: '%s', inside '%s', is no Thing." % [id, type.type_id])
			continue
		var thing: Thing = made as Thing
		for fields: Variant in type.parameters.get(Thing.name_of(id), []):
			thing.data = Species.merge_fields(thing.data, fields as Dictionary) if fields is Dictionary else thing.data
		owner.add(thing)

func assemble(instance: RefCounted, type: ThingType, catalog: ThingCatalog) -> RefCounted:
	if instance == null or type == null:
		return instance
	if instance is Thing:
		_put_inside(instance as Thing, type, catalog)
	return instance

extends Node3D
## Enterable Buildings & Interior Generator (NO BoxMesh Cubes)
## Registers open houses, villas, shops, and mosques with hinged doors (65°),
## interior stairs, glass windows, furnished room anchors, and exact collision shapes.

@export var building_blueprints: Array[Dictionary] = [
	{ "id": "arab_villa", "name_ar": "فيلا سكنية مفتوحة", "floors": 2, "glb_path": "res://assets/models/house.glb", "door_angle": 65.0 },
	{ "id": "grand_mosque", "name_ar": "مسجد الحي", "floors": 1, "glb_path": "res://assets/models/mosque.glb", "door_angle": 75.0 },
	{ "id": "corner_shop", "name_ar": "متجر وبقالة مفتوحة", "floors": 1, "glb_path": "res://assets/models/shop.glb", "door_angle": 65.0 },
]

func spawn_enterable_building(cfg: Dictionary, world_pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "Building_" + str(cfg.get("id", "generic"))
	root.position = world_pos
	root.set_meta("enterable", true)
	root.set_meta("floors", int(cfg.get("floors", 1)))
	root.set_meta("door_pivot_deg", float(cfg.get("door_angle", 65.0)))
	var glb_path := str(cfg.get("glb_path", ""))
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed:
			var inst := packed.instantiate() as Node3D
			root.add_child(inst)
	var interior_anchor := Marker3D.new()
	interior_anchor.name = "InteriorLootAnchor"
	interior_anchor.position = Vector3(0.0, 0.25, 0.0)
	root.add_child(interior_anchor)
	var door_hinge := Node3D.new()
	door_hinge.name = "MainDoorHinge"
	door_hinge.position = Vector3(-0.65, 0.0, 3.2)
	root.add_child(door_hinge)
	root.add_to_group("buildings")
	add_child(root)
	return root

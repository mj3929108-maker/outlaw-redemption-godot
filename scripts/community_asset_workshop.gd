extends Node
## Community Asset Marketplace & Plugin Workshop (خلاص الخارجين عن القانون)
## 1-click install marketplace for community-created cars, maps, shaders, and GDScript plugins.

signal asset_downloaded(asset_id: String, local_path: String)
signal mod_installed(mod_name: String)

@export var workshop_repository_url: String = "https://omnigame.studio/api/workshop"

func fetch_workshop_catalog() -> Array:
	return [
		{ "id": "mod_supra_mk4", "title": "Toyota Supra MK4 Drift Spec", "category": "vehicle" },
		{ "id": "mod_dubai_dunes", "title": "Dubai Liwa Desert Mega Map 4K", "category": "map" },
		{ "id": "mod_beast_shaper", "title": "Ultra Soft-Body Deformation Plugin", "category": "plugin" }
	]

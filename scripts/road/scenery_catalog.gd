class_name SceneryCatalog
extends RefCounted
## Definitions of every roadside prop: texture, size in the world and whether
## it can be crashed into. Keeping this in one table means level layout code
## only deals with names like &"tree_pine".

## kind -> { tex, scale (world units per sprite pixel), solid }
static var _defs: Dictionary = {}


static func _ensure_loaded() -> void:
	if not _defs.is_empty():
		return
	_add(&"tree_pine", "res://assets/sprites/tree_pine.png", 2.6, true)
	_add(&"tree_oak", "res://assets/sprites/tree_oak.png", 2.6, true)
	_add(&"bush", "res://assets/sprites/bush.png", 2.0, false)
	_add(&"rock", "res://assets/sprites/rock.png", 2.0, true)
	_add(&"house_red", "res://assets/sprites/house_red.png", 3.2, true)
	_add(&"house_beige", "res://assets/sprites/house_beige.png", 3.2, true)
	_add(&"gas_station", "res://assets/sprites/gas_station.png", 3.2, true)
	_add(&"tele_pole", "res://assets/sprites/tele_pole.png", 2.0, true)
	_add(&"sign_left", "res://assets/sprites/sign_left.png", 1.8, true)
	_add(&"sign_right", "res://assets/sprites/sign_right.png", 1.8, true)
	_add(&"billboard", "res://assets/sprites/billboard.png", 2.4, true)
	# Gantries span the road: 200px * 2.0 = 400 units wide > 2 * ROAD_WIDTH (340).
	_add(&"gantry_start", "res://assets/sprites/gantry_start.png", 2.0, false)
	_add(&"gantry_finish", "res://assets/sprites/gantry_finish.png", 2.0, false)


static func _add(kind: StringName, path: String, scale: float, solid: bool) -> void:
	_defs[kind] = {"tex": load(path), "scale": scale, "solid": solid}


static func get_def(kind: StringName) -> Dictionary:
	_ensure_loaded()
	return _defs.get(kind, {})


static func has(kind: StringName) -> bool:
	_ensure_loaded()
	return _defs.has(kind)


## Half the prop's width in world units (used for placement and collisions).
static func half_width(kind: StringName) -> float:
	var d := get_def(kind)
	if d.is_empty():
		return 0.0
	return d.tex.get_width() * d.scale * 0.5

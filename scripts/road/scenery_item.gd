class_name SceneryItem
extends RefCounted
## A static roadside prop placed on a RoadSegment.

var kind: StringName
## Sideways position of the sprite's centre, in road half-widths
## (0 = road centre, +-1 = road edge, beyond = grass).
var offset: float


func _init(k: StringName = &"", o: float = 0.0) -> void:
	kind = k
	offset = o

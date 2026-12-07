class_name RoadSegment
extends RefCounted
## One slice of the highway. The whole track is a long array of these.
##
## A segment spans [index * SEGMENT_LENGTH, (index + 1) * SEGMENT_LENGTH) along
## the track (world Z). It does not store X positions: curves are produced at
## render time by accumulating `curve` values (see RoadRenderer).

var index: int = 0
## Sideways bend. Positive = road bends right. World units per segment^2.
var curve: float = 0.0
## World height at the near (y1) and far (y2) edge of the segment (hills).
var y1: float = 0.0
var y2: float = 0.0
## Alternating rumble/grass shade, flips every RoadConfig.RUMBLE_LENGTH segments.
var dark: bool = false
## Special road paint: "" (none), "start", "finish".
var marking: StringName = &""
## Roadside props on this segment (Array of SceneryItem).
var scenery: Array = []


func _init(i: int = 0) -> void:
	index = i


## Height of the road surface at `percent` (0..1) through this segment.
func height_at(percent: float) -> float:
	return lerpf(y1, y2, percent)

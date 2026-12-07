class_name Track
extends RefCounted
## The whole race course: an ordered array of RoadSegments plus race markers.
##
## Positions along the track are world Z (0 .. length()). The track wraps
## around for rendering purposes (the last segment connects to the first), so
## heights must end where they started (TrackBuilder guarantees this).

var segments: Array[RoadSegment] = []
## World Z of the start and finish lines.
var start_z: float = 0.0
var finish_z: float = 0.0
## Named regions of the track: name -> Vector2i(first_segment, last_segment).
## Used for scenery themes (e.g. &"town", &"mountain").
var zones: Dictionary = {}


func segment_count() -> int:
	return segments.size()


func length() -> float:
	return segments.size() * RoadConfig.SEGMENT_LENGTH


## Wrap any Z into 0..length().
func wrap_z(z: float) -> float:
	return fposmod(z, length())


func find_segment(z: float) -> RoadSegment:
	var i := int(floor(wrap_z(z) / RoadConfig.SEGMENT_LENGTH))
	return segments[i % segments.size()]


## Fraction (0..1) of the way through the segment that contains z.
func segment_percent(z: float) -> float:
	return fposmod(z, RoadConfig.SEGMENT_LENGTH) / RoadConfig.SEGMENT_LENGTH


## Road surface height at world Z (smoothly interpolated).
func height_at(z: float) -> float:
	return find_segment(z).height_at(segment_percent(z))


func curve_at(z: float) -> float:
	return find_segment(z).curve


## Name of the zone containing segment `index`, or &"country" by default.
func zone_of(index: int) -> StringName:
	for zone_name in zones:
		var r: Vector2i = zones[zone_name]
		if index >= r.x and index <= r.y:
			return zone_name
	return &"country"

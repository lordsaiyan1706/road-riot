class_name TrackBuilder
extends RefCounted
## Builds a Track from simple, readable "road pieces".
##
## Each piece has three phases: ENTER (curve/hill eases in), HOLD (constant),
## LEAVE (eases out). Easing avoids sudden kinks in curves and slopes.
##
##   add_road(enter, hold, leave, curve, hill)
##     curve: sideways bend strength (RoadConfig.CURVE_*), negative = left
##     hill : height change in world units over the piece (+ up, - down)

var _track := Track.new()
var _segments: Array[RoadSegment] = []


func _last_y() -> float:
	return 0.0 if _segments.is_empty() else _segments[-1].y2


func _add_segment(curve: float, y: float) -> void:
	var seg := RoadSegment.new(_segments.size())
	seg.curve = curve
	seg.y1 = _last_y()
	seg.y2 = y
	seg.dark = int(seg.index / RoadConfig.RUMBLE_LENGTH) % 2 == 1
	_segments.append(seg)


static func _ease_in(a: float, b: float, t: float) -> float:
	return a + (b - a) * pow(t, 2.0)


static func _ease_out(a: float, b: float, t: float) -> float:
	return a + (b - a) * (1.0 - pow(1.0 - t, 2.0))


static func _ease_in_out(a: float, b: float, t: float) -> float:
	return a + (b - a) * ((-cos(t * PI) / 2.0) + 0.5)


func add_road(enter: int, hold: int, leave: int, curve: float, hill: float) -> TrackBuilder:
	var start_y := _last_y()
	var end_y := start_y + hill
	var total := float(enter + hold + leave)
	for n in enter:
		_add_segment(_ease_in(0.0, curve, n / float(enter)), _ease_in_out(start_y, end_y, (n + 1) / total))
	for n in hold:
		_add_segment(curve, _ease_in_out(start_y, end_y, (enter + n + 1) / total))
	for n in leave:
		_add_segment(_ease_out(curve, 0.0, n / float(leave)), _ease_in_out(start_y, end_y, (enter + hold + n + 1) / total))
	return self


func straight(length: int, hill: float = 0.0) -> TrackBuilder:
	var e := length / 4
	return add_road(e, length - 2 * e, e, 0.0, hill)


func curve(length: int, strength: float, hill: float = 0.0) -> TrackBuilder:
	var e := length / 4
	return add_road(e, length - 2 * e, e, strength, hill)


## Gentle up-down bumps on a straight.
func rolling_hills(length: int, height: float) -> TrackBuilder:
	var q := length / 4 # four bumps, each q segments long
	for sign in [1.0, -1.0, 1.0, -1.0]:
		add_road(q / 4, q - 2 * (q / 4), q / 4, 0.0, height * sign)
	return self


## S-bend: left then right (or vice versa).
func s_bend(length: int, strength: float, hill: float = 0.0) -> TrackBuilder:
	curve(length / 2, strength, hill / 2.0)
	curve(length / 2, -strength, hill / 2.0)
	return self


## Bring the road back to height 0 so the looped track has no step.
func flatten(length: int) -> TrackBuilder:
	return add_road(length / 4, length / 2, length / 4, 0.0, -_last_y())


## Finalise: mark start and finish lines and return the Track.
## start_index / finish_index are segment indices.
func build(start_index: int, finish_index: int) -> Track:
	_track.segments = _segments
	start_index = clampi(start_index, 0, _segments.size() - 1)
	finish_index = clampi(finish_index, 0, _segments.size() - 1)
	for i in 2:
		_segments[start_index + i].marking = &"start"
		_segments[finish_index + i].marking = &"finish"
	_track.start_z = start_index * RoadConfig.SEGMENT_LENGTH
	_track.finish_z = finish_index * RoadConfig.SEGMENT_LENGTH
	return _track


## Mark the following pieces as belonging to a named zone.
func begin_zone(zone_name: StringName) -> TrackBuilder:
	_track.zones[zone_name] = Vector2i(_segments.size(), _segments.size())
	return self


func end_zone(zone_name: StringName) -> TrackBuilder:
	var r: Vector2i = _track.zones[zone_name]
	_track.zones[zone_name] = Vector2i(r.x, _segments.size() - 1)
	return self


func segment_count() -> int:
	return _segments.size()


## The MVP race course: "Sierra Highway". About 3,100 segments (~620,000 units)
## from start to finish, which is ~100 seconds at a good racing pace.
static func build_race_track() -> Track:
	var b := TrackBuilder.new()
	var E := RoadConfig.CURVE_EASY
	var M := RoadConfig.CURVE_MEDIUM
	var H := RoadConfig.CURVE_HARD
	var lo := RoadConfig.HILL_LOW
	var md := RoadConfig.HILL_MEDIUM
	var hi := RoadConfig.HILL_HIGH

	# --- run-up before the start line (racers line up here) ---
	b.straight(40)
	var start_index := b.segment_count() - 10
	# --- section 1: countryside warm-up ---
	b.straight(120)
	b.curve(100, E)
	b.straight(60, lo)
	b.curve(120, -M, -lo)
	b.rolling_hills(200, lo)
	# --- section 2: into the hills ---
	b.curve(140, M, md)
	b.straight(80, md)
	b.curve(100, -H)
	b.straight(60, -md)
	b.s_bend(200, M, -md)
	b.curve(120, E, hi)
	b.straight(100, -hi)
	# --- section 3: small town (flat, straight-ish, good for fighting) ---
	b.flatten(60)
	b.begin_zone(&"town")
	b.straight(220)
	b.curve(80, -E)
	b.straight(120)
	b.end_zone(&"town")
	# --- section 4: mountain pass ---
	b.begin_zone(&"mountain")
	b.curve(120, H, hi)
	b.curve(120, -H, md)
	b.straight(80, -md)
	b.s_bend(160, H)
	b.curve(140, M, -hi)
	b.rolling_hills(240, md)
	b.end_zone(&"mountain")
	# --- section 5: final stretch ---
	b.curve(100, -M, lo)
	b.straight(80, -lo)
	b.s_bend(200, E)
	b.flatten(80)
	b.straight(160)
	var finish_index := b.segment_count()
	# --- run-off after the finish, then return to height 0 for looping ---
	b.straight(300)
	b.flatten(40)
	return b.build(start_index, finish_index)

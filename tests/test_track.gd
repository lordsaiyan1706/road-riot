extends TestCase

var track := TrackBuilder.build_race_track()


func test_track_has_segments_and_markers() -> void:
	check(track.segment_count() > 2000, "track should be long, has %d segments" % track.segment_count())
	check(track.start_z < track.finish_z, "start must come before finish")
	check(track.find_segment(track.start_z).marking == &"start", "start segment marked")
	check(track.find_segment(track.finish_z).marking == &"finish", "finish segment marked")


func test_race_duration_is_90_to_120_seconds() -> void:
	# Assume an average race pace of ~85% of top speed.
	var distance := track.finish_z - track.start_z
	var seconds := distance / (RoadConfig.MAX_SPEED * 0.85)
	check(seconds >= 90.0 and seconds <= 120.0, "race should take 90-120 s, estimate %.1f s" % seconds)


func test_heights_are_continuous() -> void:
	var segs := track.segments
	for i in range(1, segs.size()):
		if absf(segs[i].y1 - segs[i - 1].y2) > 0.001:
			check(false, "height step between segment %d and %d" % [i - 1, i])
			return
	check_near(segs[-1].y2, segs[0].y1, 0.5, "track must loop back to its starting height")


func test_slopes_are_not_too_steep() -> void:
	var worst := 0.0
	for s in track.segments:
		worst = maxf(worst, absf(s.y2 - s.y1))
	# More than ~40% of a segment length per segment looks broken.
	check(worst < RoadConfig.SEGMENT_LENGTH * 0.4, "steepest slope %.1f units/segment" % worst)


func test_find_segment_wraps() -> void:
	var L := track.length()
	check(track.find_segment(-1.0).index == track.segment_count() - 1, "negative z wraps to last segment")
	check(track.find_segment(L + 1.0).index == 0, "z past the end wraps to first segment")
	check(track.find_segment(RoadConfig.SEGMENT_LENGTH * 5.5).index == 5, "find_segment basic lookup")


func test_height_interpolation() -> void:
	var s := track.segments[500]
	var z := 500 * RoadConfig.SEGMENT_LENGTH + RoadConfig.SEGMENT_LENGTH * 0.5
	check_near(track.height_at(z), (s.y1 + s.y2) * 0.5, 0.01, "height halfway through a segment")


func test_track_has_curves_in_both_directions_and_hills() -> void:
	var left := false
	var right := false
	var max_h := 0.0
	for s in track.segments:
		left = left or s.curve <= -RoadConfig.CURVE_MEDIUM
		right = right or s.curve >= RoadConfig.CURVE_MEDIUM
		max_h = maxf(max_h, absf(s.y1))
	check(left and right, "needs strong left and right curves")
	check(max_h >= RoadConfig.HILL_MEDIUM, "needs real hills, max height %.0f" % max_h)


func test_zones_exist() -> void:
	check(track.zones.has(&"town"), "town zone")
	check(track.zones.has(&"mountain"), "mountain zone")
	var town: Vector2i = track.zones[&"town"]
	check(track.zone_of(town.x + 1) == &"town", "zone_of finds town")
	check(track.zone_of(0) == &"country", "default zone is country")

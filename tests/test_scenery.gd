extends TestCase

var track: Track


func _init() -> void:
	track = TrackBuilder.build_race_track()
	SceneryPlacer.decorate(track)


func test_all_scenery_kinds_have_textures() -> void:
	for s in track.segments:
		for item: SceneryItem in s.scenery:
			if not SceneryCatalog.has(item.kind) or SceneryCatalog.get_def(item.kind).tex == null:
				check(false, "missing sprite for %s" % item.kind)
				return


func test_scenery_is_off_the_asphalt() -> void:
	for s in track.segments:
		for item: SceneryItem in s.scenery:
			if String(item.kind).begins_with("gantry"):
				continue
			var inner_edge := absf(item.offset) - SceneryCatalog.half_width(item.kind) / RoadConfig.ROAD_WIDTH
			if inner_edge < 1.0:
				check(false, "%s at segment %d overlaps the road (inner edge %.2f)" % [item.kind, s.index, inner_edge])
				return


func test_one_start_and_one_finish_gantry() -> void:
	var starts := 0
	var finishes := 0
	for s in track.segments:
		for item: SceneryItem in s.scenery:
			starts += int(item.kind == &"gantry_start")
			finishes += int(item.kind == &"gantry_finish")
	check(starts == 1, "expected 1 start gantry, found %d" % starts)
	check(finishes == 1, "expected 1 finish gantry, found %d" % finishes)


func test_curve_signs_on_outside_of_curves() -> void:
	var signs := 0
	for s in track.segments:
		for item: SceneryItem in s.scenery:
			if item.kind == &"sign_right":
				signs += 1
				check(item.offset < 0.0, "right-curve sign should be on the left (outside)")
			elif item.kind == &"sign_left":
				signs += 1
				check(item.offset > 0.0, "left-curve sign should be on the right (outside)")
	check(signs >= 20, "expected many curve signs, found %d" % signs)


func test_town_has_buildings() -> void:
	var r: Vector2i = track.zones[&"town"]
	var houses := 0
	for i in range(r.x, r.y + 1):
		for item: SceneryItem in track.segments[i].scenery:
			if String(item.kind).begins_with("house") or item.kind == &"gas_station":
				houses += 1
	check(houses >= 10, "town should have buildings, found %d" % houses)

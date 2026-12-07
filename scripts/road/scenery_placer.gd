class_name SceneryPlacer
extends RefCounted
## Decorates a Track with roadside props according to each zone's theme.
## Uses a fixed random seed, so the same track always looks the same.

## Gap between the road edge and the nearest edge of a prop (road half-widths).
const EDGE_MARGIN := 0.25

var _rng := RandomNumberGenerator.new()
var _track: Track


static func decorate(track: Track, seed_value: int = 1337) -> void:
	var p := SceneryPlacer.new()
	p._track = track
	p._rng.seed = seed_value
	p._place_race_gantries()
	p._place_curve_signs()
	p._place_themed_props()


## Put a prop beside the road on `side` (-1 left, +1 right). `extra` pushes it
## further out. The offset keeps the whole sprite off the asphalt.
func _place_side(index: int, kind: StringName, side: int, extra: float = 0.0) -> void:
	var seg := _track.segments[index % _track.segment_count()]
	var hw := SceneryCatalog.half_width(kind) / RoadConfig.ROAD_WIDTH
	seg.scenery.append(SceneryItem.new(kind, side * (1.0 + EDGE_MARGIN + hw + extra)))


func _place_race_gantries() -> void:
	for seg in _track.segments:
		if seg.marking == &"start" and seg.scenery.is_empty():
			seg.scenery.append(SceneryItem.new(&"gantry_start", 0.0))
		elif seg.marking == &"finish" and seg.scenery.is_empty():
			seg.scenery.append(SceneryItem.new(&"gantry_finish", 0.0))
		# only the first of each marking pair needs the gantry
	for seg in _track.segments:
		if seg.index > 0 and _track.segments[seg.index - 1].marking == seg.marking and seg.marking != &"":
			seg.scenery.clear()


## Chevron warning signs on the OUTSIDE of every significant curve.
func _place_curve_signs() -> void:
	var segs := _track.segments
	var threshold := RoadConfig.CURVE_EASY * 0.9
	for i in range(1, segs.size()):
		var was := absf(segs[i - 1].curve) >= threshold
		var now := absf(segs[i].curve) >= threshold
		if now and not was:
			var dir := signf(segs[i].curve)
			var kind := &"sign_right" if dir > 0 else &"sign_left"
			for k in 4:
				var idx := i - 12 + k * 6
				if idx > 0:
					_place_side(idx, kind, -int(dir), 0.05)


func _place_themed_props() -> void:
	var count := _track.segment_count()
	var gas_placed := false
	for i in count:
		var seg := _track.segments[i]
		if seg.marking != &"":
			continue
		var zone := _track.zone_of(i)
		match zone:
			&"town":
				if i % 9 == 0:
					var side := 1 if (i / 9) % 2 == 0 else -1
					if not gas_placed and i > _track.zones[&"town"].x + 60:
						_place_side(i, &"gas_station", side, 0.1)
						gas_placed = true
					else:
						var kind := &"house_red" if _rng.randf() < 0.5 else &"house_beige"
						_place_side(i, kind, side, _rng.randf_range(0.05, 0.4))
				if i % 9 == 4:
					_place_side(i, &"tele_pole", 1 if (i / 9) % 2 == 1 else -1, 0.05)
			&"mountain":
				if i % 3 == 0:
					_place_side(i, &"tree_pine", -1 if _rng.randf() < 0.5 else 1, _rng.randf_range(0.0, 1.6))
				if i % 11 == 5:
					_place_side(i, &"rock", -1 if _rng.randf() < 0.5 else 1, _rng.randf_range(0.0, 0.5))
			_:
				# countryside: mixed trees, bushes, telephone poles, billboards
				if i % 14 == 0:
					_place_side(i, &"tele_pole", 1, 0.0)
				if i % 4 == 2 and _rng.randf() < 0.85:
					var kind := &"tree_oak" if _rng.randf() < 0.55 else &"tree_pine"
					_place_side(i, kind, -1 if _rng.randf() < 0.5 else 1, _rng.randf_range(0.1, 2.0))
				if i % 5 == 3 and _rng.randf() < 0.6:
					_place_side(i, &"bush", -1 if _rng.randf() < 0.5 else 1, _rng.randf_range(0.0, 1.0))
				if i % 260 == 130:
					_place_side(i, &"billboard", -1, 0.2)

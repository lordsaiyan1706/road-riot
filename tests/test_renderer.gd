extends TestCase
## Smoke test + CPU benchmark: runs the real RoadView scene for many frames
## at many places on the track and checks it draws and stays fast.

var _view: RoadView


func test_road_view_renders_along_whole_track() -> void:
	_view = load("res://scenes/road/road_view.tscn").instantiate()
	tree.root.add_child(_view)
	await tree.process_frame
	var track := _view.track
	var worst_usec := 0
	var total_usec := 0
	var frames := 0
	var min_segments := 100000
	var max_sprites := 0
	var bb_calls := [0]
	# A dummy dynamic billboard source, as the player / AI will use later.
	var tex: Texture2D = load("res://assets/sprites/bush.png")
	_view.add_billboard_source(func(out: Array) -> void:
		bb_calls[0] += 1
		var b := Billboard.new()
		b.texture = tex
		b.z = _view.camera_z + RoadConfig.PLAYER_DISTANCE * 3.0
		out.append(b))
	var step := track.length() / 120.0
	for i in 120:
		_view.camera_z = i * step
		_view.camera_x = sin(i * 0.3) * RoadConfig.ROAD_WIDTH
		await tree.process_frame
		await tree.process_frame
		var r := _view.renderer
		if i > 2:
			worst_usec = maxi(worst_usec, r.stat_draw_usec)
			total_usec += r.stat_draw_usec
			frames += 1
		min_segments = mini(min_segments, r.stat_segments_drawn)
		max_sprites = maxi(max_sprites, r.stat_sprites_drawn)
	var avg_ms := total_usec / 1000.0 / frames
	print("       renderer CPU: avg %.2f ms, worst %.2f ms per frame; min %d segments, max %d sprites" % [
		avg_ms, worst_usec / 1000.0, min_segments, max_sprites])
	check(min_segments >= 15, "should always see some road (min %d segments)" % min_segments)
	check(max_sprites > 10, "scenery sprites should be drawn")
	check(bb_calls[0] > 100, "billboard sources are polled every frame")
	# Generous desktop budget; a phone CPU is ~3-5x slower and has 16.6 ms per frame.
	check(avg_ms < 3.0, "renderer too slow: %.2f ms" % avg_ms)


func cleanup() -> void:
	if is_instance_valid(_view):
		_view.queue_free()

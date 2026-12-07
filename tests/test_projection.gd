extends TestCase


func test_player_ground_point_is_one_to_one_scale() -> void:
	# A point on flat ground at the player's distance (camera is CAMERA_HEIGHT up).
	var p := RoadCamera.project(0.0, -RoadConfig.CAMERA_HEIGHT, RoadConfig.PLAYER_DISTANCE, 480.0)
	check_near(p.z, 1.0, 0.0001, "1 world unit should be 1 pixel at the player's distance")
	check_near(p.x, 240.0, 0.0001, "road centre projects to screen centre")
	var expected_y := RoadConfig.HORIZON_Y + RoadConfig.CAMERA_HEIGHT
	check_near(p.y, expected_y, 0.0001, "player's ground row")
	check(expected_y < 270.0 and expected_y > 200.0, "player sits near the bottom of a 270px screen")


func test_far_points_converge_to_horizon() -> void:
	var p := RoadCamera.project(500.0, -RoadConfig.CAMERA_HEIGHT, 1.0e7, 480.0)
	check_near(p.y, RoadConfig.HORIZON_Y, 0.1, "very far ground approaches the horizon")
	check_near(p.x, 240.0, 0.1, "very far points approach the vanishing point")


func test_scale_halves_with_double_distance() -> void:
	var a := RoadCamera.project(0, 0, 1000.0, 480.0)
	var b := RoadCamera.project(0, 0, 2000.0, 480.0)
	check_near(a.z / b.z, 2.0, 0.0001, "perspective scale is 1/z")


func test_road_fits_screen_at_player() -> void:
	# The asphalt should be narrower than the 480px screen at the player.
	var half_px := RoadConfig.ROAD_WIDTH * RoadConfig.FOCAL / RoadConfig.PLAYER_DISTANCE
	check(half_px * 2.0 < 480.0 and half_px * 2.0 > 240.0, "road width at player %d px" % int(half_px * 2.0))

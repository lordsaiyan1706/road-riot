extends Node
## PHASE 1 TEST SCENE: fly the camera down the highway to check the renderer.
##
## Controls: Up/W accelerate, Down/S brake, Left/Right (A/D) move sideways.
## There is no motorcycle yet (phase 2) - this only moves the camera.

@onready var road_view: RoadView = $RoadView
@onready var label: Label = $DebugLayer/DebugLabel

var speed := 0.0
var x := 0.0 # sideways, in road half-widths
var _autodrive := false
var _fps_smooth := 60.0


func _ready() -> void:
	_autodrive = DebugCapture.has_flag("autodrive")
	var start_z := float(DebugCapture.get_arg("start-z", "-1"))
	if start_z >= 0.0:
		road_view.camera_z = start_z
	if _autodrive:
		speed = RoadConfig.MAX_SPEED * 0.8


func _process(delta: float) -> void:
	if _autodrive:
		speed = RoadConfig.MAX_SPEED * 0.8
		x = lerpf(x, 0.0, delta)
	else:
		var accel := RoadConfig.MAX_SPEED / 4.0
		if Input.is_action_pressed("accelerate"):
			speed += accel * delta
		elif Input.is_action_pressed("brake"):
			speed -= accel * 2.0 * delta
		else:
			speed -= accel * 0.3 * delta
		speed = clampf(speed, 0.0, RoadConfig.MAX_SPEED)
		x += Input.get_axis("steer_left", "steer_right") * 2.0 * delta
		x = clampf(x, -2.5, 2.5)

	road_view.camera_z += speed * delta
	road_view.camera_x = x * RoadConfig.ROAD_WIDTH

	_fps_smooth = lerpf(_fps_smooth, Engine.get_frames_per_second(), 0.05)
	var track := road_view.track
	var seg := track.find_segment(road_view.camera_z + RoadConfig.PLAYER_DISTANCE)
	label.text = "PHASE 1 ROAD TEST   %d MPH\nseg %d/%d  zone %s  curve %.2f  h %d\ndrawn %d segs %d sprites  %d fps" % [
		int(speed / RoadConfig.UNITS_PER_MPH), seg.index, track.segment_count(),
		track.zone_of(seg.index), seg.curve, int(seg.y1),
		road_view.renderer.stat_segments_drawn, road_view.renderer.stat_sprites_drawn, int(_fps_smooth)]

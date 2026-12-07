class_name RoadView
extends Node2D
## Self-contained pseudo-3D world view: backdrop + road renderer.
##
## Other systems (player, AI, race) only need to:
##   - set `camera_z` / `camera_x` each frame (usually following the player)
##   - register billboard sources via `add_billboard_source()`
## RoadView takes care of everything visual about the road.

@onready var backdrop: ParallaxBackdrop = $Backdrop
@onready var renderer: RoadRenderer = $Renderer

var track: Track

## Where the camera is. Set these, the view follows.
var camera_z: float = 0.0
## Sideways camera position in world units.
var camera_x: float = 0.0

var _last_z: float = 0.0


func _ready() -> void:
	if track == null:
		track = TrackBuilder.build_race_track()
		SceneryPlacer.decorate(track)
	renderer.track = track
	camera_z = track.start_z - RoadConfig.PLAYER_DISTANCE
	_last_z = camera_z


func add_billboard_source(source: Callable) -> void:
	renderer.billboard_sources.append(source)


func _process(delta: float) -> void:
	var moved := camera_z - _last_z
	# handle wrap-around of the looping track
	if absf(moved) > track.length() * 0.5:
		moved -= signf(moved) * track.length()
	camera_z = track.wrap_z(camera_z)
	_last_z = camera_z
	renderer.camera.z = camera_z
	renderer.camera.x = camera_x
	var player_z := camera_z + RoadConfig.PLAYER_DISTANCE
	backdrop.advance(track.curve_at(player_z), moved / RoadConfig.SEGMENT_LENGTH,
		track.height_at(player_z), delta)

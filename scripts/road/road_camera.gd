class_name RoadCamera
extends RefCounted
## The virtual camera that the road is projected through.
##
## The camera sits PLAYER_DISTANCE behind the player and CAMERA_HEIGHT above
## the road under the player, looking straight down the track.

## Sideways camera position in world units (normally player_x * ROAD_WIDTH).
var x: float = 0.0
## Position along the track (world Z).
var z: float = 0.0
## Camera height in world units; set by the renderer each frame.
var y: float = 0.0


## Project a camera-relative point to the screen.
## Returns Vector3(screen_x, screen_y, scale) where scale = pixels per world unit.
static func project(rel_x: float, rel_y: float, rel_z: float, screen_w: float) -> Vector3:
	var s := RoadConfig.FOCAL / rel_z
	return Vector3(screen_w * 0.5 + s * rel_x, RoadConfig.HORIZON_Y - s * rel_y, s)

class_name RoadConfig
extends RefCounted
## Shared constants for the pseudo-3D world. All distances are WORLD UNITS.
##
## The numbers are chosen so that at the player's distance from the camera,
## 1 world unit == 1 screen pixel. That means the player's motorcycle sprite
## (and anything beside it) is drawn at exactly 1:1 scale: perfectly crisp.

## Length of one road segment along the track.
const SEGMENT_LENGTH := 200.0
## Segments per alternating light/dark rumble stripe.
const RUMBLE_LENGTH := 3
## HALF width of the asphalt. Road x offset -1..+1 maps to -ROAD_WIDTH..+ROAD_WIDTH.
const ROAD_WIDTH := 170.0
## Number of lanes across the full road (2 in each direction).
const LANES := 4

## Camera height above the road surface.
const CAMERA_HEIGHT := 150.0
## Focal length in pixels (field of view ~100 degrees on a 480px wide screen).
const FOCAL := 200.0
## Distance from camera to the player. FOCAL / PLAYER_DISTANCE == 1 -> 1:1 sprites.
const PLAYER_DISTANCE := 200.0
## Screen row (in pixels) of the horizon for flat ground.
const HORIZON_Y := 98.0
## How many segments ahead are drawn.
const DRAW_DISTANCE := 220

## Curve strengths (see TrackBuilder).
const CURVE_EASY := 1.5
const CURVE_MEDIUM := 3.0
const CURVE_HARD := 5.0
## Hill heights in world units.
const HILL_LOW := 250.0
const HILL_MEDIUM := 600.0
const HILL_HIGH := 1400.0

## Top speed (world units / second) and conversion to the speedometer.
const MAX_SPEED := 7200.0
const UNITS_PER_MPH := 48.0 # 7200 u/s ~= 150 mph

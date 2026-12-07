class_name ParallaxBackdrop
extends Node2D
## Sky gradient, drifting clouds and two scrolling mountain/hill layers.
##
## Layers scroll sideways when the road CURVES (not when you steer), exactly
## like 16-bit racers: turning right makes the scenery slide left. Each layer
## moves at a different speed (`PARALLAX`), which creates the depth illusion.

const TEX_MOUNTAINS := preload("res://assets/sprites/bg_mountains.png")
const TEX_HILLS := preload("res://assets/sprites/bg_hills.png")
const TEX_CLOUDS := [
	preload("res://assets/sprites/cloud_a.png"),
	preload("res://assets/sprites/cloud_b.png"),
	preload("res://assets/sprites/cloud_c.png"),
]

## Sky bands from top to horizon (Genesis-style hard colour bands with a
## dithered row between each pair).
const SKY_BANDS := [
	Color8(52, 87, 172), Color8(52, 116, 206), Color8(87, 144, 206),
	Color8(116, 172, 230), Color8(144, 196, 238), Color8(206, 222, 238),
]
const COL_GROUND := Color8(52, 144, 52)

## Pixels a layer scrolls per segment travelled for curve strength 1.0.
const CURVE_SCROLL := 2.5
const PARALLAX := {"clouds": 0.25, "mountains": 0.5, "hills": 1.0}
## How much the hill/mountain line sinks as the camera climbs (pixels / world unit).
const HEIGHT_SINK := 0.012

var scroll_clouds := 0.0
var scroll_mountains := 0.0
var scroll_hills := 0.0
## Vertical shift from the player's altitude.
var vertical_shift := 0.0

## Cloud layout: [texture index, x (0..512 loop), y]
var _clouds := [[0, 20.0, 14.0], [1, 150.0, 34.0], [2, 260.0, 8.0], [0, 400.0, 40.0], [1, 470.0, 22.0]]
const CLOUD_LOOP := 560.0


var _sky_tex: Texture2D


func _ready() -> void:
	_sky_tex = _build_sky()


## Render the banded, dithered sky into a texture once (1024px wide covers any
## landscape aspect ratio at 270px height).
static func _build_sky() -> Texture2D:
	var h := int(RoadConfig.HORIZON_Y) + 20
	var img := Image.create(1024, h, false, Image.FORMAT_RGBA8)
	var band_h := ceili(float(h) / SKY_BANDS.size())
	for y in h:
		var i := mini(y / band_h, SKY_BANDS.size() - 1)
		var into_next := (y % band_h) >= band_h - 2 and i + 1 < SKY_BANDS.size()
		for x in 1024:
			var col: Color = SKY_BANDS[i]
			if into_next and (x + y) % 2 == 0:
				col = SKY_BANDS[i + 1]
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## Called every frame by the RoadView. `segments_moved` = distance / SEGMENT_LENGTH.
func advance(curve: float, segments_moved: float, altitude: float, delta: float) -> void:
	var base := curve * segments_moved * CURVE_SCROLL
	scroll_clouds += base * PARALLAX.clouds + delta * 3.0 # clouds also drift slowly
	scroll_mountains += base * PARALLAX.mountains
	scroll_hills += base * PARALLAX.hills
	vertical_shift = clampf(-altitude * HEIGHT_SINK, -14.0, 14.0)
	queue_redraw()


func _draw() -> void:
	var screen := get_viewport_rect().size
	var horizon := RoadConfig.HORIZON_Y
	# Sky (pre-rendered once, see _build_sky)
	draw_texture(_sky_tex, Vector2.ZERO)
	# Ground below the horizon (visible beyond the end of the road on descents).
	draw_rect(Rect2(0, horizon, screen.x, screen.y - horizon), COL_GROUND)
	# Clouds
	for c in _clouds:
		var tex: Texture2D = TEX_CLOUDS[c[0]]
		var loop := maxf(CLOUD_LOOP, screen.x + 100.0)
		var x := fposmod(c[1] - scroll_clouds, loop) - 90.0
		draw_texture(tex, Vector2(roundf(x), c[2]))
	# Mountains then hills, both sitting on the horizon line.
	var base_y := horizon + roundf(vertical_shift)
	_draw_tiled(TEX_MOUNTAINS, scroll_mountains, base_y - TEX_MOUNTAINS.get_height() + 6, screen.x)
	_draw_tiled(TEX_HILLS, scroll_hills, base_y - TEX_HILLS.get_height() + 10, screen.x)
	# Fill any gap between the hill layer and the ground.
	draw_rect(Rect2(0, base_y + 10, screen.x, maxf(0.0, horizon - base_y)), COL_GROUND)


## Draw a horizontally repeating texture, scrolled by `scroll` pixels.
func _draw_tiled(tex: Texture2D, scroll: float, y: float, width: float) -> void:
	var w := tex.get_width()
	var x := -fposmod(roundf(scroll), w)
	while x < width:
		draw_texture(tex, Vector2(x, roundf(y)))
		x += w

class_name RoadRenderer
extends Node2D
## Draws the pseudo-3D highway, roadside scenery and all world sprites.
##
## HOW IT WORKS (classic 16-bit "segment projection" technique)
## 1. Starting at the camera, walk forward DRAW_DISTANCE segments.
## 2. Project each segment's near and far edge to the screen:
##        scale = FOCAL / z,  screen_x = centre + scale * x,  screen_y = horizon - scale * y
## 3. Curves: the road centre x is shifted by an accumulating amount
##        x += dx ; dx += segment.curve
##    which bends the road on screen without any real geometry.
## 4. Hills: real heights (y) are projected. `max_y` tracks the highest screen
##    row already covered by nearer road so hidden segments are skipped.
## 5. Draw from FAR to NEAR (painter's algorithm): each segment's road and then
##    its sprites. Nearer hills therefore cover sprites behind them naturally.
##
## Everything is drawn in this one _draw() call at native resolution, which is
## cheap (one canvas item) and keeps the pixels crisp.

## --- Genesis-style palette (snapped to 9-bit colour levels) ---
const COL_GRASS_LIGHT := Color8(52, 172, 52)
const COL_GRASS_DARK := Color8(52, 144, 52)
const COL_ROAD_LIGHT := Color8(116, 116, 116)
const COL_ROAD_DARK := Color8(108, 108, 108)
const COL_RUMBLE_LIGHT := Color8(255, 255, 255)
const COL_RUMBLE_DARK := Color8(206, 52, 52)
const COL_LANE := Color8(238, 238, 238)
const COL_CENTER := Color8(255, 206, 52)
const COL_CHECK_A := Color8(255, 255, 255)
const COL_CHECK_B := Color8(20, 20, 20)

## Sprites closer than this (world units) are not drawn (they'd be huge).
const SPRITE_NEAR_CLIP := 40.0
## Camera-relative Z below which a road edge is clamped (avoids divide by ~0).
const ROAD_NEAR_CLIP := 20.0

var track: Track
var camera := RoadCamera.new()
## Callables `func(out: Array) -> void` that append Billboards to draw this frame.
var billboard_sources: Array[Callable] = []

## Debug counters (shown by the test scene).
var stat_segments_drawn := 0
var stat_sprites_drawn := 0
## CPU time of the last _draw() in microseconds (for benchmarking).
var stat_draw_usec := 0


## Projected data for one visible segment slot (reused every frame, no allocs).
class Slot:
	var seg: RoadSegment
	var z1: float
	var z2: float
	var x1: float
	var y1: float
	var w1: float
	var x2: float
	var y2: float
	var w2: float
	var draw_road: bool
	var billboards: Array = []


var _slots: Array[Slot] = []
var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _quad_colors := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
var _frame_billboards: Array = []


func _ready() -> void:
	for i in RoadConfig.DRAW_DISTANCE:
		_slots.append(Slot.new())


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if track == null or track.segment_count() == 0:
		return
	var t0 := Time.get_ticks_usec()
	var screen := get_viewport_rect().size
	_project_segments(screen)
	_bucket_billboards()
	_draw_back_to_front(screen)
	stat_draw_usec = Time.get_ticks_usec() - t0


## Step 1-4: project every segment in view.
func _project_segments(screen: Vector2) -> void:
	var L := RoadConfig.SEGMENT_LENGTH
	var n_segs := track.segment_count()
	var base_seg := track.find_segment(camera.z)
	var base_pct := track.segment_percent(camera.z)
	# The camera floats CAMERA_HEIGHT above the road under the PLAYER, so the
	# player's bike always sits at the same place on screen, even on hills.
	camera.y = track.height_at(camera.z + RoadConfig.PLAYER_DISTANCE) + RoadConfig.CAMERA_HEIGHT

	var x := 0.0
	var dx := -base_seg.curve * base_pct
	var max_y := screen.y
	for n in RoadConfig.DRAW_DISTANCE:
		var slot := _slots[n]
		var seg := track.segments[(base_seg.index + n) % n_segs]
		slot.seg = seg
		slot.billboards.clear()
		slot.z1 = n * L - base_pct * L
		slot.z2 = slot.z1 + L
		var p1 := RoadCamera.project(x - camera.x, seg.y1 - camera.y, maxf(slot.z1, ROAD_NEAR_CLIP), screen.x)
		var p2 := RoadCamera.project(x + dx - camera.x, seg.y2 - camera.y, slot.z2, screen.x)
		x += dx
		dx += seg.curve
		slot.x1 = p1.x
		slot.y1 = p1.y
		slot.w1 = p1.z * RoadConfig.ROAD_WIDTH
		slot.x2 = p2.x
		slot.y2 = p2.y
		slot.w2 = p2.z * RoadConfig.ROAD_WIDTH
		# Draw the road only if it faces us and is not hidden behind a nearer crest.
		slot.draw_road = p2.y < p1.y and p2.y < max_y
		if slot.draw_road:
			max_y = p2.y


## Sort this frame's dynamic sprites into the segment slot they stand on.
func _bucket_billboards() -> void:
	_frame_billboards.clear()
	for src in billboard_sources:
		src.call(_frame_billboards)
	var L := RoadConfig.SEGMENT_LENGTH
	var track_len := track.length()
	var start := float(track.find_segment(camera.z).index) * L
	for bb: Billboard in _frame_billboards:
		var rel := fposmod(bb.z - start, track_len)
		var n := int(rel / L)
		if n >= 0 and n < RoadConfig.DRAW_DISTANCE:
			_slots[n].billboards.append(bb)
	for slot in _slots:
		if slot.billboards.size() > 1:
			# far first, so nearer sprites on the same segment overlap them
			slot.billboards.sort_custom(func(a, b): return fposmod(a.z - start, track_len) > fposmod(b.z - start, track_len))


## Step 5: painter's algorithm, far to near.
func _draw_back_to_front(screen: Vector2) -> void:
	stat_segments_drawn = 0
	stat_sprites_drawn = 0
	var L := RoadConfig.SEGMENT_LENGTH
	for n in range(RoadConfig.DRAW_DISTANCE - 1, -1, -1):
		var slot := _slots[n]
		if slot.draw_road:
			_draw_segment(slot, screen)
			stat_segments_drawn += 1
		for item: SceneryItem in slot.seg.scenery:
			var def := SceneryCatalog.get_def(item.kind)
			if not def.is_empty():
				_draw_sprite(slot, 0.0, item.offset, def.tex, Rect2(), def.scale, 0.0, false, Color.WHITE, screen)
		for bb: Billboard in slot.billboards:
			var pct := fposmod(bb.z, L) / L
			_draw_sprite(slot, pct, bb.offset, bb.texture, bb.region, bb.scale, bb.lift, bb.flip_h, bb.modulate, screen)


func _quad_poly(ax: float, ay: float, bx: float, by: float, cx: float, cy: float, dx: float, dy: float, col: Color) -> void:
	_quad[0] = Vector2(roundf(ax), ay)
	_quad[1] = Vector2(roundf(bx), by)
	_quad[2] = Vector2(roundf(cx), cy)
	_quad[3] = Vector2(roundf(dx), dy)
	_quad_colors.fill(col)
	draw_primitive(_quad, _quad_colors, PackedVector2Array())


## Draw one strip of road: grass, rumble strips, asphalt and paint.
func _draw_segment(s: Slot, screen: Vector2) -> void:
	var y1 := roundf(s.y1)
	var y2 := roundf(s.y2)
	if y1 <= y2:
		return # less than a pixel tall: nothing to draw
	var dark := s.seg.dark
	# Grass across the whole screen width.
	draw_rect(Rect2(0, y2, screen.x, y1 - y2), COL_GRASS_DARK if dark else COL_GRASS_LIGHT)
	# Rumble strips just outside the road edges.
	var r1 := s.w1 * 0.12
	var r2 := s.w2 * 0.12
	var rumble := COL_RUMBLE_DARK if dark else COL_RUMBLE_LIGHT
	_quad_poly(s.x1 - s.w1 - r1, y1, s.x1 - s.w1, y1, s.x2 - s.w2, y2, s.x2 - s.w2 - r2, y2, rumble)
	_quad_poly(s.x1 + s.w1, y1, s.x1 + s.w1 + r1, y1, s.x2 + s.w2 + r2, y2, s.x2 + s.w2, y2, rumble)
	# Asphalt.
	_quad_poly(s.x1 - s.w1, y1, s.x1 + s.w1, y1, s.x2 + s.w2, y2, s.x2 - s.w2, y2, COL_ROAD_DARK if dark else COL_ROAD_LIGHT)

	if s.seg.marking != &"":
		_draw_checkers(s, y1, y2)
		return
	# Double yellow centre line (always), white dashed lane lines (light segments only).
	var c1 := maxf(s.w1 * 0.012, 0.5)
	var c2 := maxf(s.w2 * 0.012, 0.5)
	for side in [-1.0, 1.0]:
		var o1: float = s.x1 + side * s.w1 * 0.03
		var o2: float = s.x2 + side * s.w2 * 0.03
		_quad_poly(o1 - c1, y1, o1 + c1, y1, o2 + c2, y2, o2 - c2, y2, COL_CENTER)
	if not dark:
		var l1 := maxf(s.w1 * 0.02, 0.5)
		var l2 := maxf(s.w2 * 0.02, 0.5)
		for lane in [-0.5, 0.5]:
			var m1: float = s.x1 + lane * s.w1
			var m2: float = s.x2 + lane * s.w2
			_quad_poly(m1 - l1, y1, m1 + l1, y1, m2 + l2, y2, m2 - l2, y2, COL_LANE)


## Black and white chequered start / finish line painted across the road.
func _draw_checkers(s: Slot, y1: float, y2: float) -> void:
	const COLS := 10
	var ym := roundf((y1 + y2) * 0.5)
	for row in 2:
		var ya := y1 if row == 0 else ym
		var yb := ym if row == 0 else y2
		if ya <= yb:
			continue
		var t_a := 0.0 if row == 0 else 0.5
		var t_b := 0.5 if row == 0 else 1.0
		var xa := lerpf(s.x1, s.x2, t_a)
		var wa := lerpf(s.w1, s.w2, t_a)
		var xb := lerpf(s.x1, s.x2, t_b)
		var wb := lerpf(s.w1, s.w2, t_b)
		for c in COLS:
			var col := COL_CHECK_A if (c + row + s.seg.index) % 2 == 0 else COL_CHECK_B
			var f0 := -1.0 + 2.0 * c / COLS
			var f1 := -1.0 + 2.0 * (c + 1) / COLS
			_quad_poly(xa + wa * f0, ya, xa + wa * f1, ya, xb + wb * f1, yb, xb + wb * f0, yb, col)


## Draw a sprite standing on segment slot `s`, `pct` of the way through it.
func _draw_sprite(s: Slot, pct: float, offset: float, tex: Texture2D, region: Rect2,
		world_scale: float, lift: float, flip: bool, tint: Color, screen: Vector2) -> void:
	var z := lerpf(s.z1, s.z2, pct)
	if z < SPRITE_NEAR_CLIP or tex == null:
		return
	if region.size == Vector2.ZERO:
		region = Rect2(Vector2.ZERO, tex.get_size())
	var px_per_unit := RoadConfig.FOCAL / z
	var road_x := lerpf(s.x1, s.x2, pct)
	var road_w := lerpf(s.w1, s.w2, pct)
	var sx := road_x + road_w * offset
	var sy := lerpf(s.y1, s.y2, pct) - lift * px_per_unit
	var k := px_per_unit * world_scale
	var dw := roundf(region.size.x * k)
	var dh := roundf(region.size.y * k)
	if dw < 1.0 or dh < 1.0:
		return
	var dest := Rect2(roundf(sx - dw * 0.5), roundf(sy) - dh, dw, dh)
	if dest.end.x < 0 or dest.position.x > screen.x or dest.position.y > screen.y or dest.end.y < 0:
		return
	if flip:
		dest.position.x += dest.size.x
		dest.size.x = -dest.size.x
	draw_texture_rect_region(tex, dest, region, tint)
	stat_sprites_drawn += 1

class_name Billboard
extends RefCounted
## A sprite placed in the pseudo-3D world for ONE frame (motorcycles, cars,
## riders, effects). Game objects fill these in; the RoadRenderer draws them
## scaled by distance and correctly layered with the road and scenery.
##
## Game logic never touches the renderer directly: it only describes WHAT to
## draw and WHERE on the track. This keeps rendering and gameplay separate.

var texture: Texture2D
## Part of the texture to draw (sprite sheet frame). Zero size = whole texture.
var region: Rect2 = Rect2()
## World Z of the sprite's base.
var z: float = 0.0
## Sideways centre position in road half-widths (0 = centre, +-1 = edges).
var offset: float = 0.0
## World units per sprite pixel.
var scale: float = 1.0
## Height of the sprite's base above the road (e.g. a rider flying through the air).
var lift: float = 0.0
var flip_h: bool = false
var modulate: Color = Color.WHITE

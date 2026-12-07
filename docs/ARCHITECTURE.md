# ROAD RIOT – Architecture

## Coordinate system

All gameplay happens in **track space**:

| Axis | Meaning | Units |
| --- | --- | --- |
| `z` | distance along the track | world units (one segment = 200) |
| `x` / `offset` | sideways position | road half-widths: 0 = centre, ±1 = road edge, beyond = grass |
| `y` | height (hills) | world units |

`RoadConfig` holds every constant. The camera is set up so that **at the
player's distance, 1 world unit = 1 screen pixel**, which means the player's
bike is drawn at exactly 1:1 scale.

## Pseudo-3D road (Phase 1)

```
TrackBuilder ──builds──▶ Track (Array[RoadSegment]) ◀──decorates── SceneryPlacer
                              │
RoadView (scene) ─────────────┤
  ├─ ParallaxBackdrop   sky, clouds, mountains, hills (scroll with curves)
  └─ RoadRenderer       projects + draws road, scenery and Billboards
```

* **RoadSegment** stores `curve`, `y1/y2` heights, rumble shade, markings and
  scenery.
* **TrackBuilder** creates segments from readable pieces (`curve()`,
  `straight()`, `rolling_hills()`, `s_bend()`), each with eased entry and exit.
  `build_race_track()` defines the MVP course and its zones (country, town,
  mountain).
* **RoadRenderer** walks `DRAW_DISTANCE` segments from the camera, projects
  them (`scale = FOCAL / z`), bends the road with an accumulating `dx += curve`,
  culls segments hidden behind crests, then paints **far to near**: each
  segment's road, then its sprites. Painter's order makes nearer hills cover
  farther sprites.
* **Billboard** is the only way gameplay objects get drawn: each frame,
  registered sources (`RoadView.add_billboard_source`) append Billboards
  (texture, frame region, z, offset, lift). Gameplay never calls drawing code.

## Planned modules (later phases)

| Folder | Responsibility |
| --- | --- |
| `scripts/vehicles/` | `BikeBody`: shared motorcycle physics (speed, steering, lean, off-road, crash state) used by the player AND AI |
| `scripts/player/` | input → BikeBody, rider animation selection |
| `scripts/ai/` | AI "brains" with personality parameters (aggressive, blocker, speedster) driving a BikeBody |
| `scripts/traffic/` | pooled cars (same direction and oncoming) |
| `scripts/combat/` | attack definitions (punch L/R, kick, pipe), hit windows, reach tests, weapon ownership |
| `scripts/race/` | countdown, timer, positions, finish detection, results |
| `scripts/ui/` | retro HUD, touch controls, menus |
| `scripts/fx/` | pooled particles (dust, sparks), screen shake |

## Collisions (planned)

Interval tests in track space: two objects collide when their `z` ranges
overlap (within a short window) **and** their `x` extents (offset ± half
width) overlap. Combat reach uses the same test with a wider window on the
attacker's side. Deterministic and independent of the frame rate.

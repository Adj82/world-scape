class_name Iso
extends RefCounted
## The game's single camera angle (see docs/ART_STYLE.md): an orthographic camera
## rotated 45° and tilted down 30°, i.e. standard "2:1 game isometric".
## Every room, item and piece of art must use exactly this angle.
##
## Room space, measured in floor tiles:
##   x runs along the RIGHT back wall (towards the screen's lower right),
##   y runs along the LEFT back wall (towards the screen's lower left),
##   z is height. (0, 0, 0) is the back corner of the floor.

const TILE_W := 128.0                       # screen width of one floor tile
const TILE_H := 64.0                        # screen height of one floor tile (2:1)
const Z_PX := 78.38                         # screen height of one tile of height (= 64 / cos45° · cos30°)


static func to_screen(p: Vector3) -> Vector2:
	return Vector2((p.x - p.y) * TILE_W * 0.5, (p.x + p.y) * TILE_H * 0.5 - p.z * Z_PX)


static func poly(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(to_screen(p))
	return out


static func box_corners(at: Vector3, size: Vector3) -> PackedVector2Array:
	var out := PackedVector2Array()
	for dx in [0.0, size.x]:
		for dy in [0.0, size.y]:
			for dz in [0.0, size.z]:
				out.append(to_screen(at + Vector3(dx, dy, dz)))
	return out


## Screen outline of a box (what the player can tap, and where its art goes).
static func box_hull(at: Vector3, size: Vector3) -> PackedVector2Array:
	return Geometry2D.convex_hull(box_corners(at, size))


static func bounds(points: PackedVector2Array) -> Rect2:
	var r := Rect2(points[0], Vector2.ZERO)
	for p in points:
		r = r.expand(p)
	return r


## Do two boxes' screen outlines overlap? Outlines only have edges along the three
## projected axes, so it's enough to compare ranges on those edges' normals.
static func hulls_overlap(a_at: Vector3, a_size: Vector3, b_at: Vector3, b_size: Vector3) -> bool:
	var k := Z_PX * 2.0 / TILE_W
	var a1 := a_at + a_size
	var b1 := b_at + b_size
	var a_rng := [a_at.x - a1.y, a1.x - a_at.y, a_at.y - k * a1.z, a1.y - k * a_at.z, a_at.x - k * a1.z, a1.x - k * a_at.z]
	var b_rng := [b_at.x - b1.y, b1.x - b_at.y, b_at.y - k * b1.z, b1.y - k * b_at.z, b_at.x - k * b1.z, b1.x - k * b_at.z]
	for i in [0, 2, 4]:
		if a_rng[i + 1] <= b_rng[i] + 0.02 or b_rng[i + 1] <= a_rng[i] + 0.02:
			return false
	return true


## Draw order for boxes that don't intersect: returns true if box a is behind box b.
## Separated along an axis = the one with the smaller coordinate is behind.
## Returns null when they don't separate (they shouldn't overlap; data tests check that).
static func behind(a_at: Vector3, a_size: Vector3, b_at: Vector3, b_size: Vector3):
	if a_at.x + a_size.x <= b_at.x + 0.001:
		return true
	if b_at.x + b_size.x <= a_at.x + 0.001:
		return false
	if a_at.y + a_size.y <= b_at.y + 0.001:
		return true
	if b_at.y + b_size.y <= a_at.y + 0.001:
		return false
	if a_at.z + a_size.z <= b_at.z + 0.001:
		return true
	if b_at.z + b_size.z <= a_at.z + 0.001:
		return false
	return null

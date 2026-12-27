class_name GroundPlan
## How a general reads the field: where to stand, where the guns see far, where to hide.
## He looks at the ground once when the battle begins and remembers it.

const GRID := 24.0
const EYE := 2.0

var side := 1
var fwd := Vector2(0, 1)              # towards the enemy's half
var spots := PackedVector2Array()     # the coarse grid
var high := PackedFloat32Array()      # how far each spot rises above the ground around it

func setup(s: int) -> void:
	side = s
	fwd = Vector2(0, 1 if s == 1 else -1)
	var z := -240.0
	while z <= 240.0:
		var x := -288.0
		while x <= 288.0:
			var p := Vector2(x, z)
			spots.append(p)
			high.append(rise(p))
			x += GRID
		z += GRID

static func ground(p: Vector2) -> float:
	return Terrain.at(p.x, p.y)

## Metres above the ground around it.
static func rise(p: Vector2, r := 50.0) -> float:
	var sum := 0.0
	for k in 8:
		sum += ground(p + Vector2.from_angle(k * TAU / 8.0) * r)
	return ground(p) - sum / 8.0

static func sees(eye: Vector2, p: Vector2, up := EYE) -> bool:
	return Terrain.clear_view(Terrain.v3(eye, up), Terrain.v3(p, EYE))

## Share of the ground in front that can be seen from here, 0 to 1.
func view(p: Vector2) -> float:
	var c := 0
	for a: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
		for d: float in [110.0, 190.0, 280.0]:
			if sees(p, (p + fwd.rotated(a) * d).clamp(Vector2(-380, -380), Vector2(380, 380))): c += 1
	return c / 15.0

## Would a unit this wide be out of sight of all these eyes? Trees around it hide it too.
func hidden(p: Vector2, eyes: Array[Vector2], hw := 10.0) -> bool:
	var grove := Terrain.wooded(p)
	for e in eyes:
		if grove and e.distance_to(p) > Config.GENERAL_GROVE_SAFE:
			continue
		for o: float in [0.0, -hw, hw]:
			if sees(e, p + Vector2(o, 0)): return false
	return true

## Where the enemy's eyes will probably be: his line where it starts, and as it comes on.
func likely_eyes() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for d: float in [105.0, 65.0]:
		for x: float in [-85.0, 0.0, 85.0]:
			out.append(fwd * d + Vector2(x, 0))
	return out

## The best place for a line of count companies within reach of where it is now.
## edge is how many metres it looks down on the ground the enemy must cross.
func line_spot(from: Vector2, count: int, reach: float) -> Dictionary:
	var out := {at = from, edge = edge(from, count)}
	var bs := _line_score(from, from, count) + 1.5   # worth moving for
	for p in spots:
		if p.distance_to(from) > reach or absf(p.x) > 130.0 or (p - from).dot(fwd) < -20.0 or p.dot(fwd) > 12.0:
			continue
		var s := _line_score(p, from, count)
		if s > bs:
			bs = s
			out = {at = p, edge = edge(p, count)}
	return out

func edge(p: Vector2, count: int) -> float:
	var here := 0.0
	var front := 0.0
	for i in count:
		var q := p + slot(i, count, fwd)
		here += ground(q)
		front += (ground(q + fwd * 45.0) + ground(q + fwd * 90.0)) * 0.5
	return (here - front) / maxi(count, 1)

func _line_score(p: Vector2, from: Vector2, count: int) -> float:
	var s := edge(p, count) - p.distance_to(from) * 0.02 - absf(p.x) * 0.01
	for i in count:
		if not Terrain.cover_spot(p + slot(i, count, fwd), fwd, 14.0, Config.COVER_REACH).is_empty():
			s += Config.GENERAL_LIKES_FENCES
	return s

## Place i of count in a line facing f, from left to right, measured from its middle.
static func slot(i: int, count: int, f: Vector2) -> Vector2:
	return Vector2(-f.y, f.x) * (i - (count - 1) * 0.5) * Config.GENERAL_SPACING

## A place for the guns: a wide view, high up, and not behind the backs of their own line.
func battery_spot(from: Vector2, line: Vector2, count: int, reach: float) -> Vector2:
	var best := from
	var bs := _gun_score(from, from, line, count) + 4.0
	for i in spots.size():
		var p := spots[i]
		var depth := (p - line).dot(fwd)
		if p.distance_to(from) > reach or depth > -12.0 or depth < -90.0 or absf(p.x - line.x) > 170.0:
			continue
		if high[i] < -2.0:
			continue
		var s := _gun_score(p, from, line, count)
		if s > bs:
			bs = s
			best = p
	return best

func _gun_score(p: Vector2, from: Vector2, line: Vector2, count: int) -> float:
	var h := ground(p)
	var open := 0
	for x: float in [-90.0, -45.0, 0.0, 45.0, 90.0]:
		var d := line + fwd * 160.0 + Vector2(x, 0) - p
		var l := d.length()
		var free := true
		for i in count:
			var q := line + slot(i, count, fwd)
			var ahead := (q - p).dot(d / l)
			if ahead > 0.0 and absf((q - p).cross(d / l)) < 18.0 and h < ground(q) + 3.0: free = false
		if free: open += 1
	return view(p) * 8.0 + open * 1.4 + clampf(h - ground(line), -5.0, 8.0) * 0.4 - p.distance_to(from) * 0.03

## A waiting place near a spot, out of the enemy's sight if there is one.
func wait_spot(near: Vector2, reach: float, eyes: Array[Vector2]) -> Vector2:
	var best := near
	var bs := 1e9
	for p in spots:
		var d := p.distance_to(near)
		if d < reach and d < bs and hidden(p, eyes):
			bs = d
			best = p
	return best

## Somewhere on one wing to lie in wait: behind a hill or in a grove. Vector2.INF if there is none.
func hide_spot(from: Vector2, wing: float, reach: float, eyes: Array[Vector2]) -> Vector2:
	var best := Vector2.INF
	var bs := -1e9
	for p in spots:
		var depth := p.dot(fwd)
		var out := p.x * wing
		if out < 85.0 or out > 270.0 or depth > -12.0 or depth < -130.0 or p.distance_to(from) > reach:
			continue
		# well forward but on his own side, and not too far out is where a blow from the side starts best
		var s := depth * 0.12 - absf(out - 160.0) * 0.06 - p.distance_to(from) * 0.05 + (6.0 if Terrain.wooded(p) else 0.0)
		if s > bs and hidden(p, eyes, 14.0):
			bs = s
			best = p
	return best

## A high spot for a scout, this deep into the field (measured from the middle, towards the enemy).
func lookout(from: Vector2, lo: float, hi: float) -> Vector2:
	var few: Array = []
	for i in spots.size():
		var depth := spots[i].dot(fwd)
		if depth >= lo and depth <= hi and absf(spots[i].x) < 240.0:
			few.append([high[i] - spots[i].distance_to(from) * 0.015, spots[i]])
	few.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var best := from + fwd * 60.0
	var bs := -1e9
	for f: Array in few.slice(0, 8):
		var s: float = f[0] + view(f[1]) * 10.0
		if s > bs:
			bs = s
			best = f[1]
	return best

## Which way to go at an enemy: the place to form up in front of him that asks for the least climbing.
func approach(foe: Vector2, from: Vector2, gap: float) -> Vector2:
	var to := (from - foe).normalized()
	var best := foe + to * gap
	var bs := 1e9
	for a: float in [0.0, -0.3, 0.3, -0.6, 0.6]:
		var p := (foe + to.rotated(a) * gap).clamp(Vector2(-260, -250), Vector2(260, 250))
		var s := (ground(foe) - ground(p)) + maxf(0.0, ground(foe) - ground(foe.lerp(p, 0.5))) * 0.7 + absf(a) * 5.0
		if s < bs:
			bs = s
			best = p
	return best

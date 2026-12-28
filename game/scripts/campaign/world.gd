class_name World
## The map of Europe as the rules see it: provinces, ground, roads and sea lanes. Nothing here changes during a game,
## except who may walk where. Made by tools/campaign/bake.py. All distances are kilometres.

const LAND := {1: "open fields", 2: "forest", 3: "hills", 4: "mountains", 5: "steppe"}
const SLOW := {1: 1.0, 2: 1.45, 3: 1.4, 4: 2.3, 5: 1.0}
static var size := Vector2(4400, 3600)
static var cell := 10.0
static var gw := 440
static var gh := 360
static var prov: Array = []            # what never changes about each province
static var kind := PackedByteArray()   # 0 sea, 1 to 5 as above, 255 land outside the game
static var owner_of := PackedByteArray()   # province number + 1 of each cell
static var mass := PackedByteArray()   # which landmass
static var cells: Array[PackedInt32Array] = []   # the cells of each province
static var coast := {}                 # landmass -> cells next to the open sea
static var sea: AStarGrid2D
static var land := {}                  # nation -> AStarGrid2D
static var allowed := {}               # nation -> which provinces its grid lets through
static var lanes := {}                 # "a|b" -> sea path between two ports

static func build() -> void:
	if not prov.is_empty():
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://campaign/europe.json"))
	prov = d.provinces
	size = Vector2(d.size[0], d.size[1])
	var im: Image = (load("res://campaign/grid.png") as Texture2D).get_image()
	gw = im.get_width()
	gh = im.get_height()
	kind.resize(gw * gh)
	owner_of.resize(gw * gh)
	mass.resize(gw * gh)
	for i in prov.size(): cells.append(PackedInt32Array())
	for j in gh:
		for i in gw:
			var c := im.get_pixel(i, j)
			var k := j * gw + i
			kind[k] = c.r8
			owner_of[k] = c.g8
			mass[k] = c.b8
			if c.g8 > 0 and c.r8 > 0 and c.r8 < 255: cells[c.g8 - 1].append(k)
	sea = _grid()
	for k in kind.size():
		if kind[k] != 0: sea.set_point_solid(Vector2i(k % gw, k / gw))
	# only the sea that every port lies on counts as coast
	var start: Vector2i
	for p: Dictionary in prov:
		if p.port and p.get("sea"):
			start = Vector2i(p.sea[0], p.sea[1])
			break
	var open := {start: true}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for q: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var e := c + q
			if e.x < 0 or e.y < 0 or e.x >= gw or e.y >= gh or open.has(e) or kind[e.y * gw + e.x] != 0: continue
			open[e] = true
			todo.append(e)
	for k in kind.size():
		if kind[k] == 0 or kind[k] == 255 or owner_of[k] == 0: continue
		var c := Vector2i(k % gw, k / gw)
		for q: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if open.has(c + q):
				if not coast.has(mass[k]): coast[mass[k]] = []
				coast[mass[k]].append([c, c + q])
				break

static func _grid() -> AStarGrid2D:
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, gw, gh)
	g.cell_size = Vector2(cell, cell)
	g.offset = Vector2(cell, cell) * 0.5
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_AT_LEAST_ONE_WALKABLE
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	return g

static func at(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / cell), 0, gw - 1), clampi(int(p.y / cell), 0, gh - 1))

static func kind_at(p: Vector2) -> int:
	var c := at(p)
	return kind[c.y * gw + c.x]

static func is_land(p: Vector2) -> bool:
	return kind_at(p) in [1, 2, 3, 4, 5]

## Province number at this place, -1 at sea or outside the game.
static func prov_at(p: Vector2) -> int:
	var c := at(p)
	return int(owner_of[c.y * gw + c.x]) - 1

static func city(i: int) -> Vector2:
	return Vector2(prov[i].x, prov[i].y)

static func harbour(i: int) -> Vector2:
	return (Vector2(prov[i].sea[0], prov[i].sea[1]) + Vector2(0.5, 0.5)) * cell

## The roads this nation may use: its own land, its allies' and its enemies', never a neutral's.
static func roads(nat: String) -> AStarGrid2D:
	if not land.has(nat):
		var g := _grid()
		for k in kind.size():
			var c := Vector2i(k % gw, k / gw)
			if kind[k] == 0 or kind[k] == 255: g.set_point_solid(c)
			else: g.set_point_weight_scale(c, SLOW[kind[k]])
		land[nat] = g
		var all := PackedByteArray()
		all.resize(prov.size())
		all.fill(1)
		allowed[nat] = all
	var ok: PackedByteArray = allowed[nat]
	for i in prov.size():
		var may := 1 if Realm.may_enter(nat, i) else 0
		if may != ok[i]:
			ok[i] = may
			for k in cells[i]: (land[nat] as AStarGrid2D).set_point_solid(Vector2i(k % gw, k / gw), may == 0)
	allowed[nat] = ok
	return land[nat]

static func forget() -> void:
	land.clear()
	allowed.clear()

## Nearest cell of land this nation can stand on, within a few steps of a point.
static func foothold(nat: String, p: Vector2) -> Vector2i:
	var g := roads(nat)
	var c := at(p)
	for r in 6:
		var best := Vector2i(-1, -1)
		var bd := 1e9
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r: continue
				var q := c + Vector2i(x, y)
				if q.x < 0 or q.y < 0 or q.x >= gw or q.y >= gh or g.is_point_solid(q): continue
				var d := g.get_point_position(q).distance_to(p)
				if d < bd:
					bd = d
					best = q
		if best.x >= 0: return best
	return Vector2i(-1, -1)

static func march(nat: String, a: Vector2, b: Vector2) -> PackedVector2Array:
	var e := foothold(nat, b)
	if e.x < 0: return PackedVector2Array()
	var s := foothold(nat, a)
	if s.x < 0: s = at(a)
	if mass[s.y * gw + s.x] != mass[e.y * gw + e.x]: return PackedVector2Array()
	var out := roads(nat).get_point_path(s, e)
	if out.size() > 0:
		out[0] = a
		if at(b) == e: out[-1] = b
	return smooth(out)

static func sail(a: Vector2, b: Vector2) -> PackedVector2Array:
	return smooth(sea.get_point_path(_wet(a), _wet(b)))

static func _wet(p: Vector2) -> Vector2i:
	var c := at(p)
	for r in 8:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				if maxi(absi(x), absi(y)) != r: continue
				var q := (c + Vector2i(x, y)).clamp(Vector2i.ZERO, Vector2i(gw - 1, gh - 1))
				if kind[q.y * gw + q.x] == 0: return q
	return c

## Take the corners off a path made of squares.
static func smooth(p: PackedVector2Array) -> PackedVector2Array:
	for k in 2:
		var q := p.duplicate()
		for i in range(1, p.size() - 1): q[i] = (p[i - 1] + p[i] * 2.0 + p[i + 1]) * 0.25
		p = q
	return p

static func lane(a: int, b: int) -> PackedVector2Array:
	var k := "%d|%d" % [mini(a, b), maxi(a, b)]
	if not lanes.has(k): lanes[k] = sail(harbour(mini(a, b)), harbour(maxi(a, b)))
	return lanes[k]

## Where to come ashore for a place: [land cell, sea cell], or nothing.
static func beach(nat: String, to: Vector2, ship: Vector2) -> Array:
	var e := foothold(nat, to)
	if e.x < 0: return []
	var g := roads(nat)
	var best := []
	var bs := 1e9
	for q: Array in coast.get(mass[e.y * gw + e.x], []):
		if g.is_point_solid(q[0]): continue
		var p := g.get_point_position(q[0])
		var s := p.distance_to(to) * 2.0 + p.distance_to(ship) * 0.35 + (40.0 if kind[q[0].y * gw + q[0].x] == 4 else 0.0)
		if s < bs:
			bs = s
			best = q
	return best

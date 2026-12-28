class_name Vision
## What each army can see of the other. Every unit, the general and the signal post look around,
## and what one of them sees the whole army knows. One enemy is looked for per step, so the work is spread out.

var battle: Battle
# for each side (0 you, 1 the enemy): Unit -> {at: Vector2, face: Vector2, t: float}, where it was last seen
var known: Array[Dictionary] = [{}, {}]
var clock := 0.0
var turn := 0
var spotted_at := {}                 # unit, general or net -> when the other side last had a clear view of it
var spotted_by := {}                 # and who had it, he is asked first the next time
var general_seen := [true, true]     # is the general of side 0, 1 seen by the other army?
var post_seen := [true, true]        # and the man on the signal post?

func setup(b: Battle) -> void:
	battle = b

## One small step. A whole look around the field takes Config.SIGHT_EVERY seconds.
func step(dt: float) -> void:
	clock += dt
	if battle.over:
		return
	var all := battle.units.size() + 4
	for k in clampi(roundi(all * dt / Config.SIGHT_EVERY), 1, all):
		turn = (turn + 1) % all
		_look_for(turn)

## Look for everybody at once: when the battle opens, and to show the whole field when it is over.
func look_now() -> void:
	for k in battle.units.size() + 4: _look_for(k)

func _look_for(k: int) -> void:
	var count := battle.units.size()
	if k < count:
		var u := battle.units[k]
		if u.gone:
			return
		var by := 1 - u.side
		u.in_view = battle.over or _held(u, _find_unit(u, by))
		if u.in_view: known[by][u] = {at = u.anchor, face = u.face, t = battle.time}
		elif not battle.begun and battle.deploying: known[by].erase(u)   # no scouting while you place your troops
		if u.side == 1: u.visible = u.in_view
	elif k < count + 2:
		var s := k - count
		var g := battle.generals[s]
		general_seen[s] = battle.over or _held(g, _find_spot(g, g.pos, 2.4, 1 - s))
		if s == 1: g.visible = general_seen[1]
		# the generals who came along with the enemy: seen when you see them
		for i in range(2, battle.generals.size()):
			var o := battle.generals[i]
			if o.side != 1: continue
			var here: bool = battle.over or _held(o, _find_spot(null, o.pos, 2.4, 0))
			o.visible = here
			battle.nets[i].figure.visible = here
			battle.nets[i].big_flag.visible = here
	else:
		var s := k - count - 2
		var net := battle.nets[s]
		post_seen[s] = battle.over or _held(net, _find_spot(net, net.post, 5.5, 1 - s))
		if s == 1:
			# the tower can't hide, the man on it and the riders can
			net.figure.visible = post_seen[1]
			net.big_flag.visible = post_seen[1]
			for r: Dictionary in net.riders: r.fig.visible = battle.over or _find_spot(null, r.pos, 2.4, 0)

## A short grace time after losing sight of someone, so nobody flickers.
func _held(what: Object, now: bool) -> bool:
	if now: spotted_at[what] = clock
	return now or (not battle.deploying and clock - float(spotted_at.get(what, -99.0)) < Config.SIGHT_GRACE)

# ---------------------------------------------------------------- questions

## Does this side see that unit right now?
func sees(side: int, u: Unit) -> bool:
	return u.in_view or u.side == side or battle.over

## Does this side see the other side's general?
func sees_general(side: int) -> bool:
	return general_seen[1 - side] or battle.over

## Where this side last saw it: {at, face, t}. Empty if it never has.
func last_seen(side: int, u: Unit) -> Dictionary:
	if sees(side, u): return {at = u.anchor, face = u.face, t = battle.time}
	return known[side].get(u, {})

## Someone went to look and found nobody there.
func forget(side: int, u: Unit) -> void:
	if not sees(side, u): known[side].erase(u)

## The closest enemy out of sight that this side remembers, or null.
func nearest_known(side: int, p: Vector2, maxd: float) -> Unit:
	var best: Unit
	for u: Unit in known[side]:
		var d: float = known[side][u].at.distance_to(p)
		if d < maxd and u.active() and not sees(side, u):
			maxd = d
			best = u
	return best

## Nobody has ever seen them, so look where their army must have started: straight across the field.
func guess(side: int, from: Vector2) -> Vector2:
	return Vector2(clampf(from.x, -120.0, 120.0), -105.0 if side == 0 else 105.0)

# ---------------------------------------------------------------- eyes

## Everyone who looks for this side: [who, place, eye height above the ground].
func _watchers(by: int) -> Array:
	var out := []
	for u in battle.units:
		if u.side == by and u.active(): out.append(u)
	for g in battle.generals: if g.side == by and g.up(): out.append(g)
	if battle.nets[by].post_down <= 0.0 and battle.nets[by].post_move == Vector2.INF: out.append(battle.nets[by])
	return out

func _eye(w: Object) -> Vector3:
	if w is Unit: return Terrain.v3(w.anchor, Config.EYE_MOUNTED if w.kind == Unit.Kind.CAV else Config.EYE_FOOT)
	if w is General: return Terrain.v3(w.pos, Config.EYE_MOUNTED)
	return w.top()

func _find_unit(u: Unit, by: int) -> bool:
	var ws := _watchers(by)
	_ask_first(ws, u)
	var side_way := u.right() * u.half_w * 0.9
	var spots: Array[Vector3] = [Terrain.v3(u.anchor, Config.MAN_HEIGHT), Terrain.v3(u.anchor - side_way, Config.MAN_HEIGHT), Terrain.v3(u.anchor + side_way, Config.MAN_HEIGHT)]
	var firing := battle.time - u.fired_t < Config.SIGHT_FLASH
	var in_wood := Terrain.wooded(u.anchor)
	var fast := in_wood and u.pace() > Config.SIGHT_FAST
	# crouching behind a stone wall with the wall between him and you
	var walled := u.cover > 0.8 and u.state == Unit.St.HOLD and (u.target != null or u.watch != null) and not firing
	var reach := Config.SIGHT if firing or u.pace() > 0.3 or u.state == Unit.St.ROUT else Config.SIGHT_STILL
	for w: Object in ws:
		var at := _eye(w)
		var flat := Vector2(at.x, at.z)
		var d := flat.distance_to(u.anchor)
		if d - u.half_w > reach:
			continue
		if d < 90.0 and (w.gap(u) if w is Unit else d - u.half_w) < Config.SIGHT_CONTACT:
			spotted_by[u] = w
			return true
		var betrayed := (firing or fast) and d < Config.SIGHT_FIRING
		if in_wood and not betrayed and d > Config.SIGHT_WOOD:
			continue
		if walled and d > Config.SIGHT_WALL and (flat - u.anchor).normalized().dot(u.face) > 0.4:
			continue
		var cap := INF if firing and d < Config.SIGHT_FLASHES else Config.SIGHT_SMOKE
		for p in spots:
			if at.distance_to(p) < reach and hill_free(at, p) and (betrayed or _no_grove(at, p, in_wood)) and smoke_between(at, p, cap) < cap:
				spotted_by[u] = w
				return true
	return false

## The same for a single man: general, signalman or rider.
func _find_spot(what: Object, p: Vector2, high: float, by: int) -> bool:
	var ws := _watchers(by)
	_ask_first(ws, what)
	var spot := Terrain.v3(p, high)
	var in_wood := Terrain.wooded(p)
	for w: Object in ws:
		var at := _eye(w)
		var d := at.distance_to(spot)
		if d > Config.SIGHT or (in_wood and d > Config.SIGHT_WOOD):
			continue
		if d < Config.SIGHT_CONTACT or (hill_free(at, spot) and _no_grove(at, spot, in_wood) and smoke_between(at, spot, Config.SIGHT_SMOKE) < Config.SIGHT_SMOKE):
			if what: spotted_by[what] = w
			return true
	return false

func _ask_first(ws: Array, what: Object) -> void:
	var i := ws.find(spotted_by.get(what)) if what else -1
	if i > 0:
		ws[i] = ws[0]
		ws[0] = spotted_by[what]

## Is there no hill between? Reads the height table directly, this runs a lot.
static func hill_free(a: Vector3, b: Vector3) -> bool:
	var h := Terrain.H
	var steps := maxi(2, int(a.distance_to(b) / 7.0))
	var d := (b - a) / steps
	var p := a
	for k in steps - 1:
		p += d
		var fx := clampf((p.x + 400.0) * 0.25, 0.0, 199.99)
		var fz := clampf((p.z + 400.0) * 0.25, 0.0, 199.99)
		var q := int(fz) * 201 + int(fx)
		fx -= int(fx)
		fz -= int(fz)
		var h0 := h[q] + (h[q + 1] - h[q]) * fx
		if p.y < h0 + (h[q + 201] + (h[q + 202] - h[q + 201]) * fx - h0) * fz: return false
	return true

## Smoke along the way, counted like Smoke.sight does. Stops counting at cap.
func smoke_between(a: Vector3, b: Vector3, cap: float) -> float:
	if cap == INF:
		return 0.0
	var steps := maxi(1, int(a.distance_to(b) / Smoke.CELL))
	var sum := 0.0
	for k in range(1, steps):
		var p := a.lerp(b, float(k) / steps)
		var s := battle.smoke.at(p.x, p.z)
		if s > 0.05 and p.y < Terrain.at(p.x, p.z) + Smoke.SMOKE_TOP:
			sum += s
			if sum >= cap: break
	return sum

## Groves on the way hide what is behind them. From close by you see a man between the first trees.
func _no_grove(a: Vector3, b: Vector3, in_wood: bool) -> bool:
	if not Terrain.houses.is_empty() and Terrain.behind_house(a, b): return false
	if Terrain.woods.is_empty() or (in_wood and a.distance_to(b) < Config.SIGHT_WOOD):
		return true
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	for w in Terrain.woods:
		var c := Vector2(w.x, w.y)
		if Geometry2D.get_closest_point_to_segment(c, a2, b2).distance_squared_to(c) < w.z * w.z: return Terrain.in_trees(a, b) <= Config.GROVE_VIEW
	return true

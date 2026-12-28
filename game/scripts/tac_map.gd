extends RefCounted
## The small map on the left: the country is painted once per battle, the units are only bars on top of it.
## Loaded by hud.gd. It shows what you know, not what is really there.

const SIZE := Vector2(210, 190)
const WIDE := 700.0            # metres of country from left to right
const K := SIZE.x / WIDE       # pixels per metre
const PAPER := Color(0.93, 0.87, 0.74)
const GOLD := Color(1, 0.82, 0.3)
const MINE := Color(0.36, 0.58, 1.0)
const FOE := Color(0.95, 0.24, 0.18)
var tex: ImageTexture

## Shaded hills, woods, road and fences.
func bake() -> void:
	var w := int(SIZE.x)
	var h := int(SIZE.y)
	var lo := INF
	var hi := -INF
	for y: float in Terrain.H:
		lo = minf(lo, y)
		hi = maxf(hi, y)
	var im := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	# heights first, one more row and column than needed, so that slopes can be read off
	var hs := PackedFloat32Array()
	for j in h + 1:
		for i in w + 1:
			var p := spot(Vector2(i + 0.5, j + 0.5))
			hs.append(Terrain.at(p.x, p.y))
	for j in h:
		for i in w:
			var p := spot(Vector2(i + 0.5, j + 0.5))
			var k := j * (w + 1) + i
			var y := hs[k]
			# light from the upper left, steeper than it really is
			var lit := (hs[k + w + 2] - y) * K / 1.414
			var c := Color(0.27, 0.31, 0.18).lerp(Color(0.62, 0.58, 0.38), (y - lo) / maxf(hi - lo, 6.0))
			match Terrain.crop(p):
				Terrain.Crop.PLOUGH: c = c.lerp(Color(0.36, 0.26, 0.17), 0.35)
				Terrain.Crop.WHEAT: c = c.lerp(Color(0.72, 0.60, 0.28), 0.3)
			# a contour line every 4 metres
			if floorf(y / 4.0) != floorf(hs[k + 1] / 4.0) or floorf(y / 4.0) != floorf(hs[k + w + 1] / 4.0): c = c.darkened(0.13)
			c = c * clampf(1.0 + lit * 2.4, 0.55, 1.5)
			var road := absf(p.x - Terrain.road_x(p.y))
			if road < 5.0: c = c.lerp(Color(0.74, 0.65, 0.48), 0.6 * (1.0 - road / 5.0) + 0.15)
			im.set_pixel(i, j, c)
	for k in Terrain.FA.size():
		for q in range(0, int(Terrain.FL[k]), 2):
			_blend(im, px(Terrain.FA[k] + Terrain.FD[k] * q), Color(0.12, 0.09, 0.06), 0.35)
	for g in Terrain.woods:
		var r := g.z * K
		var c := px(Vector2(g.x, g.y))
		for j in range(int(c.y - r), int(c.y + r) + 2):
			for i in range(int(c.x - r), int(c.x + r) + 2):
				var p := Vector2(i + 0.5, j + 0.5)
				if p.distance_to(c) <= r: _blend(im, p, Color(0.07, 0.2, 0.07) if (i + j * 2) % 3 else Color(0.16, 0.33, 0.12), 0.85)
	tex = ImageTexture.create_from_image(im)

static func _blend(im: Image, p: Vector2, c: Color, a: float) -> void:
	if p.x >= 0.0 and p.y >= 0.0 and p.x < im.get_width() and p.y < im.get_height():
		im.set_pixelv(Vector2i(p), im.get_pixelv(Vector2i(p)).lerp(c, a))

## From the field to the map, and back.
static func px(p: Vector2) -> Vector2: return SIZE * 0.5 + p * K
static func spot(p: Vector2) -> Vector2: return (p - SIZE * 0.5) / K

func draw(hud: Hud, o: Vector2) -> void:
	if tex == null: bake()
	var b := hud.battle
	hud.draw_rect(Rect2(o - Vector2(4, 4), SIZE + Vector2(8, 28)), Hud.INK)
	hud.draw_texture_rect(tex, Rect2(o, SIZE), false)
	hud.draw_rect(Rect2(o, SIZE), Color(PAPER, 0.35), false, 1.0)
	# where you have sent people
	for u: Unit in b.player.sent:
		var s: Dictionary = b.player.sent[u]
		var c := Color(0.55, 1, 0.55, 0.9) if s.cover else Color(GOLD, 0.9)
		var from := _in(u.anchor)
		var to := _in(s.at)
		if from.distance_to(to) > 4.0: hud.draw_dashed_line(o + from, o + to, Color(c, 0.65), 1.0, 3.0)
		_hollow(hud, o + to, s.face, u.half_w, c)
	for u in b.units:
		if u.side != 1 or u.gone: continue
		if b.vision.sees(0, u): _bar(hud, o, u, FOE if u.state != Unit.St.ROUT else Color(FOE, 0.5))
		else:
			var g := b.player.ghost_of(u)
			if not g.is_empty(): _hollow(hud, o + _in(g.at), g.face, u.half_w, Color(1, 0.4, 0.33, 1.0 - 0.8 * (b.time - g.t) / Player.GHOST_TIME))
	for u in b.units:
		if u.side == 0 and not u.gone: _bar(hud, o, u, (MINE if u.yours() else Color(0.45, 0.9, 0.55)) if u.state != Unit.St.ROUT else Color(MINE, 0.5), u in b.player.selected)
	# numbers last, so that no bar covers them
	for u in b.units:
		if u.yours() and not u.gone:
			var c := o + _in(u.anchor) - u.face * 9.0 + Vector2(-10, 4)
			hud.txt(c, str(u.key), 10, GOLD if u in b.player.selected else PAPER, HORIZONTAL_ALIGNMENT_CENTER, 20)
	# the signal post: a mast with a flag. You: a gold arrow that points where you look
	var m := o + _in(b.nets[0].post)
	hud.draw_line(m + Vector2(0, 3), m + Vector2(0, -7), Color.BLACK, 3.0)
	hud.draw_line(m + Vector2(0, 3), m + Vector2(0, -7), PAPER, 1.2)
	hud.draw_rect(Rect2(m + Vector2(0, -7), Vector2(6, 4)), Color.WHITE if b.nets[0].post_down <= 0.0 else Color(0.9, 0.3, 0.2))
	var g := o + _in(b.generals[0].pos)
	var d := b.player.cam_dir()
	for s: float in [-0.55, 0.55]: hud.draw_line(g, g + d.rotated(s) * 26.0, Color(GOLD, 0.35), 1.0, true)
	for q: Array in [[8.0, Color.BLACK], [6.0, GOLD]]:
		hud.draw_colored_polygon(PackedVector2Array([g + d * q[0], g - d * q[0] * 0.7 + d.orthogonal() * q[0] * 0.65, g - d * q[0] * 0.7 - d.orthogonal() * q[0] * 0.65]), q[1])
	hud.txt(o + Vector2(2, SIZE.y + 17), "N", 13, GOLD)
	hud.txt(o + Vector2(16, SIZE.y + 17), "Hides the map", 12, Color(PAPER, 0.75))
	_hollow(hud, o + Vector2(126, SIZE.y + 13), Vector2(0, -1), 14.0, Color(1, 0.4, 0.33))
	hud.txt(o + Vector2(138, SIZE.y + 17), "last seen", 12, Color(PAPER, 0.75))

static func _in(p: Vector2) -> Vector2:
	return px(p).clamp(Vector2(4, 4), SIZE - Vector2(4, 4))

func _bar(hud: Hud, o: Vector2, u: Unit, c: Color, chosen := false) -> void:
	var p := o + _in(u.anchor)
	var r := u.right() * maxf(u.half_w * K, 2.5)
	hud.draw_line(p - r * 1.15, p + r * 1.15, GOLD if chosen else Color(0, 0, 0, 0.8 * c.a), 6.0)
	hud.draw_line(p, p + u.face * 5.5, GOLD if chosen else Color(0, 0, 0, 0.8 * c.a), 3.0)
	hud.draw_line(p - r, p + r, c, 3.6)
	hud.draw_line(p, p + u.face * 5.0, c, 1.5)

func _hollow(hud: Hud, p: Vector2, f: Vector2, half_w: float, c: Color) -> void:
	var r := Vector2(-f.y, f.x) * half_w * K
	var d := f * 2.0
	hud.draw_polyline(PackedVector2Array([p - r - d, p - r + d, p + r + d, p + r - d, p - r - d]), c, 1.2)
	hud.draw_line(p + d, p + f * 5.5, c, 1.2)

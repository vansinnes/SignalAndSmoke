class_name AllyAI extends CommanderAI
## A general who came along with another one. He commands his own men and nobody else's, through his own flags,
## but he fights his friend's battle: he keeps his line beside his friend's, goes when he goes, sends help where it
## is needed, turns his guns on whatever is being attacked, and says what he is doing.
## On your side the friend is you. The enemy's second general does the same for his chief.

var ask := {}                  # what you asked him for with T: {at, foe, t}
var errand := {}               # unit -> until when it is away helping
var helped := {}               # friend's unit -> when he last sent it help
var talk_t := -99.0
var said := {}                 # things he has said -> when
var had_line := false
var row := 0                   # 1: he stands behind the first three and fills the gaps
var lane := 0.0                # which side of his friend: 1 right, -1 left
var friend_from := Vector2.INF # where the friend's line stood when the battle began
var friend_was := Vector2.ZERO # and a few seconds ago
var friend_t := 0.0
var friend_goes := 0.0         # metres a second towards the enemy, below zero when he falls back
var dressed_for := Vector2.INF # where the friend stood when he last placed his line
var gun_t := 0.0

func _begin() -> void:
	style = "attacker"         # no tricks of his own: his friend must be able to count on him
	super()
	advance_at = 1e9           # his friend decides when they go
	var f := _friends(true)
	friend_from = _middle(f)
	friend_was = friend_from
	had_line = not f.is_empty()
	lane = signf((line_at - friend_from).dot(_right()))
	if lane == 0.0: lane = 1.0
	row = corps / 3
	if row > 0: lane = [0.0, 1.0, -1.0][corps % 3]

func where() -> Vector2:
	return _middle(_line())

func asked(at: Vector2, foe: Unit) -> void:
	ask = {at = at, foe = foe, t = t}
	think = minf(think, 0.4)

func _right() -> Vector2:
	return Vector2(-line_face.y, line_face.x)

## The men he is here to help: the corps of the general in command.
func _friends(line_only := false) -> Array:
	return battle.units.filter(func(u: Unit) -> bool: return u.side == side and u.corps == 0 and u.active() and (not line_only or (u.kind == Unit.Kind.INF and not u.is_reserve)))

func _busy(u: Unit) -> bool:
	return float(errand.get(u, -1.0)) > t and u.state != Unit.St.ROUT

func _say(what: String, text: String, every := 30.0) -> void:
	if side != 0 or t - talk_t < 5.0 or t - float(said.get(what, -999.0)) < every:
		return
	talk_t = t
	said[what] = t
	battle.hud.log_line("%s: \"%s\"" % [battle.generals[me].title, text], Color(0.7, 1, 0.72))

func _flank_name() -> String:
	return "right" if lane > 0.0 else "left"

# ---------------------------------------------------------------- together

func _phase() -> void:
	var f := _friends(true)
	super()
	if f.is_empty():
		# his friend's line is gone: now it is his battle alone
		if phase == Phase.FORM: advance_at = 0.0
		if had_line and _friends().size() < 2: _say("alone", "Your line is gone. I will hold them as long as I can!", 999.0)
		return
	var fm := _middle(f)
	if t - friend_t > 4.0:
		friend_goes = lerpf(friend_goes, (fm - friend_was).dot(line_face) / maxf(t - friend_t, 0.1), 0.7)
		friend_was = fm
		friend_t = t
	# he moves when his friend moves
	if phase == Phase.FORM and (fm.distance_to(friend_from) > 16.0 or t > 14.0 and _beside(f).distance_to(line_at) > 30.0):
		phase = Phase.ADVANCE
		sent_t = -99.0
		if friend_goes > 0.2: _say("go", "I'm coming forward with you, on your %s" % _flank_name())
	if phase == Phase.ADVANCE and (dressed_for == Vector2.INF or fm.distance_to(dressed_for) > 14.0) and t - sent_t > 4.0:
		sent_t = -99.0
	if phase == Phase.FIGHT and friend_goes < -0.7 and not _line().any(func(u: Unit) -> bool: return u.state == Unit.St.MELEE):
		_say("back", "I see you falling back. I'll cover you", 60.0)

## The place of his line: beside his friend's, at the same height.
func _beside(f: Array) -> Vector2:
	if row > 0:
		# behind the general in front of him, and into his place when that line has worn thin
		var ahead: Array = battle.units.filter(func(u: Unit) -> bool: return u.side == side and u.corps == corps - 3 and u.active() and u.kind == Unit.Kind.INF and not u.is_reserve)
		var worn := ahead.size() <= 2
		if worn: _say("up", "The line in front of me is worn thin. I'm moving up into it", 999.0)
		var c := _middle(ahead) if not ahead.is_empty() else _middle(f) + _right() * lane * 208.0
		return (c - line_face * (0.0 if worn else 100.0)).clamp(Vector2(-300, -285), Vector2(300, 285))
	var r := _right()
	var mid := _middle(f)
	var edge := -1e9
	for u: Unit in f: edge = maxf(edge, (u.anchor - mid).dot(r) * lane + u.half_w)
	var wide := _line().size() * Config.GENERAL_SPACING * 0.5
	return (mid + r * lane * (edge + 12.0 + wide)).clamp(Vector2(-345 + wide * absf(r.x), -285), Vector2(345 - wide * absf(r.x), 285))

func _next_bound(line: Array) -> void:
	var f := _friends(true)
	if f.is_empty():
		super(line)
		return
	var look_ := Vector2.ZERO
	for u: Unit in f: look_ += u.face
	if look_.length() > 0.3 * f.size(): line_face = line_face.rotated(clampf(line_face.angle_to(look_), -0.35, 0.35)).normalized()
	line_at = _beside(f)
	dressed_for = _middle(f)

## Go in when his friend goes in, or when he can take the men who fight his friend from the side.
func _time_to_attack(line: Array) -> bool:
	var f := _friends(true)
	if f.is_empty(): return super(line)
	var going := 0
	var busy := 0
	for u: Unit in _friends():
		if u.plan in ["attack", "flank", "vcharge"] or u.state in [Unit.St.CHARGE, Unit.St.FLANK, Unit.St.BREAK]: going += 1
		if u.target != null or u.state == Unit.St.MELEE: busy += 1
	if going >= 2 or (going > 0 and f.size() < 3):
		_say("attack", "You attack, so I attack!", 90.0)
		return true
	return t - contact_t > 45.0 and busy >= 2 or t > Config.GENERAL_LATEST * 1.6

# ---------------------------------------------------------------- help

func _first() -> int:
	for u: Unit in errand.keys():
		if errand[u] < t or u.gone or (u.state == Unit.St.HOLD and u.plan == "hold" and t - float(last.get(u, 0.0)) > 8.0): errand.erase(u)
	if not ask.is_empty():
		if _answer(): return 1
	if _against_horse(): return 1
	if _to_the_rescue(): return 1
	if _guns_support(): return 1
	return 0

## You asked, so he sends the two nearest companies that can be spared, or horsemen if they are closer.
func _answer() -> bool:
	var a := ask
	ask = {}
	var foe: Unit = a.foe
	if foe == null:
		var e := _nearest(a.at, false, true)
		if not e.is_empty() and a.at.distance_to(e.at) < 90.0: foe = e.u
	var send := {}
	var list := _spare(a.at, 420.0, true)
	var horse: bool = foe != null and list.size() > 0 and list[0].kind == Unit.Kind.CAV
	for u: Unit in list.slice(0, 1 if horse else 2):
		if horse != (u.kind == Unit.Kind.CAV): continue
		send[u] = {foe = foe} if foe else {at = (a.at + _right() * (send.size() * 40.0 - 20.0)).clamp(Vector2(-345, -290), Vector2(345, 290)), face = line_face}
	if send.is_empty():
		said.erase("cannot")
		_say("cannot", "I have nobody to spare right now", 0.0)
		return false
	for u: Unit in send:
		errand[u] = t + 50.0
		if u.is_reserve: raised[u] = true
	talk_t = -99.0
	_say("asked", "The %s %s on the way" % [" and the ".join(send.keys().map(func(u: Unit) -> String: return u.uname)), "is" if send.size() == 1 else "are"], 0.0)
	_send(("flank" if horse else "attack") if foe else "goto", send)
	return true

## His own units that are free to help somewhere, the best first.
func _spare(at: Vector2, reach: float, anyone := false) -> Array:
	var out: Array = battle.units.filter(func(u: Unit) -> bool:
		if not _own(u) or not u.active() or _busy(u) or _pending(u) or u.morale < 48.0 or u.kind == Unit.Kind.ART or u.n < u.start_n * 0.4: return false
		if not u.state in [Unit.St.HOLD, Unit.St.MOVE, Unit.St.GUARD, Unit.St.SKIRMISH] or u.anchor.distance_to(at) > reach: return false
		# nobody walks away from an enemy who stands right in front of him
		return anyone and u.target == null or u.is_reserve or u.kind == Unit.Kind.CAV or (u.target == null and u.under_fire > 6.0))
	out.sort_custom(func(a: Unit, b: Unit) -> bool: return a.anchor.distance_to(at) - (90.0 if a.is_reserve else 0.0) < b.anchor.distance_to(at) - (90.0 if b.is_reserve else 0.0))
	return out

## Seconds since anybody sent this company help. With two friends at hand they don't both run to the same one.
func _since(f: Unit) -> float:
	var s := 999.0
	for a in battle.ais:
		if a is AllyAI and a.side == side: s = minf(s, a.t - float((a as AllyAI).helped.get(f, -999.0)))
	return s

## Enemy horsemen going for his friend's men are met by his own.
func _against_horse() -> bool:
	for k: Dictionary in _in_sight():
		var e: Unit = k.u
		if e.kind != Unit.Kind.CAV or not e.state in [Unit.St.CHARGE, Unit.St.FLANK, Unit.St.PURSUE]: continue
		for f: Unit in _friends():
			if f.form == Unit.Form.SQUARE or f.anchor.distance_to(e.anchor) > 150.0 or (e.foe != f and f.anchor.distance_to(e.anchor) > 70.0): continue
			if _since(f) < 18.0: continue
			for u: Unit in _spare(e.anchor, 260.0):
				if u.kind != Unit.Kind.CAV or u.tired > Config.GENERAL_SPENT: continue
				helped[f] = t
				errand[u] = t + 25.0
				_say("horse", "My %s ride at their cavalry!" % u.uname, 20.0)
				_send("charge", {u: {foe = e}})
				return true
	return false

## Which of his friend's companies is in the most trouble, and who can take the pressure off it?
func _to_the_rescue() -> bool:
	var worst: Unit
	var from: Unit
	var ws := 16.0
	for f: Unit in _friends():
		if _since(f) < 22.0: continue
		var s := (58.0 - f.morale) * 0.9 + (18.0 if f.state == Unit.St.MELEE else 0.0) + (10.0 if f.n < f.start_n * 0.6 else 0.0)
		var on_him := 0
		var near: Unit
		for k: Dictionary in _in_sight():
			var e: Unit = k.u
			if e.target == f or e.foe == f or (e.kind != Unit.Kind.ART and e.anchor.distance_to(f.anchor) < 55.0):
				on_him += 1
				if near == null or e.anchor.distance_to(f.anchor) < near.anchor.distance_to(f.anchor): near = e
		if near == null: continue
		s += (on_him - 1) * 16.0
		if s > ws:
			ws = s
			worst = f
			from = near
	if worst == null: return false
	for u: Unit in _spare(from.anchor, 270.0):
		if u.kind == Unit.Kind.CAV and (from.form == Unit.Form.SQUARE or u.tired > Config.GENERAL_SPENT): continue
		helped[worst] = t
		errand[u] = t + 45.0
		if u.is_reserve: raised[u] = true
		_say("help", "Hold on! My %s %s to help your %s" % [u.uname, "ride" if u.kind == Unit.Kind.CAV else "are coming", worst.uname], 12.0)
		_send("flank" if u.kind == Unit.Kind.CAV else "attack", {u: {foe = from}})
		return true
	return false

## His guns fire at the company his friend attacks, as long as nobody is in the way of the balls yet.
func _guns_support() -> bool:
	if t < gun_t: return false
	gun_t = t + 6.0
	for f: Unit in _friends():
		var e: Unit = f.plan_foe if f.plan in ["attack", "flank", "vcharge"] else (f.foe if f.state in [Unit.St.CHARGE, Unit.St.FLANK] else null)
		if e == null or not e.active() or not battle.vision.sees(side, e) or f.gap(e) < 50.0: continue
		var fire := {}
		for g: Unit in _all(Unit.Kind.ART):
			if g.state == Unit.St.HOLD and g.at_guns() and g.prefer != e and g.gap(e) < Config.CANNON_RANGE * 0.9 and not _pending(g): fire[g] = {foe = e, at = Vector2.INF}
		if fire.is_empty(): continue
		gun_t = t + 30.0
		_say("guns", "My guns fire at the men your %s attack" % f.uname, 40.0)
		_send("target", fire)
		return true
	return false

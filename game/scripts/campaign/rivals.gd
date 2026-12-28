class_name Rivals
## The other rulers. They follow the same rules as you, pay the same prices and see no further.

static func think(n: String) -> void:
	var S: Dictionary = Realm.S
	var turn: int = S.week + n.unicode_at(0) + n.unicode_at(1)
	_household(n)
	if turn % 2 == 0: _policy(n)
	_generals(n)

# ---------------------------------------------------------------- at home

static func _household(n: String) -> void:
	var N: Dictionary = Realm.S.nat[n]
	var L: Dictionary = N.last
	var income: float = L.get("tax", 0.0) + L.get("customs", 0.0) - L.get("works", 0.0)
	var free: float = income - L.get("army", 0.0)
	var happy := Realm.content(n)
	var war := Realm.foes(n).size() > 0
	N.tax = clampf(N.tax + (0.01 if (N.money < 200.0 or free < 5.0) and happy > 46.0 else (-0.01 if happy < 52.0 or N.money > 1500.0 else 0.0)), 0.10, 0.42)
	var land := Realm.lands(n)
	if land.is_empty(): return
	# soldiers first when there is a war, work for the people otherwise
	var share := 0.64 if war else 0.42
	if L.get("army", 0.0) < income * share and N.money > 220.0:
		var place := -1
		var bs := 1e9
		var front := _front(n)
		for i: int in land:
			var p: Dictionary = Realm.S.prov[i]
			if p.b.barracks < 1 or p.drill.size() >= p.b.barracks or p.garrison.size() > 7 or not p.siege.is_empty(): continue
			var s: float = World.city(i).distance_to(front) - p.b.barracks * 130.0
			if s < bs:
				bs = s
				place = i
		if place >= 0:
			var pick: String = ["line", "line", "line", "light", "grenadier", "hussar", "dragoon", "gunner"].pick_random()
			if Realm.S.prov[place].b.barracks < Realm.TROOP[pick].level: pick = "line"
			if Realm.can_pay(n, pick) != "": pick = "line"
			Realm.train(place, pick)
	if N.money > 560.0 or (not war and N.money > 330.0):
		var best := []
		for i: int in land:
			var p: Dictionary = Realm.S.prov[i]
			if p.works.size() > 0 or not p.siege.is_empty(): continue
			for k: String in Realm.BUILD:
				if p.b[k] >= Realm.most(i, k): continue
				var s := randf() * 6.0
				var g: String = Realm.BUILD[k].good
				if g != "":
					s += Realm.yields(i, k, 1) * Realm.PRICE[g] * 2.5 + clampf((80.0 - N.stock[g]) * 0.2, -8.0, 16.0)
					if g == "food" and L.get("goods", {}).get("food", 0.0) < 0.0: s += 14.0
				elif k == "barracks": s += 6.0 if p.b[k] > 0 else (4.0 if land.size() > 12 else -4.0)
				else: s += 5.0 if p.b[k] == 0 else 1.0
				if best.is_empty() or s > best[0]: best = [s, i, k]
		if best.size() > 0: Realm.start_work(best[1], best[2])
	# transports, for those who can't walk to the war
	if war and _island(n):
		var have := 0
		for f: Dictionary in Realm.S.fleets.values():
			if f.nat == n: have += f.ships
		if have < 5 and N.money > 500.0:
			var c := Realm.capital(n)
			if Realm.S.prov[c].b.port > 0 and Realm.S.prov[c].drill.size() < 2: Realm.train(c, "ship")

## Is there an enemy on the same landmass as the capital?
static func _island(n: String) -> bool:
	var m := World.mass[Realm._c(World.city(Realm.capital(n)))]
	for f: String in Realm.foes(n):
		for i: int in Realm.lands(f):
			if World.mass[Realm._c(World.city(i))] == m: return false
	return true

static func _front(n: String) -> Vector2:
	var home := World.city(Realm.capital(n))
	var best := home
	var bd := 1e9
	var worry := Realm.foes(n)
	if worry.is_empty():
		for o: String in Realm.nations():
			if o != n and Realm.S.nat[o].alive and Realm.pact(n, o).rel < -30.0: worry.append(o)
	for f: String in worry:
		for i: int in Realm.lands(f):
			var d := World.city(i).distance_to(home)
			if d < bd:
				bd = d
				best = World.city(i)
	return best

# ---------------------------------------------------------------- the generals

static func _generals(n: String) -> void:
	var S: Dictionary = Realm.S
	var war := Realm.foes(n).size() > 0
	# new companies march out of the barracks when there are enough of them
	for i: int in Realm.lands(n):
		var p: Dictionary = S.prov[i]
		if p.garrison.is_empty(): continue
		for a: Dictionary in S.armies.values():
			if a.nat == n and a.ship == 0 and a.pos.distance_to(World.city(i)) < 12.0:
				while p.garrison.size() > 0 and a.units.size() < Realm.STACK: a.units.append(p.garrison.pop_front())
		if p.garrison.size() >= (4 if war else 6) and S.armies.values().filter(func(a: Dictionary) -> bool: return a.nat == n).size() < 7:
			if S.nat[n].money < Realm.HIRE + 40: continue
			S.nat[n].money -= Realm.HIRE
			Realm.raise(n, World.city(i), p.garrison.duplicate())
			p.garrison.clear()
	for a: Dictionary in S.armies.values():
		if a.nat != n: continue
		if a.ship != 0: continue
		# two weak armies side by side become one
		for b: Dictionary in S.armies.values():
			if b.nat == n and b.id != a.id and b.ship == 0 and b.pos.distance_to(a.pos) < 14.0 and a.units.size() + b.units.size() <= Realm.STACK and S.armies.has(a.id) and a.with == 0 and b.with == 0: Realm.merge(a, b)
			# and two strong ones march together against a common enemy
			elif war and S.armies.has(a.id) and S.armies.has(b.id) and b.nat == n and b.id != a.id and a.with == 0 and b.with == 0 and b.ship == 0 and b.pos.distance_to(a.pos) < 60.0 and Realm.group(a).size() + Realm.group(b).size() <= 2: Realm.join_up(a, b)
		if not S.armies.has(a.id): continue
		if not war and Realm.group(a).size() > 1: Realm.part(a)
		if a.with != 0: continue
		_general(n, a, war)

static func _general(n: String, a: Dictionary, war: bool) -> void:
	var S: Dictionary = Realm.S
	var mine := Realm.power(Realm.team(a))
	var P: Dictionary = a.plan
	var whole := 0.0
	for u: Dictionary in Realm.team(a): whole += Realm.TROOP[u.look].power
	# an enemy army close by comes before everything else
	var near: Dictionary = {}
	var nd := 390.0
	for e: Dictionary in S.armies.values():
		if e.ship == 0 and Realm.at_war(n, e.nat) and e.pos.distance_to(a.pos) < nd and Realm.sees(n, e.pos):
			nd = e.pos.distance_to(a.pos)
			near = e
	if not near.is_empty() and a.shy <= S.week:
		var his := Realm.power(Realm.team(near))
		var help := 0.0
		for b: Dictionary in S.armies.values():
			if Realm.group(b)[0].id != a.id and Realm.allied(n, b.nat) and b.ship == 0 and b.pos.distance_to(near.pos) < 90.0: help += Realm.power(b.units) * 0.35
		var ground: float = {3: 1.18, 4: 1.35, 2: 1.12}.get(World.kind_at(near.pos), 1.0)
		if mine + help > his * ground * 1.02:
			if P.get("prey", 0) != near.id or true: Realm.order(a, near.pos)
			a.plan = {what = "hunt", prey = near.id, week = S.week}
			return
		if his > mine * 1.35 and nd < 240.0:
			var b := _refuge(n, a, near.pos)
			if b != Vector2.INF: Realm.order(a, b)
			a.plan = {what = "rest", week = S.week}
			return
	if a.path.size() > 0 and P.get("what", "") != "hunt":
		# on the way already. Think again if the place has changed hands
		if P.get("what", "") == "take" and not Realm.at_war(n, S.prov[P.prov].owner): Realm.halt(a)
		else: return
	var here := World.prov_at(a.pos)
	if mine < whole * 0.62 and here >= 0 and Realm.allied(n, S.prov[here].owner):
		a.plan = {what = "rest", week = S.week}
		return
	if mine < whole * 0.45 and war:
		var b := _refuge(n, a, a.pos + Vector2(1, 0))
		if b != Vector2.INF: Realm.order(a, b)
		a.plan = {what = "rest", week = S.week}
		return
	if here >= 0 and Realm.at_war(n, S.prov[here].owner) and a.pos.distance_to(World.city(here)) < 9.0: return   # taking the town
	if S.week < int(P.get("wait", 0)): return
	if war:
		var t := _target(n, a)
		if t >= 0:
			var no := Realm.order(a, World.city(t))
			if no == "":
				a.plan = {what = "take", prov = t, week = S.week}
				return
		a.plan = {what = "wait", wait = S.week + 1}
	# nothing to take: stand where trouble is most likely
	if randf() < 0.6:
		var post := _post(n)
		if post >= 0 and World.city(post).distance_to(a.pos) > 25.0: Realm.order(a, World.city(post))
		a.plan = {what = "guard", wait = S.week + randi_range(1, 3)}

static func _refuge(n: String, a: Dictionary, from: Vector2) -> Vector2:
	var best := Vector2.INF
	var bs := 1e9
	for i: int in Realm.lands(n):
		var c := World.city(i)
		if World.mass[Realm._c(c)] != World.mass[Realm._c(a.pos)]: continue
		var s: float = c.distance_to(a.pos) - c.distance_to(from) * 1.1 - Realm.S.prov[i].b.barracks * 25.0
		if s < bs:
			bs = s
			best = c
	return best

## Which enemy town to go for: near, rich, badly guarded, and not already somebody else's job.
static func _target(n: String, a: Dictionary) -> int:
	var S: Dictionary = Realm.S
	var best := -1
	var bs := 1e9
	var m := World.mass[Realm._c(a.pos)]
	var ships := 0
	for f: Dictionary in S.fleets.values():
		if f.nat == n and f.cargo == 0: ships = maxi(ships, f.ships)
	var can_sail: bool = ships * Realm.SHIP.carry >= Realm.team(a).size() and a.units.size() >= 5 and S.week > 2 and Realm.power(a.units) > 5.0
	for i in S.prov.size():
		var p: Dictionary = S.prov[i]
		if not (Realm.at_war(n, p.owner) or (p.core == n and p.owner != n and Realm.at_war(n, p.owner))): continue
		var c := World.city(i)
		var over := World.mass[Realm._c(c)] != m
		if over and not (can_sail and World.prov[i].port): continue
		var s: float = c.distance_to(a.pos) * (0.45 if over else 1.0) + (380.0 if over else 0.0) - minf(p.people * 0.03, 70.0)
		if p.core == n: s -= 160.0
		if World.prov[i].city == Realm.CAPITAL[p.owner]: s -= 60.0
		if World.kind_at(c) == 4: s += 70.0
		for b: Dictionary in S.armies.values():
			if b.nat == n and b.id != a.id and b.plan.get("prov", -1) == i: s += 220.0
			if Realm.at_war(n, b.nat) and b.pos.distance_to(c) < 90.0 and Realm.sees(n, b.pos): s += (130.0 if over else 45.0) * maxf(Realm.power(b.units) - Realm.power(a.units) * (0.6 if over else 1.0), -2.0)
		if s < bs:
			bs = s
			best = i
	return best if bs < 1100.0 else -1

static func _post(n: String) -> int:
	var front := _front(n)
	var best := -1
	var bs := 1e9
	for i: int in Realm.lands(n):
		var s := World.city(i).distance_to(front) + randf() * 160.0
		if s < bs:
			bs = s
			best = i
	return best

# ---------------------------------------------------------------- letters to other courts

static func _policy(n: String) -> void:
	var S: Dictionary = Realm.S
	var mine := Realm.might(n)
	var foes := Realm.foes(n)
	for o: String in Realm.nations():
		if o == n or not S.nat[o].alive: continue
		var t := Realm.pact(n, o)
		if t.war:
			if Realm.would(n, o, "peace")[0] > 0.0:
				if o == S.me: _write({kind = "peace", from = n, money = 0.0})
				elif Realm.would(o, n, "peace")[0] > -6.0: Realm.make_peace(n, o)
			continue
		if not t.trade and randf() < 0.3 and Realm.would(n, o, "trade")[0] > 0.0:
			if o == S.me: _write({kind = "trade", from = n})
			elif Realm.would(o, n, "trade")[0] > 0.0: Realm.agree(n, o, "trade")
		if not t.ally and randf() < 0.2 and Realm.would(n, o, "ally")[0] > 0.0:
			if o == S.me: _write({kind = "ally", from = n})
			elif Realm.would(o, n, "ally")[0] > 0.0: Realm.agree(n, o, "ally")
		# old grudges, when he feels strong enough and has his hands free
		if not t.ally and t.rel < -42.0 and int(t.truce) < S.week and S.week > 0 and S.nat[n].weary < 30.0 and foes.size() < 2 and n in Realm.GREAT:
			var with := mine
			for f: String in Realm.friends(n):
				if Realm.at_war(f, o) or Realm.pact(f, o).rel < 0.0: with += Realm.might(f) * 0.5
			var against := Realm.might(o)
			for f: String in Realm.friends(o): against += Realm.might(f) * 0.35
			if with > against * 0.95 and randf() < 0.45:
				Realm.declare(n, o)
				return
	# neighbours who grow too strong are liked less
	for o: String in Realm.GREAT:
		if o != n and S.nat[o].alive and not Realm.allied(n, o):
			var taken: int = S.prov.filter(func(p: Dictionary) -> bool: return p.owner == o and p.core != o).size()
			Realm.pact(n, o).rel = maxf(-100.0, Realm.pact(n, o).rel - minf(taken * 0.3, 3.5))

static func _write(m: Dictionary) -> void:
	var S: Dictionary = Realm.S
	for q: Dictionary in S.mail:
		if q.get("from", "") == m.from and q.kind == m.kind: return
	var k: String = "asked_" + str(m.kind)
	if S.week - int(S.nat[m.from].get(k, -99)) < (10 if m.kind == "trade" else 5): return
	S.nat[m.from][k] = S.week
	S.mail.append(m)

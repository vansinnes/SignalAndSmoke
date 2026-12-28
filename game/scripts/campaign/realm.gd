class_name Realm
## The campaign itself: every nation, its people, money, goods, armies, ships and treaties.
## All of it lies in one dictionary, S, so that saving is just writing it down. One turn is one week.

const GOODS := ["food", "lumber", "iron", "coal", "textiles"]
const GOOD_NAMES := {food = "Food", lumber = "Lumber", iron = "Iron", coal = "Coal", textiles = "Textiles"}
const PRICE := {food = 1.0, lumber = 2.2, iron = 4.5, coal = 2.6, textiles = 5.0}
const GREAT := ["fr", "gb", "at", "pr", "ru", "es", "se", "by"]
const SMALL := ["dk", "pt", "na", "ot", "ch"]
const FILE := "user://campaign.sav"
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const DAYS := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

const BUILD := {   # what can be built in a province. work: thousands of people employed by each level
	farm = {name = "Farms", good = "food", out = 1.6, work = 26, money = 260, lumber = 44, iron = 0, weeks = 3, text = "Feeds the people and the armies."},
	mill = {name = "Lumber mills", good = "lumber", out = 1.3, work = 16, money = 240, lumber = 11, iron = 9, weeks = 3, text = "Lumber for buildings, gun carriages and ships."},
	iron = {name = "Iron works", good = "iron", out = 0.8, work = 20, money = 420, lumber = 66, iron = 0, weeks = 5, text = "Ore and furnaces. Every load of iron burns half a load of coal."},
	coal = {name = "Coal mines", good = "coal", out = 1.3, work = 20, money = 340, lumber = 55, iron = 13, weeks = 4, text = "Coal for the iron works and the gun foundries."},
	loom = {name = "Textile mills", good = "textiles", out = 0.9, work = 24, money = 380, lumber = 55, iron = 18, weeks = 4, text = "Cloth for uniforms, and the best goods to sell."},
	port = {name = "Port", good = "", out = 0.0, work = 12, money = 500, lumber = 132, iron = 22, weeks = 5, text = "Trade ships call here. Builds transport ships."},
	barracks = {name = "Barracks", good = "", out = 0.0, work = 4, money = 450, lumber = 88, iron = 33, weeks = 4, text = "Trains soldiers. Level 2 adds grenadiers, hussars and guns, level 3 dragoons."},
}
const DEPOSIT := {farm = 0, mill = 1, iron = 2, coal = 3, loom = 4}   # place in a province's list of riches
const TROOP := {   # one company or squadron. Its men stand for a thousand of the people
	line = {name = "Line infantry", men = 120, money = 120, textiles = 30, iron = 20, lumber = 5, coal = 0, weeks = 2, keep = 3.2, food = 1.0, level = 1, power = 1.0},
	light = {name = "Light infantry", men = 80, money = 130, textiles = 25, iron = 20, lumber = 5, coal = 0, weeks = 2, keep = 3.2, food = 0.8, level = 1, power = 0.95},
	grenadier = {name = "Grenadiers", men = 120, money = 190, textiles = 40, iron = 25, lumber = 5, coal = 0, weeks = 3, keep = 4.6, food = 1.0, level = 2, power = 1.35},
	hussar = {name = "Hussars", men = 40, money = 210, textiles = 20, iron = 15, lumber = 5, coal = 0, weeks = 3, keep = 4.6, food = 1.6, level = 2, power = 1.0},
	dragoon = {name = "Dragoons", men = 40, money = 270, textiles = 20, iron = 30, lumber = 5, coal = 0, weeks = 3, keep = 5.6, food = 1.8, level = 3, power = 1.4},
	gunner = {name = "Artillery battery", men = 24, money = 340, textiles = 10, iron = 100, lumber = 55, coal = 30, weeks = 4, keep = 6.0, food = 1.2, level = 2, power = 1.3},
}
const SHIP := {money = 260, lumber = 110, textiles = 30, iron = 16, weeks = 1, carry = 2, keep = 2.0}   # a transport takes two companies
const STACK := 10            # most units in one army, as many as a battle has room for
const WEEK_MARCH := 270.0    # kilometres on good ground
const WEEK_SAIL := 480.0 
const CONTACT := 26.0        # armies this close fight
const TAKES := 2             # the week you arrive and the one after, then an undefended city is yours
const SIGHT := 170.0
const TOGETHER := 3          # armies that can march and fight as one, each under its own general
const SUPPORT := 45.0        # friends this close come to the battle
const HIRE := 160            # what a general costs, and what he wants each week
const PAY := 4.0
const USE := {lumber = 0.00011, coal = 0.00012, textiles = 0.00016}   # what a thousand people need each week for themselves
const MANNERS := {bold = ["Bold", "Attacks hard: 12% stronger when he attacks"], steady = ["Steady", "Hard to move: 12% stronger when he defends"],
	swift = ["Swift", "His army marches 20% further"], careful = ["Careful", "His army gets its men back twice as fast"]}
const TAX_MAX := 0.6

const RULER := {fr = "Emperor Napoleon I", gb = "King George III", at = "Emperor Francis II", pr = "King Frederick William III", ru = "Tsar Alexander I", es = "King Charles IV", se = "King Gustav IV Adolf",
	by = "Elector Maximilian", dk = "Crown Prince Frederik", pt = "Prince Regent João", na = "King Ferdinand IV", ot = "Sultan Selim III", ch = "Landammann Glutz"}
const LEADERS := {
	fr = ["Davout", "Ney", "Lannes", "Soult", "Masséna", "Murat", "Bernadotte", "Augereau", "Marmont", "Oudinot"], gb = ["Wellesley", "Moore", "Baird", "Paget", "Hill", "Cathcart", "Beresford", "Graham"],
	at = ["Archduke Charles", "Mack", "Archduke John", "Liechtenstein", "Schwarzenberg", "Kienmayer", "Hiller", "Bellegarde"], pr = ["Blücher", "Hohenlohe", "Brunswick", "Yorck", "Kalckreuth", "L'Estocq", "Tauentzien"],
	ru = ["Kutuzov", "Bagration", "Bennigsen", "Barclay de Tolly", "Buxhoeveden", "Dokhturov", "Miloradovich", "Tolstoy"], es = ["Castaños", "Blake", "La Romana", "Cuesta", "Palafox", "Reding", "Solano"],
	se = ["von Essen", "Klingspor", "Adlercreutz", "von Döbeln", "Toll", "Armfelt"], by = ["Wrede", "Deroy", "Minucci", "von Franquemont", "von Zezschwitz", "Siebein"],
	dk = ["von Ewald", "Peymann", "Castenschiold", "Prince Christian August"], pt = ["Gomes Freire", "Forbes", "Silveira", "Leite"], na = ["Damas", "Pignatelli", "Bourcard", "Rosenheim"],
	ot = ["Alemdar Mustafa", "Hafiz Ismail", "Kör Yusuf", "Hüsrev Pasha", "Ali Pasha"], ch = ["von Wattenwyl", "Ziegler", "Bachmann"]}
const NAMES := {fr = "France", gb = "Britain", at = "Austria", pr = "Prussia", ru = "Russia", es = "Spain", se = "Sweden", by = "German States", dk = "Denmark-Norway", pt = "Portugal", na = "Naples", ot = "Ottoman Empire", ch = "Switzerland"}
const PEOPLE := {fr = "French", gb = "British", at = "Austrian", pr = "Prussian", ru = "Russian", es = "Spanish", se = "Swedish", by = "German", dk = "Danish", pt = "Portuguese", na = "Neapolitan", ot = "Ottoman", ch = "Swiss"}
const COLOUR := {fr = Color(0.16, 0.28, 0.62), gb = Color(0.70, 0.13, 0.13), at = Color(0.86, 0.80, 0.62), pr = Color(0.14, 0.17, 0.24), ru = Color(0.16, 0.42, 0.22), es = Color(0.86, 0.62, 0.10), se = Color(0.20, 0.55, 0.72),
	by = Color(0.45, 0.62, 0.84), dk = Color(0.80, 0.36, 0.30), pt = Color(0.12, 0.45, 0.45), na = Color(0.62, 0.36, 0.62), ot = Color(0.52, 0.30, 0.12), ch = Color(0.45, 0.42, 0.40)}
const CAPITAL := {fr = "Paris", gb = "London", at = "Vienna", pr = "Berlin", ru = "St. Petersburg", es = "Madrid", se = "Stockholm", by = "Munich", dk = "Copenhagen", pt = "Lisbon", na = "Naples", ot = "Constantinople", ch = "Bern"}

static var S := {}                # the whole game
static var news: Array = []       # what happened during the last turn: [text, colour, where]
static var chosen := ""           # nation picked on the opening screen

# ---------------------------------------------------------------- the beginning

static func nations() -> Array:
	return GREAT + SMALL

static func new_game(me: String) -> void:
	World.build()
	World.forget()
	seed(Time.get_ticks_usec())
	S = {version = 2, week = 0, me = me, nat = {}, prov = [], armies = {}, fleets = {}, pact = {}, next = 1, log = [], fights = [], mail = [], won = false}
	for p: Dictionary in World.prov:
		var r: Array = p.res
		var b := {farm = int(r[0]) - (1 if r[0] > 1 else 0), mill = 1 if r[1] >= 2 else 0, iron = int(r[2] >= 1) + int(r[2] >= 3), coal = int(r[3] >= 1) + int(r[3] >= 3), loom = int(r[4] >= 1) + int(r[4] >= 3), port = 1 if p.port else 0, barracks = 0}
		S.prov.append({owner = p.owner, core = p.owner, people = float(p.pop), happy = 64.0, b = b, works = [], drill = [], garrison = [], siege = {}, quiet = 0, held = 999})
	for n: String in nations():
		var land := lands(n)
		var pop := 0.0
		for i: int in land: pop += S.prov[i].people
		S.nat[n] = {money = 250.0 + pop * 0.014, tax = 0.22, weary = 0.0, alive = true, stock = {food = 120.0, lumber = 90.0, iron = 45.0, coal = 35.0, textiles = 60.0}, staff = [], market = [], deal = {food = 0, lumber = 0, iron = 0, coal = 0, textiles = 0}, last = {}, names = 0, plan = {}}
		var cap := capital(n)
		S.prov[cap].b.barracks = 3 if n in GREAT else 2
	for c: String in ["Lille", "Strasbourg", "Milan", "Lyon", "Edinburgh", "Dublin", "Prague", "Buda", "Lemberg", "Venice", "Königsberg", "Breslau", "Warsaw", "Moscow", "Kiev", "Vilna", "Riga", "Barcelona", "Cádiz", "Corunna", "Gothenburg", "Åbo", "Dresden", "Stuttgart", "Hanover", "Sofia", "Adrianople", "Christiania", "Palermo", "Porto", "Liverpool"]:
		S.prov[find(c)].b.barracks = 2 if c in ["Lille", "Strasbourg", "Prague", "Moscow", "Königsberg", "Milan", "Barcelona", "Gothenburg", "Dresden", "Dublin", "Adrianople"] else 1
	for a: Array in [["fr", "gb", -90, "war"], ["es", "gb", -60, "war"], ["fr", "es", 45, "ally"], ["fr", "by", 40, "ally"], ["at", "gb", 45, "ally"], ["at", "ru", 50, "ally"], ["gb", "ru", 40, "ally"], ["gb", "se", 40, "ally"], ["gb", "pt", 60, "ally"], ["fr", "at", -72, ""], ["fr", "ru", -45, ""], ["fr", "se", -50, ""], ["fr", "pr", -10, ""], ["at", "by", -40, ""],
			["pr", "ru", 25, ""], ["pr", "at", 5, ""], ["ru", "ot", -40, ""], ["at", "ot", -15, ""], ["fr", "ot", 20, ""], ["na", "gb", 30, ""], ["na", "at", 25, ""], ["na", "fr", -30, ""], ["dk", "gb", 0, ""], ["dk", "se", -20, ""], ["ch", "fr", 25, ""], ["ru", "se", 15, ""], ["pt", "es", -10, ""], ["pt", "fr", -20, ""], ["gb", "pr", 15, ""]]:
		var t := pact(a[0], a[1])
		t.rel = float(a[2])
		t.war = a[3] == "war"
		t.ally = a[3] == "ally"
		if t.ally: t.trade = true
	for a: Array in [["dk", "gb"], ["dk", "pr"], ["ch", "fr"], ["ch", "by"], ["ot", "fr"], ["ot", "gb"], ["na", "gb"], ["pr", "gb"], ["pr", "ru"], ["es", "pt"], ["se", "pr"], ["at", "pr"], ["by", "pr"], ["ru", "dk"]]: pact(a[0], a[1]).trade = true
	const G := "grenadier"; const L := "line"; const I := "light"; const H := "hussar"; const D := "dragoon"; const A := "gunner"
	for a: Array in [["fr", "Lille", [G, L, L, L, I, H, D, A]], ["fr", "Strasbourg", [G, L, L, L, I, H, A]], ["fr", "Milan", [L, L, L, I, D, A]], ["fr", "Paris", [L, L, H]], ["gb", "London", [G, L, L, I, I, H, A]], ["gb", "Dublin", [L, L, I]],
			["at", "Vienna", [G, L, L, L, I, H, A]], ["at", "Linz", [G, L, L, L, I, H, D, A]], ["at", "Venice", [L, L, L, I, H, A]], ["pr", "Berlin", [G, L, L, L, I, H, D, A]], ["pr", "Magdeburg", [L, L, L, I, H, A]], ["pr", "Warsaw", [L, L, I]],
			["ru", "Brest-Litovsk", [G, L, L, L, I, H, A]], ["ru", "St. Petersburg", [G, G, L, L, I, D, A]], ["ru", "Kiev", [L, L, L, I, H, A]], ["ru", "Vilna", [L, L, L, I, H]], ["es", "Madrid", [G, L, L, I, H, A]], ["es", "Barcelona", [L, L, L, I, D]], ["es", "Cádiz", [L, L, I]],
			["se", "Stockholm", [G, L, L, I, H, A]], ["se", "Stralsund", [L, L, I]], ["se", "Åbo", [L, L, I, H]], ["by", "Munich", [G, L, L, L, I, H, A]], ["by", "Dresden", [L, L, L, H, A]], ["by", "Hanover", [L, L, I]], ["dk", "Copenhagen", [L, L, I, H, A]], ["pt", "Lisbon", [L, L, I, H]], ["na", "Naples", [L, L, I, H]],
			["ot", "Adrianople", [L, L, L, I, H, H, A]], ["ot", "Bucharest", [L, L, I, H]], ["ch", "Bern", [L, L, I]]]:
		var units := []
		for look: String in a[2]: units.append(recruit(a[0], look))
		raise(a[0], World.city(find(a[1])), units)
	for f: Array in [["gb", "London", 4], ["gb", "Cork", 2], ["fr", "Lille", 3], ["fr", "Marseille", 2], ["es", "Cádiz", 2], ["se", "Stockholm", 3], ["dk", "Copenhagen", 3], ["ru", "St. Petersburg", 2], ["na", "Naples", 2], ["ot", "Constantinople", 2], ["pt", "Lisbon", 1]]:
		launch(f[0], World.harbour(find(f[1])), f[2])
	S.nat[me].staff.append(_someone(me))
	fresh_market()
	for n: String in nations(): _purse(n, true)
	say("1 September 1805. You rule %s." % title(me), Color(1, 0.85, 0.4))

static func title(n: String) -> String:
	return NAMES[n]

## With the article where English wants one.
static func the(n: String) -> String:
	return "the " + NAMES[n] if n in ["by", "ot"] else NAMES[n]

static func find(city: String) -> int:
	for i in World.prov.size():
		if World.prov[i].city == city: return i
	push_error("No such city: " + city)
	return 0

static func capital(n: String) -> int:
	var i := find(CAPITAL[n])
	if S.prov[i].owner == n: return i
	var best := -1
	for k: int in lands(n):
		if best < 0 or S.prov[k].people > S.prov[best].people: best = k
	return best

static func lands(n: String) -> Array:
	return range(S.prov.size()).filter(func(i: int) -> bool: return S.prov[i].owner == n)

static func date(week: int = S.week) -> String:
	var d := week * 7 + 243     # 1 September
	var y := 1805
	while d >= 365:
		d -= 365
		y += 1
	var m := 0
	while d >= DAYS[m]:
		d -= DAYS[m]
		m += 1
	return "%d %s %d" % [d + 1, MONTHS[m], y]

static func winter() -> bool:
	var d := int(S.week * 7 + 243) % 365
	return d < 70 or d > 325

static func say(t: String, c := Color(0.93, 0.87, 0.74), where := Vector2.INF) -> void:
	news.append([t, c, where])
	S.log.append([S.week, t, c, where])
	if S.log.size() > 160: S.log.pop_front()

# ---------------------------------------------------------------- treaties

static func pact(a: String, b: String) -> Dictionary:
	var k := a + "|" + b if a < b else b + "|" + a
	if not S.pact.has(k): S.pact[k] = {rel = 0.0, war = false, ally = false, trade = false, truce = -1, since = 0}
	return S.pact[k]

static func at_war(a: String, b: String) -> bool:
	return a != b and pact(a, b).war

static func allied(a: String, b: String) -> bool:
	return a == b or pact(a, b).ally

static func foes(n: String) -> Array:
	return nations().filter(func(o: String) -> bool: return o != n and S.nat[o].alive and at_war(n, o))

static func friends(n: String) -> Array:
	return nations().filter(func(o: String) -> bool: return o != n and S.nat[o].alive and pact(n, o).ally)

static func may_enter(n: String, i: int) -> bool:
	var o: String = S.prov[i].owner
	return o == n or allied(n, o) or at_war(n, o)

## Declaring war brings in the friends of the one who is attacked, and asks the friends of the one who attacks.
static func declare(a: String, b: String) -> void:
	if at_war(a, b) or a == b: return
	_to_war(a, b)
	say("%s declares war on %s!" % [title(a), the(b)], Color(1, 0.45, 0.35), World.city(capital(b)))
	for f: String in friends(b):
		if f != a and not at_war(f, a):
			if f == S.me: S.mail.append({kind = "join", from = b, foe = a})
			else:
				_to_war(f, a)
				say("%s stands by %s and goes to war with %s" % [title(f), the(b), the(a)], Color(1, 0.6, 0.4))
	for f: String in friends(a):
		if f != b and not at_war(f, b) and not allied(f, b) and pact(f, b).rel < 15.0:
			if f == S.me: S.mail.append({kind = "join", from = a, foe = b})
			elif randf() < 0.75:
				_to_war(f, b)
				say("%s follows %s into the war against %s" % [title(f), the(a), the(b)], Color(1, 0.6, 0.4))

static func _to_war(a: String, b: String) -> void:
	var t := pact(a, b)
	t.war = true
	t.ally = false
	t.trade = false
	t.since = S.week
	t.rel = minf(t.rel - 45.0, -50.0)
	for o: String in nations():
		if o != a and o != b and S.nat[o].alive:
			if allied(o, b): pact(o, a).rel = maxf(pact(o, a).rel - 20.0, -100.0)
			if at_war(o, b): pact(o, a).rel = minf(pact(o, a).rel + 12.0, 100.0)

## Everyone keeps what he holds. pays: what a gives b, less than zero if b pays.
static func make_peace(a: String, b: String, pays := 0.0) -> void:
	var t := pact(a, b)
	t.war = false
	t.truce = S.week + 16
	t.rel = maxf(t.rel, -35.0)
	S.nat[a].money -= pays
	S.nat[b].money += pays
	for n: String in [a, b]: S.nat[n].weary = maxf(0.0, S.nat[n].weary - 18.0)
	for p: Dictionary in S.prov:
		if (p.owner == a and p.core == b) or (p.owner == b and p.core == a): p.held = maxi(p.held, 10)
	S.fights = S.fights.filter(func(f: Dictionary) -> bool: return not (side_of(f.a) in [a, b] and side_of(f.d) in [a, b]))
	for r: Dictionary in S.armies.values(): _send_home_if_lost(r)
	say("%s and %s make peace" % [title(a), the(b)], Color(0.6, 1, 0.65))

## An army on ground that has just become neutral goes back to its own country.
static func _send_home_if_lost(r: Dictionary) -> void:
	var i := World.prov_at(r.pos)
	if r.ship == 0 and i >= 0 and not may_enter(r.nat, i):
		var best := -1
		for k: int in lands(r.nat):
			if World.mass[_c(World.city(k))] == World.mass[_c(r.pos)] and (best < 0 or World.city(k).distance_to(r.pos) < World.city(best).distance_to(r.pos)): best = k
		if best < 0: best = capital(r.nat)
		if best >= 0:
			r.pos = World.city(best)
			r.path = PackedVector2Array()

static func _c(p: Vector2) -> int:
	var c := World.at(p)
	return c.y * World.gw + c.x

## How strong a nation is in the field, in line companies.
static func might(n: String) -> float:
	var s := 0.0
	for a: Dictionary in S.armies.values():
		if a.nat == n: s += power(a.units)
	for i: int in lands(n): s += power(S.prov[i].garrison) * 0.8
	return s

static func power(units: Array) -> float:
	var s := 0.0
	for u: Dictionary in units: s += TROOP[u.look].power * u.n / float(TROOP[u.look].men) * (1.0 + 0.12 * u.xp)
	return s

## Would this nation say yes? Returns [score, words]: yes above 0.
static func would(n: String, o: String, what: String, money := 0.0) -> Array:
	var t := pact(n, o)
	var income: float = maxf(S.nat[n].last.get("tax", 50.0), 20.0)
	var s := -100.0
	match what:
		"trade":
			s = t.rel + 25.0
			if t.war: s = -100.0
		"ally":
			s = t.rel - 38.0 + 9.0 * foes(n).filter(func(f: String) -> bool: return at_war(o, f)).size() - 6.0 * friends(n).size()
			if t.war or friends(n).any(func(f: String) -> bool: return at_war(o, f)): s = -100.0
			elif foes(o).any(func(f: String) -> bool: return not at_war(n, f) and pact(n, f).rel > -5.0): s -= 18.0
		"peace":
			var lost := 0
			var won := 0
			for p: Dictionary in S.prov:
				if p.core == n and p.owner == o: lost += 1
				if p.core == o and p.owner == n: won += 1
			s = S.nat[n].weary * 0.9 + (might(o) / maxf(might(n), 0.5) - 1.0) * 22.0 + lost * 5.0 - won * 3.0 + clampf(money / income, -40.0, 40.0) * 2.2 - 34.0 - maxf(0.0, 6.0 - (S.week - int(t.since))) * 7.0
			s += (foes(n).size() - 1) * 5.0
	return [s, "will agree" if s > 12.0 else ("will probably agree" if s > 0.0 else ("hesitates" if s > -12.0 else ("is not interested" if s > -40.0 else "refuses outright")))]

static func agree(a: String, b: String, what: String, money := 0.0) -> void:
	var t := pact(a, b)
	match what:
		"trade":
			t.trade = true
			t.rel = minf(t.rel + 6.0, 100.0)
			if S.me in [a, b]: say("%s and %s sign a trade treaty" % [title(a), the(b)], Color(0.7, 0.9, 1))
		"ally":
			t.ally = true
			t.trade = true
			t.rel = minf(t.rel + 15.0, 100.0)
			say("%s and %s are now allies" % [title(a), the(b)], Color(0.6, 1, 0.65))
		"peace": make_peace(a, b, money)

static func break_off(a: String, b: String, what: String) -> void:
	var t := pact(a, b)
	t[what] = false
	t.rel -= 25.0 if what == "ally" else 10.0
	say("%s ends the %s with %s" % [title(a), "alliance" if what == "ally" else "trade treaty", the(b)], Color(1, 0.75, 0.5))
	for r: Dictionary in S.armies.values(): _send_home_if_lost(r)

# ---------------------------------------------------------------- armies and ships

static func recruit(n: String, look: String) -> Dictionary:
	S.nat[n].names += 1
	var k: int = S.nat[n].names
	var th := "%d%s" % [k, "th" if k % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(k % 10, "th")]
	return {look = look, name = "%s %s" % [th, {line = "Line", light = "Light", grenadier = "Grenadiers", hussar = "Hussars", dragoon = "Dragoons", gunner = "Battery"}[look]], n = TROOP[look].men, xp = 0.0}

## A general nobody has met yet: {leader, face, manner}.
static func _someone(n: String) -> Dictionary:
	var used: Array = S.armies.values().filter(func(a: Dictionary) -> bool: return a.nat == n).map(func(a: Dictionary) -> String: return a.leader)
	for q: Dictionary in S.nat[n].staff + S.nat[n].market: used.append(q.leader)
	for i in LEADERS[n].size():
		if not LEADERS[n][i] in used: return {leader = LEADERS[n][i], face = 1 + i % 5, manner = MANNERS.keys()[hash(LEADERS[n][i]) % 4]}
	var who := ""
	for k in 30:
		who = "General " + (Nations.data(n).last as Array).pick_random()
		if not who in used: break
	return {leader = who, face = randi_range(1, 5), manner = MANNERS.keys().pick_random()}

## Three officers who would like an army. New ones come every fourth week.
static func fresh_market() -> void:
	S.nat[S.me].market = []
	for k in 3: S.nat[S.me].market.append(_someone(S.me))

static func hire(k: int) -> String:
	var N: Dictionary = S.nat[S.me]
	if k >= N.market.size(): return "He has left"
	if N.money < HIRE: return "Not enough money"
	N.money -= HIRE
	N.staff.append(N.market[k])
	N.market.remove_at(k)
	return ""

## A new army. It is led by the first general who is waiting for one, or whoever you name.
static func raise(n: String, at: Vector2, units: Array, who := {}) -> Dictionary:
	if who.is_empty(): who = S.nat[n].staff[0] if S.nat[n].staff.size() > 0 else _someone(n)
	S.nat[n].staff.erase(who)
	var id: int = S.next
	S.next += 1
	S.armies[id] = {id = id, nat = n, leader = who.leader, face = who.face, manner = who.manner, pos = at, path = PackedVector2Array(), units = units, ship = 0, plan = {}, shy = -1, won = 0, goal = Vector2.INF, with = 0}
	return S.armies[id]

## Everyone who marches with this army, the leader first.
static func group(a: Dictionary) -> Array:
	var lead: Dictionary = S.armies.get(a.with, a) if a.with != 0 else a
	return [lead] + S.armies.values().filter(func(b: Dictionary) -> bool: return b.with == lead.id)

static func team(a: Dictionary) -> Array:
	var out := []
	for b: Dictionary in group(a): out.append_array(b.units)
	return out

## b marches with a from now on. Returns "" or why not.
static func join_up(a: Dictionary, b: Dictionary) -> String:
	var one := group(a)
	var two := group(b)
	if one[0].id == two[0].id: return ""
	if one.size() + two.size() > TOGETHER: return "Three generals can march together, no more"
	for q: Dictionary in two:
		halt(q)
		q.with = one[0].id
		q.pos = one[0].pos
	return ""

static func part(a: Dictionary) -> void:
	if a.with != 0:
		a.with = 0
		halt(a)
		return
	var rest := group(a).slice(1)
	_new_head(rest)

## The army that led the others is gone: the next one takes over.
static func _new_head(rest: Array) -> void:
	if rest.is_empty(): return
	rest[0].with = 0
	for q: Dictionary in rest.slice(1): q.with = rest[0].id

static func launch(n: String, at: Vector2, ships: int) -> void:
	for f: Dictionary in S.fleets.values():
		if f.nat == n and f.cargo == 0 and f.pos.distance_to(at) < 15.0:
			f.ships += ships
			return
	var id: int = S.next
	S.next += 1
	S.fleets[id] = {id = id, nat = n, pos = at, path = PackedVector2Array(), ships = ships, cargo = 0}

## In a fight an army goes by its number, and the garrison of province 7 by -8.
static func side_of(id: int) -> String:
	return S.prov[-id - 1].owner if id < 0 else (S.armies[id].nat if S.armies.has(id) else "")

static func units_of(id: int) -> Array:
	return S.prov[-id - 1].garrison if id < 0 else S.armies[id].units

static func men(units: Array) -> int:
	var s := 0
	for u: Dictionary in units: s += u.n
	return s

## Work out how an army gets somewhere: {legs = [[kind, path]...], weeks, fleet} or {why = text}.
## Kinds: "land" to march, "sea" to sail. Needs a fleet of transports for the water.
static func route(a: Dictionary, to: Vector2) -> Dictionary:
	var n: String = a.nat
	if a.ship == 0:
		var p := World.march(n, a.pos, to)
		if p.size() > 0: return {legs = [["land", p]], weeks = _weeks(p, a), fleet = 0}
	if World.foothold(n, to).x < 0:
		if a.ship != 0 and World.kind_at(to) == 0:
			var w := World.sail(a.pos, to)
			return {legs = [["sea", w]], weeks = length(w) / WEEK_SAIL, fleet = a.ship} if w.size() > 0 else {why = "No way there by sea"}
		var i := World.prov_at(to)
		return {why = "%s is neutral. Its borders are closed to you" % title(S.prov[i].owner) if i >= 0 else "Nobody can march there"}
	var need := ceili(team(a).size() / float(SHIP.carry))
	var start: Vector2 = a.pos
	var fleet: int = a.ship
	var first := PackedVector2Array()
	if a.ship == 0:
		var best := 1e9
		for f: Dictionary in S.fleets.values():
			if f.nat != n or f.cargo != 0 or f.path.size() > 0 or f.ships < need: continue
			var p := World.march(n, a.pos, f.pos)
			if p.size() == 0 or p[-1].distance_to(f.pos) > 45.0: continue
			var l: float = length(p) + f.pos.distance_to(to) * 0.25
			if l < best:
				best = l
				first = p
				fleet = f.id
				start = f.pos
		if fleet == 0: return {why = "You need %d transport ships in a port the army can reach" % need}
	var b := World.beach(n, to, start)
	if b.is_empty(): return {why = "There is nowhere to land"}
	var ashore: Vector2 = World.sea.get_point_position(b[0])
	var water := World.sail(start, World.sea.get_point_position(b[1]))
	if water.size() == 0: return {why = "No way there by sea"}
	var last := World.march(n, ashore, to)
	var legs := []
	if first.size() > 0: legs.append(["land", first])
	legs.append(["sea", water])
	legs.append(["land", last if last.size() > 0 else PackedVector2Array([ashore])])
	return {legs = legs, weeks = (ceilf(_weeks(first, a)) if first.size() > 0 and length(first) > 20.0 else (1.0 if first.size() > 0 else 0.0)) + ceilf(length(water) / WEEK_SAIL) + (_weeks(last, a) if length(last) > 20.0 else 0.0), fleet = fleet}

static func length(p: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, p.size()): l += p[i].distance_to(p[i - 1])
	return l

static func _weeks(p: PackedVector2Array, a: Dictionary) -> float:
	var t := 0.0
	for i in range(1, p.size()): t += p[i].distance_to(p[i - 1]) * World.SLOW.get(World.kind_at(p[i]), 1.0) / pace(a)
	return t

static func pace(a: Dictionary) -> float:
	return WEEK_MARCH * (1.2 if group(a).all(func(b: Dictionary) -> bool: return b.manner == "swift") else 1.0) * (0.8 if team(a).any(func(u: Dictionary) -> bool: return u.look == "gunner") else 1.0) * (0.75 if winter() else 1.0)

## Give the order. Returns "" or why not.
static func order(a: Dictionary, to: Vector2) -> String:
	if a.with != 0: a = group(a)[0]
	var r := route(a, to)
	if r.has("why"): return r.why
	a.legs = r.legs
	a.want = r.fleet
	a.goal = to
	_next_leg(a)
	return ""

static func _next_leg(a: Dictionary) -> void:
	a.path = PackedVector2Array()
	if a.get("legs", []).is_empty():
		a.goal = Vector2.INF
		return
	var l: Array = a.legs.pop_front()
	if l[0] == "sea" and a.ship == 0:
		var f: Dictionary = S.fleets.get(a.get("want", 0), {})
		if f.is_empty() or f.cargo != 0 or f.pos.distance_to(a.pos) > 50.0:
			a.legs = []
			a.goal = Vector2.INF
			if a.nat == S.me: say("%s finds no ships waiting" % a.leader, Color(1, 0.75, 0.5), a.pos)
			return
		f.cargo = a.id
		for b: Dictionary in group(a):
			b.ship = f.id
			b.pos = f.pos
			b.hold = S.week     # getting everyone aboard takes the rest of the week
		if a.nat == S.me: say("%s goes aboard with %d units" % [a.leader, team(a).size()], Color(0.7, 0.9, 1), a.pos)
	elif l[0] == "land" and a.ship != 0:
		if S.fleets.has(a.ship): S.fleets[a.ship].cargo = 0
		for b: Dictionary in group(a):
			b.ship = 0
			b.pos = l[1][0]
			b.hold = S.week     # and so does getting the guns ashore
		if a.nat == S.me or World.prov_at(a.pos) >= 0 and S.prov[World.prov_at(a.pos)].owner == S.me: say("%s lands near %s" % [a.leader, near(a.pos)], Color(0.7, 0.9, 1), a.pos)
	a.path = l[1]

static func near(p: Vector2) -> String:
	var best := 0
	for i in World.prov.size():
		if World.city(i).distance_to(p) < World.city(best).distance_to(p): best = i
	return World.prov[best].city

static func halt(a: Dictionary) -> void:
	a.path = PackedVector2Array()
	a.legs = []
	a.goal = Vector2.INF

## Put b's units into a. b's general then waits for a new army.
static func merge(a: Dictionary, b: Dictionary) -> void:
	while b.units.size() > 0 and a.units.size() < STACK: a.units.append(b.units.pop_front())
	if b.units.is_empty(): disband(b)

## lost: beaten and scattered, so the general may be a prisoner.
static func disband(a: Dictionary, lost := false) -> void:
	var rest: Array = [] if a.with != 0 else group(a).slice(1)
	if a.ship != 0 and S.fleets.has(a.ship) and S.fleets[a.ship].cargo == a.id: S.fleets[a.ship].cargo = rest[0].id if rest.size() > 0 else 0
	S.armies.erase(a.id)
	if rest.size() > 0:
		rest[0].path = a.path
		rest[0].legs = a.get("legs", [])
		rest[0].goal = a.goal
		rest[0].want = a.get("want", 0)
		_new_head(rest)
	if a.nat == S.me:
		if lost and randf() < 0.4: say("%s has been taken prisoner" % a.leader, Color(1, 0.55, 0.4))
		else: S.nat[S.me].staff.append({leader = a.leader, face = a.face, manner = a.manner})

static func sees(n: String, p: Vector2) -> bool:
	var i := World.prov_at(p)
	if i >= 0 and allied(n, S.prov[i].owner): return true
	for a: Dictionary in S.armies.values():
		if allied(n, a.nat) and a.pos.distance_to(p) < SIGHT: return true
	for f: Dictionary in S.fleets.values():
		if f.nat == n and f.pos.distance_to(p) < SIGHT * 0.8: return true
	for k: int in lands(n):
		if World.city(k).distance_to(p) < SIGHT * 0.75: return true
	return false

# ---------------------------------------------------------------- one week

## Everything that happens between two mornings. Battles the player is in are left in S.fights for him to settle.
static func end_week() -> void:
	news.clear()
	for n: String in nations():
		if n != S.me and S.nat[n].alive: Rivals.think(n)
	_move_everyone()
	for f: Dictionary in S.fights.duplicate():
		if not yours(f):
			S.fights.erase(f)
			settle(f)
	_sieges()
	for n: String in nations():
		if S.nat[n].alive: _purse(n)
	_trade()
	_provinces()
	_armies_rest()
	_drift()
	S.week += 1
	if S.week % 4 == 0: fresh_market()
	for n: String in nations():
		if S.nat[n].alive and lands(n).is_empty(): _fallen(n)
	if not S.won and _great_capitals() >= 4:
		S.won = true
		S.mail.append({kind = "victory"})
	save()

static func _great_capitals() -> int:
	return GREAT.filter(func(n: String) -> bool: return n != S.me and S.prov[find(CAPITAL[n])].owner == S.me).size()

static func _fallen(n: String) -> void:
	S.nat[n].alive = false
	for a: Dictionary in S.armies.values():
		if a.nat == n: S.armies.erase(a.id)
	for f: Dictionary in S.fleets.values():
		if f.nat == n: S.fleets.erase(f.id)
	for o: String in nations():
		if o != n:
			var t := pact(n, o)
			t.war = false
			t.ally = false
			t.trade = false
	say("%s is no more. Its last province has fallen" % title(n), Color(1, 0.5, 0.4))
	if n == S.me: S.mail.append({kind = "defeat"})

const STEPS := 24
static func _move_everyone() -> void:
	S.fights.clear()
	var busy := {}
	var foes_of := {}
	for n: String in nations(): foes_of[n] = foes(n)
	for step in STEPS:
		for f: Dictionary in S.fleets.values():
			if f.cargo == 0 and f.path.size() > 0: _walk(f, WEEK_SAIL / STEPS, false)
		for a: Dictionary in S.armies.values():
			if busy.has(a.id) or a.with != 0 or a.get("hold", -1) == S.week: continue
			if a.path.size() > 0:
				_walk(a, (WEEK_SAIL if a.ship != 0 else pace(a)) / STEPS, a.ship == 0)
				if a.ship != 0 and S.fleets.has(a.ship): S.fleets[a.ship].pos = a.pos
				for b: Dictionary in S.armies.values():
					if b.with == a.id: b.pos = a.pos
				if a.path.size() == 0: _next_leg(a)
				var i := World.prov_at(a.pos)
				if a.ship == 0 and i >= 0 and not may_enter(a.nat, i): halt(a)
		for a: Dictionary in S.armies.values():
			if busy.has(a.id) or a.ship != 0 or a.shy > S.week or foes_of[a.nat].is_empty(): continue
			for b: Dictionary in S.armies.values():
				if b.id == a.id or b.ship != 0 or a.pos.distance_squared_to(b.pos) > CONTACT * CONTACT or busy.has(b.id) or b.shy > S.week or not at_war(a.nat, b.nat): continue
				# whoever is on the move is the attacker
				var first := a if group(a)[0].path.size() > 0 or group(b)[0].path.size() == 0 else b
				_clash(group(first)[0], group(b if first == a else a)[0].id, busy)
				break
			if busy.has(a.id): continue
			var i := World.prov_at(a.pos)
			if i >= 0 and at_war(a.nat, S.prov[i].owner) and a.pos.distance_to(World.city(i)) < 9.0 and S.prov[i].garrison.size() > 0:
				_clash(group(a)[0], -i - 1, busy)

## Two armies meet. Everyone close enough comes along, three generals a side at the most.
static func _clash(a: Dictionary, d: int, busy: Dictionary) -> void:
	var pos: Vector2 = World.city(-d - 1) if d < 0 else S.armies[d].pos
	var D := side_of(d)
	var f := {"a": a.id, "d": d, "pos": pos, "week": S.week, "as": _comers(a.nat, a.id, D, a.pos, busy), "ds": _comers(D, d, a.nat, pos, busy)}
	# yours is the army you lead yourself, even when a friend started it
	for k: String in ["as", "ds"]:
		for id: int in f[k]:
			busy[id] = true
			if side_of(id) == S.me and side_of(f[k][0]) != S.me:
				f[k].erase(id)
				f[k].push_front(id)
				break
	f.a = f["as"][0]
	f.d = f["ds"][0]
	S.fights.append(f)

static func _comers(n: String, id: int, foe: String, pos: Vector2, busy: Dictionary) -> Array:
	var out := [id]
	if id > 0:
		for b: Dictionary in group(S.armies[id]).slice(1): out.append(b.id)
		for i in S.prov.size():      # the garrison marches out to help
			if out.size() < TOGETHER and allied(n, S.prov[i].owner) and at_war(S.prov[i].owner, foe) and S.prov[i].garrison.size() > 0 and World.city(i).distance_to(pos) < CONTACT and not busy.has(-i - 1): out.append(-i - 1)
	var near: Array = S.armies.values().filter(func(b: Dictionary) -> bool: return not b.id in out and not busy.has(b.id) and b.ship == 0 and b.shy <= S.week and allied(n, b.nat) and at_war(b.nat, foe) and b.pos.distance_to(pos) < SUPPORT)
	near.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return (p.nat == n and q.nat != n) or ((p.nat == n) == (q.nat == n) and p.pos.distance_to(pos) < q.pos.distance_to(pos)))
	for b: Dictionary in near:
		if out.size() < TOGETHER: out.append(b.id)
	return out

## Is one of your armies in this fight?
static func yours(f: Dictionary) -> bool:
	return side_of(f.a) == S.me or side_of(f.d) == S.me

static func _walk(a: Dictionary, km: float, on_land: bool) -> void:
	while km > 0.0 and a.path.size() > 0:
		var to: Vector2 = a.path[0]
		var d: float = a.pos.distance_to(to)
		var cost: float = d * (World.SLOW.get(World.kind_at(to), 1.0) if on_land else 1.0)
		if cost <= km:
			a.pos = to
			km -= cost
			a.path.remove_at(0)
		else:
			a.pos = a.pos.lerp(to, km / cost)
			return

static func _sieges() -> void:
	for i in S.prov.size():
		var p: Dictionary = S.prov[i]
		p.held += 1
		var by: Dictionary = {}
		var guarded := false
		for a: Dictionary in S.armies.values():
			if a.ship != 0 or a.pos.distance_to(World.city(i)) > 10.0: continue
			if allied(a.nat, p.owner): guarded = true
			elif at_war(a.nat, p.owner) and by.is_empty(): by = a
		if by.is_empty() or guarded or p.garrison.size() > 0:
			p.siege = {}
			continue
		if p.siege.get("by", "") != by.nat: p.siege = {by = by.nat, weeks = 0}
		p.siege.weeks += 1
		if p.siege.weeks == 1 and (by.nat == S.me or p.owner == S.me): say("%s is entering %s. It falls next week unless someone comes" % [by.leader, World.prov[i].city], Color(1, 0.75, 0.5), World.city(i))
		if p.siege.weeks >= TAKES: conquer(i, by.nat)

static func conquer(i: int, n: String) -> void:
	var p: Dictionary = S.prov[i]
	var old: String = p.owner
	var give := n
	# land an ally has lost goes back to him
	if p.core != n and allied(n, p.core) and S.nat[p.core].alive: give = p.core
	p.owner = give
	p.siege = {}
	p.works.clear()
	p.drill.clear()
	p.held = 0
	p.happy = clampf(p.happy - 22.0, 12.0, 60.0) if give != p.core else maxf(p.happy, 60.0)
	S.nat[old].weary = minf(100.0, S.nat[old].weary + (16.0 if World.prov[i].city == CAPITAL[old] else 5.0))
	for f: Dictionary in S.fleets.values():
		if World.prov[i].port and f.nat == old and f.cargo == 0 and f.pos.distance_to(World.harbour(i)) < 12.0: f.nat = n
	if World.prov[i].city == CAPITAL[old]:
		var loot: float = maxf(0.0, S.nat[old].money * 0.4)
		S.nat[old].money -= loot
		S.nat[n].money += loot
	say("%s takes %s from %s%s" % [title(n), World.prov[i].city, the(old), "" if give == n else " and gives it back to " + the(give)], Color(1, 0.8, 0.35) if n == S.me else (Color(1, 0.45, 0.35) if old == S.me else Color(0.9, 0.82, 0.68)), World.city(i))

# ---------------------------------------------------------------- people and money

static func workers(i: int) -> float:
	return S.prov[i].people * 0.45

static func jobs(i: int) -> float:
	var s := 0.0
	for k: String in BUILD: s += BUILD[k].work * S.prov[i].b[k]
	return minf(s, workers(i))

static func most(i: int, k: String) -> int:
	if k == "port": return 3 if World.prov[i].port else 0
	if k == "barracks": return 3
	var d: int = World.prov[i].res[DEPOSIT[k]]
	return ([1, 3, 5, 7][d]) if k in ["farm", "loom"] else [0, 2, 4, 6][d]

## How well people work: well when content, badly when angry, not at all during riots.
static func zeal(i: int) -> float:
	var p: Dictionary = S.prov[i]
	return 0.0 if p.quiet > 0 else clampf(0.45 + p.happy / 100.0 * 0.85, 0.5, 1.2) * (0.6 if not p.siege.is_empty() else 1.0)

static func yields(i: int, k: String, level := -1) -> float:
	var d: int = World.prov[i].res[DEPOSIT[k]] if DEPOSIT.has(k) else 1
	return BUILD[k].out * (S.prov[i].b[k] if level < 0 else level) * [0.6, 0.85, 1.0, 1.2][d] * zeal(i)

## What the soil gives by itself, above what the people there eat.
static func harvest(i: int) -> float:
	return S.prov[i].people * 0.0009 * ([0.62, 0.78, 0.90, 1.0][int(World.prov[i].res[0])] * (0.8 if winter() else 1.05) * maxf(zeal(i), 0.4) - 1.0)

static func taxes(i: int, rate: float) -> float:
	var e := jobs(i)
	var p: Dictionary = S.prov[i]
	return ((workers(i) - e) * 0.092 + e * 0.36) * rate * (0.0 if p.quiet > 0 else 1.0) * (0.55 if p.owner != p.core and p.held < 20 else 1.0) * (0.0 if not p.siege.is_empty() else 1.0)

## Large empires lose more of their taxes on the way.
static func grip(n: String) -> float:
	var pop := 0.0
	for i: int in lands(n): pop += S.prov[i].people
	return pow(maxf(pop, 300.0) / 9000.0, -0.42)

## Everything a nation earns and spends in a week. With look true nothing is moved, only counted.
static func _purse(n: String, look := false) -> void:
	var N: Dictionary = S.nat[n]
	var g := {tax = 0.0, customs = 0.0, army = 0.0, works = 0.0, sales = N.last.get("sales", 0.0) if look else 0.0}
	var made := {food = 0.0, lumber = 0.0, iron = 0.0, coal = 0.0, textiles = 0.0}
	var k := grip(n)
	for i: int in lands(n):
		g.tax += taxes(i, N.tax) * k
		made.food += harvest(i)
		for b: String in DEPOSIT:
			if S.prov[i].b[b] > 0: made[BUILD[b].good] += yields(i, b)
			g.works += S.prov[i].b[b] * 0.8
	# iron needs coal: without it the furnaces stand half idle
	var burn: float = made.iron * 0.5
	var have: float = N.stock.coal + made.coal
	if have < burn:
		made.iron *= 0.4 + 0.6 * have / maxf(burn, 0.01)
		burn = have
	made.coal -= burn
	var eat := 0.0
	for a: Dictionary in S.armies.values():
		if a.nat == n:
			for u: Dictionary in a.units:
				g.army += TROOP[u.look].keep
				eat += TROOP[u.look].food
	for i: int in lands(n):
		for u: Dictionary in S.prov[i].garrison:
			g.army += TROOP[u.look].keep * 0.7
			eat += TROOP[u.look].food
	for f: Dictionary in S.fleets.values():
		if f.nat == n: g.army += f.ships * SHIP.keep
	made.food -= eat
	for q: Dictionary in S.armies.values():
		if q.nat == n: g.army += PAY
	g.army += N.staff.size() * PAY
	# the people wear clothes, build houses and heat them
	for i: int in lands(n):
		for r: String in USE: made[r] -= S.prov[i].people * USE[r] * (1.6 if r == "coal" and winter() else 1.0)
	for o: String in nations():
		if o != n and S.nat[o].alive and pact(n, o).trade: g.customs += customs(n, o)
	N.last = {tax = g.tax, customs = g.customs, army = g.army, works = g.works, sales = g.sales, goods = made, moved = N.last.get("moved", {}) if look else {}}
	if look: return
	N.money += g.tax + g.customs - g.army - g.works
	for r: String in GOODS: N.stock[r] = clampf(N.stock[r] + made[r], 0.0, 200.0 + 20.0 * lands(n).size())
	N.hungry = N.stock.food <= 0.5
	N.bare = USE.keys().filter(func(r: String) -> bool: return N.stock[r] <= 0.5)
	if N.money < 0.0 and n == S.me and S.week % 2 == 0: say("The treasury is empty. Unpaid soldiers desert", Color(1, 0.5, 0.4))

static func refresh(n: String) -> void:
	_purse(n, true)

## The merchants' own trade, which only needs a treaty: more with rich neighbours and good ports.
static func customs(n: String, o: String) -> float:
	var a := 0.0
	var ports := 0
	for i: int in lands(n):
		a += jobs(i)
		ports += S.prov[i].b.port
	var b := 0.0
	for i: int in lands(o): b += jobs(i)
	return pow(minf(a, 4000.0) * minf(b, 4000.0), 0.25) * 0.11 * (1.0 + minf(ports, 12) * 0.06)

static func partners(n: String) -> Array:
	return nations().filter(func(o: String) -> bool: return o != n and S.nat[o].alive and pact(n, o).trade)

## Goods change hands: whoever wants to sell meets whoever wants to buy, if they have a treaty.
## deal: 1 sell what is left over, 0 leave it to the merchants, -1 buy, 2 keep everything.
static func _trade() -> void:
	for r: String in GOODS:
		var give := {}
		var want := {}
		for n: String in nations():
			if not S.nat[n].alive: continue
			var N: Dictionary = S.nat[n]
			var d: int = N.deal[r]
			var have: float = N.stock[r]
			if d == 1 or (d == 0 and have > 150.0): give[n] = minf(maxf(0.0, have - (25.0 if d == 1 else 130.0)) * 0.3, 14.0 if d == 1 else 6.0)
			elif (d == -1 and have < 300.0) or (d == 0 and have < 30.0): want[n] = 9.0 if d == -1 else 4.0
		var givers := give.keys()
		givers.shuffle()
		for s: String in givers:
			for b: String in want:
				if s == b or not pact(s, b).trade or give[s] <= 0.2 or want[b] <= 0.2: continue
				var price: float = PRICE[r] * clampf(1.25 - S.nat[s].stock[r] / 1500.0, 0.7, 1.25) * (1.1 if S.nat[b].deal[r] == -1 else 1.0)
				var q := minf(minf(give[s], want[b]), maxf(0.0, S.nat[b].money * 0.25) / price)
				if q < 0.2: continue
				give[s] -= q
				want[b] -= q
				for z: Array in [[s, -q, q * price], [b, q, -q * price]]:
					S.nat[z[0]].stock[r] += z[1]
					S.nat[z[0]].money += z[2]
					S.nat[z[0]].last.sales += z[2]
					S.nat[z[0]].last.moved[r] = S.nat[z[0]].last.moved.get(r, 0.0) + z[1]
				pact(s, b).rel = minf(pact(s, b).rel + 0.15, 60.0)
		# what nobody in Europe wants still fetches a little overseas, if you have a port
		for s: String in give:
			if S.nat[s].deal[r] == 1 and give[s] > 0.5 and lands(s).any(func(i: int) -> bool: return S.prov[i].b.port > 0):
				var q: float = give[s] * 0.5
				S.nat[s].stock[r] -= q
				S.nat[s].money += q * PRICE[r] * 0.45
				S.nat[s].last.sales += q * PRICE[r] * 0.45
				S.nat[s].last.moved[r] = S.nat[s].last.moved.get(r, 0.0) - q

## What the people of a province are moving towards, and why: [[points, reason]...]
static func mood(i: int) -> Array:
	var p: Dictionary = S.prov[i]
	var n: String = p.owner
	var N: Dictionary = S.nat[n]
	var out := [[64.0, "Daily life"]]
	out.append([15.0 - 118.0 * pow(N.tax, 1.25), "Taxes at %d%%" % roundi(N.tax * 100.0)])
	out.append([minf(jobs(i) / maxf(workers(i), 1.0) * 55.0, 14.0), "Work for the people"])
	if N.get("hungry", false): out.append([-32.0, "Hunger"])
	if not N.get("bare", []).is_empty(): out.append([-5.0 * N.bare.size(), "No %s to be had" % " or ".join(N.bare)])
	if N.weary > 2.0: out.append([-N.weary * 0.24, "Tired of war"])
	if p.owner != p.core: out.append([-lerpf(26.0, 4.0, clampf(p.held / 30.0, 0.0, 1.0)), "Under foreign rule"])
	if p.garrison.size() > 0 and p.owner != p.core: out.append([minf(p.garrison.size() * 4.0, 12.0), "Garrison"])
	if not p.siege.is_empty(): out.append([-15.0, "Enemy at the gates"])
	return out

static func mood_goal(i: int) -> float:
	var s := 0.0
	for m: Array in mood(i): s += m[0]
	return clampf(s, 0.0, 100.0)

static func content(n: String) -> float:
	var s := 0.0
	var w := 0.0
	for i: int in lands(n):
		s += S.prov[i].happy * S.prov[i].people
		w += S.prov[i].people
	return s / maxf(w, 1.0)

static func feeling(h: float) -> String:
	return "Joyful" if h > 80 else ("Content" if h > 58 else ("Grumbling" if h > 45 else ("Angry" if h > 28 else "Close to revolt")))

static func _provinces() -> void:
	for i in S.prov.size():
		var p: Dictionary = S.prov[i]
		var n: String = p.owner
		p.happy = clampf(p.happy + clampf(mood_goal(i) - p.happy, -7.0, 5.0), 0.0, 100.0)
		p.people *= 1.0 + 0.0004 * (p.happy - 35.0) / 50.0 - (0.0025 if S.nat[n].get("hungry", false) else 0.0)
		p.quiet = maxi(0, p.quiet - 1)
		if p.happy < 26.0 and p.quiet == 0 and randf() < 0.28 * (1.0 - p.garrison.size() * 0.15):
			_riot(i)
		for w: Dictionary in p.works: w.left -= 1
		while p.works.size() > 0 and p.works[0].left <= 0:
			var w: Dictionary = p.works.pop_front()
			p.b[w.what] += 1
			if n == S.me: say("%s in %s: %s" % ["Work is finished", World.prov[i].city, BUILD[w.what].name.to_lower()], Color(0.75, 0.95, 0.7), World.city(i))
		# as many companies drill at the same time as the barracks has levels, and as many ships as the port has
		var room := {barracks = int(p.b.barracks), port = int(p.b.port)}
		for d: Dictionary in p.drill.duplicate():
			var yard := "port" if d.what == "ship" else "barracks"
			if room[yard] <= 0: continue
			room[yard] -= 1
			d.left -= 1
			if d.left > 0: continue
			p.drill.erase(d)
			if d.what == "ship":
				launch(n, World.harbour(i), 1)
				if n == S.me: say("A transport ship is launched in %s" % World.prov[i].city, Color(0.7, 0.9, 1), World.city(i))
			else:
				p.garrison.append(recruit(n, d.what))
				if n == S.me: say("The %s are ready in %s" % [p.garrison[-1].name, World.prov[i].city], Color(0.75, 0.95, 0.7), World.city(i))

static func _riot(i: int) -> void:
	var p: Dictionary = S.prov[i]
	var n: String = p.owner
	if p.core != n and S.nat[p.core].alive and p.garrison.is_empty() and not S.armies.values().any(func(a: Dictionary) -> bool: return a.nat == n and a.pos.distance_to(World.city(i)) < 60.0):
		say("%s rises against %s and goes back to %s!" % [World.prov[i].city, the(n), the(p.core)], Color(1, 0.6, 0.35), World.city(i))
		p.owner = p.core
		p.happy = 66.0
		p.works.clear()
		p.drill.clear()
		p.held = 0
		return
	p.quiet = 2
	p.happy += 9.0
	var up: Array = p.b.keys().filter(func(k: String) -> bool: return p.b[k] > 0 and k != "port")
	if up.size() > 0 and randf() < 0.4: p.b[up.pick_random()] -= 1
	if n == S.me: say("Riots in %s! Nobody works and nobody pays for two weeks" % World.prov[i].city, Color(1, 0.45, 0.35), World.city(i))

static func _armies_rest() -> void:
	for a: Dictionary in S.armies.values():
		var i := World.prov_at(a.pos)
		var home: bool = a.ship == 0 and i >= 0 and allied(a.nat, S.prov[i].owner)
		var N: Dictionary = S.nat[a.nat]
		for u: Dictionary in a.units.duplicate():
			var full: int = TROOP[u.look].men
			if N.money < 0.0 and true or N.get("hungry", false): u.n -= maxi(1, roundi(full * 0.06))
			elif home and u.n < full and N.money > 30.0:
				var k := mini(full - u.n, maxi(1, roundi(full * (0.25 if a.path.size() == 0 else 0.08) * (2.0 if a.manner == "careful" else 1.0))))
				u.n += k
				u.xp *= 1.0 - 0.4 * k / float(full)
				N.money -= k * 0.5
			elif not home and a.ship == 0 and true: u.n -= maxi(1, roundi(full * (0.04 if winter() else 0.015)))   # the sick and the stragglers
			if u.n < maxi(4, int(full * 0.1)): a.units.erase(u)
		if a.units.is_empty(): disband(a)
	for i in S.prov.size():
		for u: Dictionary in S.prov[i].garrison: u.n = mini(TROOP[u.look].men, u.n + maxi(1, roundi(TROOP[u.look].men * 0.25)))

static func _drift() -> void:
	for n: String in nations():
		var N: Dictionary = S.nat[n]
		N.weary = clampf(N.weary + (0.7 if foes(n).size() > 0 else -2.5), 0.0, 100.0)
	for k: String in S.pact:
		var t: Dictionary = S.pact[k]
		if t.ally: t.rel = minf(t.rel + 0.5, 80.0)
		elif t.trade: t.rel = minf(t.rel + 0.25, maxf(t.rel, 45.0))
		elif not t.war: t.rel = move_toward(t.rel, 0.0, 0.2)

# ---------------------------------------------------------------- building

static func price(what: String) -> Dictionary:
	if what == "ship": return SHIP
	return BUILD[what] if BUILD.has(what) else TROOP[what]

static func can_pay(n: String, what: String) -> String:
	var c := price(what)
	if S.nat[n].money < c.money: return "Not enough money"
	for r: String in GOODS:
		if S.nat[n].stock[r] < c.get(r, 0): return "Not enough " + r
	return ""

static func _pay(n: String, what: String, back := false) -> void:
	var c := price(what)
	var k := -1.0 if back else 1.0
	S.nat[n].money -= c.money * k
	for r: String in GOODS:
		if r != "food": S.nat[n].stock[r] -= c.get(r, 0) * k

static func start_work(i: int, what: String) -> String:
	var p: Dictionary = S.prov[i]
	if p.b[what] + p.works.filter(func(w: Dictionary) -> bool: return w.what == what).size() >= most(i, what): return "No room for more"
	if p.works.size() >= 3: return "Three building sites at most"
	var no := can_pay(p.owner, what)
	if no != "": return no
	_pay(p.owner, what)
	p.works.append({what = what, left = BUILD[what].weeks, of = BUILD[what].weeks})
	return ""

static func train(i: int, what: String) -> String:
	var p: Dictionary = S.prov[i]
	if what == "ship":
		if p.b.port < 1: return "Needs a port"
	elif p.b.barracks < TROOP[what].level: return "Needs barracks level %d" % TROOP[what].level
	if p.drill.size() >= 6: return "Six orders at a time is the most"
	if what != "ship" and p.garrison.size() + p.drill.size() >= STACK: return "The barracks are full"
	if p.people < 60.0 and what != "ship": return "Too few people here"
	var no := can_pay(p.owner, what)
	if no != "": return no
	_pay(p.owner, what)
	if what != "ship": p.people -= 1.0
	var weeks: int = price(what).weeks
	p.drill.append({what = what, left = weeks, of = weeks})
	return ""

static func call_off(i: int, list: String, k: int) -> void:
	var l: Array = S.prov[i][list]
	if k < l.size():
		_pay(S.prov[i].owner, l[k].what, true)
		if list == "drill" and l[k].what != "ship": S.prov[i].people += 1.0
		l.remove_at(k)

# ---------------------------------------------------------------- battles

## How strong one side of a fight is, its generals counted in.
static func weight(f: Dictionary, k: String) -> float:
	var s := 0.0
	for id: int in f[k]:
		var t: String = S.armies[id].manner if id > 0 and S.armies.has(id) else ""
		if side_of(id) != "": s += power(units_of(id)) * (1.12 if (t == "bold" and k == "as") or (t == "steady" and k == "ds") else 1.0)
	return s

## What the officers think of a fight: chance that the attacker wins.
static func odds(f: Dictionary) -> float:
	var a := weight(f, "as")
	var d := weight(f, "ds") * ground_bonus(f)
	return clampf(pow(a, 1.7) / maxf(pow(a, 1.7) + pow(d, 1.7), 0.01), 0.02, 0.98)

static func ground_bonus(f: Dictionary) -> float:
	return {2: 1.12, 3: 1.18, 4: 1.35}.get(World.kind_at(f.pos), 1.0) * (1.15 if f.d < 0 else 1.0)

## The officers fight it out without you.
static func settle(f: Dictionary) -> void:
	if side_of(f.a) == "" or side_of(f.d) == "": return
	var c := odds(f)
	var win := randf() < c
	var edge := c if win else 1.0 - c
	var left := {}
	for k: String in ["as", "ds"]:
		for id: int in f[k]:
			if side_of(id) == "": continue
			var beat: bool = (k == "as") == win
			var share := randf_range(0.07, 0.17) / maxf(edge, 0.35) * 0.7 if beat else randf_range(0.26, 0.45) * lerpf(0.8, 1.25, edge)
			left[id] = units_of(id).map(func(u: Dictionary) -> int: return maxi(0, u.n - roundi(u.n * clampf(share * randf_range(0.6, 1.4), 0.0, 1.0))))
	aftermath(f, win, left)

## left: army -> men still standing in each of its units, in their usual order.
static func aftermath(f: Dictionary, attacker_won: bool, left: Dictionary) -> void:
	var A := side_of(f.a)
	var D := side_of(f.d)
	var sum := {"as": 0, "ds": 0}
	var beaten := []
	var where: Vector2 = S.armies[f.a].pos if S.armies.has(f.a) else f.pos
	for k: String in ["as", "ds"]:
		var won: bool = (k == "as") == attacker_won
		for id: int in f[k]:
			if side_of(id) == "": continue
			var units := units_of(id)
			var gone_here := 0
			for i in units.size():
				var u: Dictionary = units[i]
				var row: Array = left.get(id, [])
				var now: int = row[i] if i < row.size() else u.n
				var gone: int = maxi(0, u.n - now)
				gone_here += gone
				u.n = now + int(gone * (0.35 if won else 0.15))   # some of the wounded come back
				u.xp = minf(u.xp + (0.5 if won else 0.25), 4.0)
			for u: Dictionary in units.duplicate():
				if u.n < maxi(4, int(TROOP[u.look].men * 0.12)): units.erase(u)
			sum[k] += gone_here
			var N: Dictionary = S.nat[side_of(id)]
			N.weary = clampf(N.weary + gone_here * 0.010 + (-1.5 if won else 2.0), 0.0, 100.0)
			if not won: beaten.append(id)
			elif id > 0: S.armies[id].won += 1
	var W := A if attacker_won else D
	var L := D if attacker_won else A
	say("Battle near %s: %s beats %s. Losses %d and %d" % [near(f.pos), title(W), the(L), sum["as" if attacker_won else "ds"], sum["ds" if attacker_won else "as"]], Color(1, 0.8, 0.35) if W == S.me else (Color(1, 0.45, 0.35) if L == S.me else Color(0.9, 0.82, 0.68)), f.pos)
	for id: int in f["as"] + f["ds"]:
		if id > 0 and S.armies.has(id) and S.armies[id].units.is_empty(): disband(S.armies[id], id in beaten)
	for id: int in beaten:
		if id < 0: units_of(id).clear()
		elif S.armies.has(id) and S.armies[id].with == 0: withdraw(S.armies[id], f.pos if id in f["as"] else where, 130.0)

## Fall back towards home. An army that has nowhere to go lays down its arms.
static func withdraw(r: Dictionary, from: Vector2, km: float) -> void:
	halt(r)
	var all := group(r)
	for q: Dictionary in all: q.shy = S.week + 1
	var best := PackedVector2Array()
	var bs := 1e9
	for i: int in lands(r.nat) + (lands(friends(r.nat)[0]) if friends(r.nat).size() > 0 else []):
		var c := World.city(i)
		if c.distance_to(r.pos) > 700.0: continue
		var s := c.distance_to(r.pos) - c.distance_to(from) * 0.8
		if c.distance_to(r.pos) < 12.0: s += 200.0
		if s < bs and World.mass[_c(c)] == World.mass[_c(r.pos)]:
			var p := World.march(r.nat, r.pos, c)
			if p.size() > 1:
				bs = s
				best = p
	if best.size() < 2:
		if r.pos.distance_to(from) < 60.0 and power(r.units) < 2.0:
			say("%s is surrounded near %s and surrenders" % [r.leader, near(r.pos)], Color(1, 0.6, 0.45), r.pos)
			for q: Dictionary in all: disband(q, true)
		return
	r.path = best
	_walk(r, km, true)
	r.path = PackedVector2Array()
	for q: Dictionary in all: q.pos = r.pos

## Step back before the battle. Costs some stragglers, and is not always possible.
static func avoid(f: Dictionary) -> void:
	var first: bool = side_of(f.a) == S.me
	var o: int = f.d if first else f.a
	var from: Vector2 = S.armies[o].pos if S.armies.has(o) else f.pos
	for id: int in f["as" if first else "ds"]:
		if id < 0 or not S.armies.has(id): continue
		var r: Dictionary = S.armies[id]
		for u: Dictionary in r.units: u.n = maxi(1, u.n - roundi(u.n * randf_range(0.02, 0.07)))
		if r.with == 0: withdraw(r, from, 100.0)
	say("%s avoids battle near %s and falls back" % [S.armies[f.a if first else f.d].leader if S.armies.has(f.a if first else f.d) else "The army", near(f.pos)], Color(1, 0.8, 0.55), f.pos)

# ---------------------------------------------------------------- saving

static func save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f: f.store_var(S)

static func has_save() -> bool:
	var f := FileAccess.open(FILE, FileAccess.READ)
	if f == null: return false
	var d: Variant = f.get_var()
	return d is Dictionary and int(d.get("version", 0)) == 2

static func load_game() -> bool:
	var f := FileAccess.open(FILE, FileAccess.READ)
	if f == null: return false
	var d: Variant = f.get_var()
	if not d is Dictionary or int(d.get("version", 0)) != 2 or not d.has("prov"): return false
	World.build()
	World.forget()
	S = d
	news.clear()
	return true

static func weeks(k: int) -> String:
	return "1 week" if k == 1 else "%d weeks" % k

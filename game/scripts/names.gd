class_name Names
## Every soldier gets a name from his own number, so he keeps it for life.

const FR1 := ["Jean", "Pierre", "Jacques", "Louis", "Antoine", "François", "Étienne", "Michel", "Nicolas", "Henri", "Claude", "Baptiste", "Guillaume", "Laurent", "Mathieu", "Émile"]
const FR2 := ["Moreau", "Lefèvre", "Girard", "Roux", "Fournier", "Mercier", "Blanchard", "Garnier", "Chevalier", "Lambert", "Bonnet", "Rousseau", "Faure", "Marchand", "Dupuis", "Perrin", "Renard", "Caron", "Boucher", "Leclerc"]
const CO1 := ["Thomas", "William", "John", "Karl", "Johann", "Erik", "Lars", "James", "Friedrich", "Samuel", "George", "Anders", "Henry", "Otto", "Robert", "Nils"]
const CO2 := ["Harris", "Becker", "Lindqvist", "Cooper", "Vogel", "Ward", "Hoffmann", "Berg", "Turner", "Keller", "Marsh", "Ekström", "Shaw", "Richter", "Holt", "Sandberg", "Weber", "Fletcher", "Nyström", "Brandt"]

static func soldier(side: int, id: int) -> String:
	var a: Array = FR1 if side == 0 else CO1
	var b: Array = FR2 if side == 0 else CO2
	return "%s %s" % [a[id % 16], b[(id / 16) % 20]]

static func officer(side: int) -> String:
	return "Captain " + (FR2 if side == 0 else CO2).pick_random()

static func describe(u: Unit, i: int) -> String:
	var nv := u.nerve[i]
	var sk := u.skill[i]
	var t1 := "nerves of iron" if nv > 0.8 else ("steady" if nv > 0.45 else ("nervous" if nv > 0.2 else "close to running"))
	var t2 := "crack shot" if sk > 1.25 else ("good soldier" if sk > 0.95 else ("average soldier" if sk > 0.75 else "raw recruit"))
	return "%s, %s\n%s, %s, kills: %d" % [soldier(u.side, u.ident[i]), u.uname, t2, t1, u.kills[i]]

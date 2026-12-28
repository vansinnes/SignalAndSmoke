class_name Nations
## The armies you can choose. What they look like is modelled in tools/models/nations.py,
## their colours are in palettes.gd and their flags in art/flags.

const ORDER := ["fr", "gb", "at", "pr", "ru", "es", "se", "by"]
static var side := ["fr", "at"]     # who fights whom: you, the enemy
static var field := ""              # "" = any kind of country
const DATA := {
	fr = {title = "France", year = "1807", light = "5th Light", cav = ["Hussars", "Dragoons"], text = "Blue coats with white lapels, red collars and cuffs. Tall bearskins for the grenadiers.",
		first = ["Jean", "Pierre", "Jacques", "Louis", "Antoine", "François", "Étienne", "Michel", "Nicolas", "Henri", "Claude", "Baptiste", "Guillaume", "Laurent", "Mathieu", "Émile"],
		last = ["Moreau", "Lefèvre", "Girard", "Roux", "Fournier", "Mercier", "Blanchard", "Garnier", "Chevalier", "Lambert", "Bonnet", "Rousseau", "Faure", "Marchand", "Dupuis", "Perrin", "Renard", "Caron", "Boucher", "Leclerc"]},
	gb = {title = "Britain", year = "1812", light = "5th Rifles", cav = ["Hussars", "Dragoons"], text = "Redcoats with white lace and false-fronted shakos. Riflemen in dark green, gunners in blue.",
		first = ["Thomas", "William", "John", "James", "Samuel", "George", "Henry", "Robert", "Edward", "Joseph", "Charles", "Patrick", "Daniel", "Hugh", "Richard", "Isaac"],
		last = ["Harris", "Cooper", "Ward", "Turner", "Marsh", "Shaw", "Holt", "Fletcher", "Barker", "Dunn", "Murray", "O'Neill", "Price", "Hughes", "Wright", "Mason", "Fraser", "Bell", "Cole", "Walsh"]},
	at = {title = "Austria", year = "1809", light = "5th Jäger", cav = ["Hussars", "Dragoons"], text = "White coats and crested helmets. Hungarian grenadiers in light blue trousers, Jäger in grey, gunners in brown.",
		first = ["Franz", "Josef", "Johann", "Anton", "Leopold", "Karl", "Matthias", "Georg", "István", "János", "Ferenc", "Václav", "Alois", "Ignaz", "Michael", "Stefan"],
		last = ["Gruber", "Huber", "Wagner", "Pichler", "Moser", "Steiner", "Hofer", "Leitner", "Novák", "Svoboda", "Nagy", "Szabó", "Kovács", "Tóth", "Eder", "Fuchs", "Winkler", "Berger", "Reiter", "Haas"]},
	pr = {title = "Prussia", year = "1813", light = "5th Jäger", cav = ["Hussars", "Dragoons"], text = "Dark blue coats, grey trousers and shakos under black oilcloth. The hussars wear black.",
		first = ["Friedrich", "Wilhelm", "Karl", "Heinrich", "August", "Otto", "Ludwig", "Gustav", "Hans", "Ernst", "Gottlieb", "Johann", "Albrecht", "Christian", "Hermann", "Martin"],
		last = ["Becker", "Vogel", "Hoffmann", "Keller", "Richter", "Weber", "Brandt", "Schulz", "Krüger", "Lehmann", "Neumann", "Schröder", "Lange", "Krause", "Zimmermann", "Voigt", "Arndt", "Busch", "Kuhn", "Pohl"]},
	ru = {title = "Russia", year = "1812", light = "5th Jägers", cav = ["Hussars", "Dragoons"], text = "Dark green coats, white trousers and the dished kiwer shako. Tall black plumes for the grenadiers.",
		first = ["Ivan", "Pyotr", "Mikhail", "Alexei", "Nikolai", "Andrei", "Vasily", "Dmitri", "Stepan", "Grigori", "Fyodor", "Pavel", "Sergei", "Yakov", "Semyon", "Ilya"],
		last = ["Ivanov", "Petrov", "Smirnov", "Volkov", "Kuznetsov", "Sokolov", "Popov", "Morozov", "Orlov", "Lebedev", "Kozlov", "Novikov", "Pavlov", "Semyonov", "Golubev", "Vinogradov", "Bogdanov", "Vorobyov", "Fedorov", "Belov"]},
	es = {title = "Spain", year = "1808", light = "5th Cazadores", cav = ["Hussars", "Dragoons"], text = "White coats with violet facings and wide bicornes. The dragoons ride in lemon yellow.",
		first = ["José", "Juan", "Francisco", "Antonio", "Manuel", "Pedro", "Diego", "Miguel", "Andrés", "Joaquín", "Vicente", "Ramón", "Felipe", "Tomás", "Carlos", "Domingo"],
		last = ["García", "Fernández", "López", "Martínez", "Sánchez", "Pérez", "Gómez", "Ruiz", "Navarro", "Torres", "Ortega", "Castillo", "Vargas", "Romero", "Molina", "Serrano", "Ibáñez", "Aguilar", "Herrera", "Campos"]},
	se = {title = "Sweden", year = "1813", light = "5th Jägers", cav = ["Hussars", "Carbineers"], text = "Dark blue and yellow with tall round hats. Crested hats for the Life Grenadiers, grey coats for the Jägers.",
		first = ["Erik", "Lars", "Anders", "Nils", "Per", "Olof", "Karl", "Johan", "Sven", "Gustaf", "Jonas", "Magnus", "Håkan", "Mats", "Petter", "Axel"],
		last = ["Lindqvist", "Berg", "Ekström", "Sandberg", "Nyström", "Rask", "Modig", "Stål", "Hjelm", "Lind", "Dahl", "Holm", "Sköld", "Frisk", "Björk", "Ström", "Wall", "Hammar", "Kvist", "Tapper"]},
	by = {title = "Bavaria", year = "1809", light = "5th Light", cav = ["Chevaulegers", "Dragoons"], text = "The German states: cornflower blue coats with red lapels, under the tall crested Raupenhelm.",
		first = ["Josef", "Alois", "Xaver", "Georg", "Sebastian", "Ludwig", "Max", "Franz", "Martin", "Anton", "Korbinian", "Benedikt", "Lorenz", "Michael", "Simon", "Vitus"],
		last = ["Huber", "Maier", "Bauer", "Schmid", "Fischer", "Wimmer", "Lechner", "Seidl", "Obermeier", "Stadler", "Brandl", "Kraus", "Zeller", "Aigner", "Rieger", "Hartl", "Pfeiffer", "Neubauer", "Kistler", "Graf"]},
}

# smaller states of the campaign. Their men wear the cut of a bigger army in their own colours, see Palettes.small()
const MINOR := {
	dk = {title = "Denmark-Norway", year = "1807", like = "gb", light = "5th Jægers", cav = ["Hussars", "Dragoons"], text = "Red coats with yellow facings.", coat = "8f2420", facing = "e0c94a", legs = "dcd8cc", plume = "e8e2d2",
		first = ["Hans", "Jens", "Niels", "Peder", "Christian", "Rasmus", "Søren", "Anders", "Ole", "Lars", "Mads", "Knud", "Frederik", "Jørgen", "Poul", "Morten"],
		last = ["Jensen", "Nielsen", "Hansen", "Pedersen", "Andersen", "Larsen", "Holm", "Lund", "Berg", "Krogh", "Bruun", "Dahl", "Winther", "Friis", "Juul", "Skov", "Møller", "Lind", "Vang", "Bech"]},
	pt = {title = "Portugal", year = "1806", like = "gb", light = "5th Caçadores", cav = ["Hussars", "Dragoons"], text = "Dark blue coats with red facings.", coat = "26375f", facing = "b2322f", legs = "dcd8cc", plume = "e8e2d2",
		first = ["João", "Manuel", "José", "António", "Francisco", "Luís", "Pedro", "Domingos", "Joaquim", "Miguel", "Bernardo", "Tomás", "Rui", "Duarte", "Simão", "Vasco"],
		last = ["Silva", "Santos", "Ferreira", "Pereira", "Oliveira", "Costa", "Rodrigues", "Martins", "Sousa", "Gomes", "Lopes", "Marques", "Almeida", "Ribeiro", "Pinto", "Carvalho", "Teixeira", "Moreira", "Correia", "Mendes"]},
	na = {title = "Naples", year = "1805", like = "es", light = "5th Cacciatori", cav = ["Hussars", "Dragoons"], text = "White coats with blue facings.", coat = "e2ddcf", facing = "3f6ea5", legs = "e2ddcf", plume = "b3262a",
		first = ["Giuseppe", "Antonio", "Francesco", "Gennaro", "Vincenzo", "Luigi", "Pasquale", "Raffaele", "Salvatore", "Carlo", "Nicola", "Domenico", "Michele", "Pietro", "Ferdinando", "Ciro"],
		last = ["Esposito", "Russo", "Romano", "Greco", "Marino", "Conte", "De Luca", "Rizzo", "Bruno", "Gallo", "Costa", "Caruso", "Ferrara", "Santoro", "Leone", "Longo", "Gentile", "Vitale", "Serra", "Amato"]},
	ot = {title = "Ottoman Empire", year = "1806", like = "ru", light = "5th Sharpshooters", cav = ["Sipahi", "Deli"], text = "The Sultan's new army in crimson and green.", coat = "7a2430", facing = "2f5a46", legs = "3c5a86", plume = "e8e2d2",
		first = ["Mehmed", "Ahmed", "Mustafa", "Ali", "Hasan", "Hüseyin", "Osman", "İbrahim", "Süleyman", "Yusuf", "Halil", "Ömer", "Murad", "Selim", "Kasım", "Bekir"],
		last = ["Pasha", "Ağa", "Bey", "Çelebi", "Efendi", "Demir", "Yılmaz", "Kaya", "Arslan", "Doğan", "Kurt", "Aydın", "Özkan", "Şahin", "Polat", "Bulut", "Koç", "Korkmaz", "Tekin", "Erdem"]},
	ch = {title = "Switzerland", year = "1804", like = "pr", light = "5th Carabiniers", cav = ["Hussars", "Dragoons"], text = "Dark green coats with red facings.", coat = "34463c", facing = "a92c2f", legs = "73767a", plume = "b3262a",
		first = ["Hans", "Jakob", "Ulrich", "Konrad", "Heinrich", "Rudolf", "Niklaus", "Peter", "Johann", "Melchior", "Beat", "Kaspar", "Urs", "Walter", "Balthasar", "Felix"],
		last = ["Müller", "Meier", "Schmid", "Keller", "Huber", "Gerber", "Brunner", "Baumann", "Frei", "Zimmermann", "Moser", "Widmer", "Wyss", "Graf", "Roth", "Suter", "Bühler", "Kunz", "Hofer", "Lüthi"]},
}
static func data(nat: String) -> Dictionary:
	return DATA[nat] if DATA.has(nat) else MINOR[nat]

static func of(s: int) -> Dictionary:
	return data(side[s])

static var flags := {}
static func flag(nat: String) -> Texture2D:
	if not flags.has(nat): flags[nat] = load("res://art/flags/%s.png" % nat)
	return flags[nat]

const FILE := "user://settings.cfg"
# the other choices for a single battle, [yours, the enemy's]
static var gens: Array = [1, 1]
static var troops: Array = [10, 10]
static var men := 120
static var snow := false

static func remember() -> void:
	var c := ConfigFile.new()
	c.set_value("battle", "gens", gens)
	c.set_value("battle", "troops", troops)
	c.set_value("battle", "men", men)
	c.set_value("battle", "snow", snow)
	c.set_value("battle", "you", side[0])
	c.set_value("battle", "enemy", side[1])
	c.set_value("battle", "field", field)
	c.set_value("battle", "level", Config.level)
	c.save(FILE)

static func recall() -> void:
	var c := ConfigFile.new()
	if c.load(FILE) != OK:
		return
	var a: String = str(c.get_value("battle", "you", side[0]))
	var b: String = str(c.get_value("battle", "enemy", side[1]))
	var f: String = str(c.get_value("battle", "field", ""))
	var g: Variant = c.get_value("battle", "gens", [1, 1])
	var tr: Variant = c.get_value("battle", "troops", [10, 10])
	if g is Array and g.size() == 2: gens = g.map(func(x: Variant) -> int: return clampi(int(x), 1, 6))
	if tr is Array and tr.size() == 2: troops = tr.map(func(x: Variant) -> int: return clampi(int(x), 3, 10))
	men = clampi(int(c.get_value("battle", "men", 120)), 60, 240)
	snow = bool(c.get_value("battle", "snow", false))
	if (DATA.has(a) or MINOR.has(a)) and (DATA.has(b) or MINOR.has(b)) and a != b: side = [a, b]
	Config.level = clampi(int(c.get_value("battle", "level", 1)), 0, 2)
	if f == "" or f in Terrain.KINDS: field = f

extends Node
func _ready():
	seed(3)
	Realm.new_game("se")
	var t0 := Time.get_ticks_msec()
	table("start")
	var worst := 0; var big := 0
	var weeks := int(OS.get_environment("DAYS")) if OS.has_environment("DAYS") else 40
	for d in weeks:
		var a := Time.get_ticks_msec()
		Realm.end_week()
		worst = maxi(worst, Time.get_ticks_msec() - a)
		for f in Realm.S.fights.duplicate():
			big = maxi(big, f["as"].size() + f["ds"].size()); Realm.settle(f)
		Realm.S.fights.clear()
		for m in Realm.S.mail: print("  mail ", m)
		Realm.S.mail.clear()
		for n in Realm.news: if " takes " in n[0] or "war" in n[0] or "peace" in n[0] or "Battle" in n[0] or "lands" in n[0] or "Riot" in n[0] or "rises" in n[0] or "no more" in n[0]: print(d + 1, " ", n[0])
		for n in Realm.nations(): for k in Realm.GOODS: if is_nan(Realm.S.nat[n].stock[k]): print("FAIL nan ", n)
	table("end")
	print("INFO armies ", Realm.S.armies.size(), " groups ", Realm.S.armies.values().filter(func(a): return a.with != 0).size(), " biggest fight ", big)
	print("INFO %d ms per week, worst %d" % [(Time.get_ticks_msec() - t0) / weeks, worst])
	var S = var_to_str(Realm.S); Realm.save(); print("PASS save and load" if Realm.load_game() and var_to_str(Realm.S).length() == S.length() else "FAIL save")
	get_tree().quit()
func table(w):
	print("--- ", w)
	for n in Realm.nations():
		Realm.refresh(n)
		var N = Realm.S.nat[n]; var L = N.last
		print("%s lands %d money %d tax %d customs %d army -%d works -%d happy %d might %.1f weary %d | %s | %s" % [n, Realm.lands(n).size(), N.money, L.tax, L.customs, L.army, L.works, Realm.content(n), Realm.might(n), N.weary, Realm.GOODS.map(func(k): return int(N.stock[k])), Realm.GOODS.map(func(k): return snappedf(L.goods[k], 0.1))])

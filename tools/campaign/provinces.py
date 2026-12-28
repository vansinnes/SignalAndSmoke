"""The provinces of Europe on 1 September 1805, simplified for the game.
name, city, lat, lon, owner, people in thousands, (food lumber iron coal textiles: 0 none, 3 rich), port, countries its land may be taken from (modern codes)"""
T = """
Île-de-France|Paris|48.86|2.35|fr|2300|31002|0|FRA
Normandy|Rouen|49.40|0.70|fr|2500|21012|1|FRA
Brittany|Brest|48.25|-3.40|fr|2100|21001|1|FRA
Pays de la Loire|Nantes|47.25|-0.90|fr|2300|31001|1|FRA
Guyenne|Bordeaux|44.80|-0.45|fr|2100|32100|1|FRA
Languedoc|Toulouse|43.50|1.80|fr|2300|21112|0|FRA
Provence|Marseille|43.45|5.60|fr|1300|11101|1|FRA MCO
Lyonnais|Lyon|45.60|4.95|fr|2100|11223|0|FRA
Auvergne|Clermont|45.75|2.60|fr|1700|21111|0|FRA
Burgundy|Dijon|47.20|4.60|fr|1900|32210|0|FRA
Champagne|Reims|48.95|4.40|fr|1300|31201|0|FRA
Berry|Orléans|47.40|1.60|fr|1600|31100|0|FRA
Lorraine|Strasbourg|48.55|7.00|fr|2100|22212|0|FRA
Picardy|Lille|50.35|2.70|fr|2200|31023|1|FRA
Belgium|Brussels|50.70|4.60|fr|3100|21232|1|BEL LUX
Holland|Amsterdam|52.20|5.20|fr|2100|31012|1|NLD
Rhineland|Cologne|50.40|6.70|fr|1500|22231|0|DEU
Piedmont|Turin|44.95|7.75|fr|2300|21112|0|ITA
Liguria|Genoa|44.35|9.00|fr|700|11001|1|ITA
Lombardy|Milan|45.35|9.90|fr|3300|31103|0|ITA
Tuscany|Florence|43.50|11.10|fr|1200|21201|1|ITA SMR
Corsica|Ajaccio|42.10|9.10|fr|170|12000|1|FRA
London and the South|London|51.35|-0.30|gb|2900|30012|1|GBR
West Country|Bristol|51.00|-3.00|gb|1500|21122|1|GBR
East Anglia|Norwich|52.45|0.70|gb|1000|31002|1|GBR
Midlands|Birmingham|52.60|-1.70|gb|1600|21333|0|GBR
Lancashire|Liverpool|53.70|-2.60|gb|1100|10133|1|GBR IMN
Yorkshire|Newcastle|54.40|-1.50|gb|1300|21232|1|GBR
Wales|Cardiff|52.20|-3.70|gb|600|11331|1|GBR
Lowlands|Edinburgh|55.80|-3.60|gb|1300|21132|1|GBR
Highlands|Inverness|57.40|-4.60|gb|400|12001|1|GBR
Leinster|Dublin|53.20|-6.90|gb|2300|31001|1|IRL
Munster|Cork|52.40|-9.00|gb|1900|31000|1|IRL
Ulster|Belfast|54.60|-6.90|gb|1500|21003|1|GBR IRL
New Castile|Madrid|40.20|-3.60|es|1500|21101|0|ESP
Andalusia|Cádiz|37.30|-5.80|es|1400|31110|1|ESP GIB
Granada|Málaga|37.20|-3.50|es|1100|21201|1|ESP
Valencia|Valencia|39.00|-0.80|es|1200|31002|1|ESP
Catalonia|Barcelona|41.60|1.60|es|900|21113|1|ESP AND
Aragon|Zaragoza|41.60|-0.90|es|700|21110|0|ESP
Old Castile|Burgos|41.90|-4.20|es|1500|31001|0|ESP
Basque Country|Bilbao|43.00|-2.60|es|500|12310|1|ESP
Galicia|Corunna|43.00|-7.50|es|1500|22130|1|ESP
Extremadura|Badajoz|39.10|-6.20|es|500|22001|0|ESP
Balearics|Palma|39.60|2.90|es|190|11001|1|ESP
Portugal|Lisbon|39.00|-8.50|pt|1700|22001|1|PRT
Northern Portugal|Porto|41.10|-8.00|pt|1400|22102|1|PRT
Lower Austria|Vienna|48.20|16.00|at|1500|31102|0|AUT
Upper Austria|Linz|48.00|14.00|at|1000|22200|0|AUT
Tyrol|Innsbruck|47.10|11.40|at|700|12100|0|AUT ITA
Styria|Graz|47.10|15.00|at|1300|12320|0|AUT SVN
Bohemia|Prague|49.90|14.40|at|3100|22232|0|CZE
Moravia|Brünn|49.40|17.00|at|2000|31123|0|CZE
Western Galicia|Cracow|50.30|20.70|at|1700|32110|0|POL
Eastern Galicia|Lemberg|49.40|24.20|at|3200|32000|0|UKR POL
Hungary|Buda|47.30|19.10|at|2600|31001|0|HUN
Upper Hungary|Pressburg|48.60|19.00|at|1900|22200|0|SVK
Tisza Plain|Debrecen|47.40|21.40|at|1300|31001|0|HUN
Transylvania|Klausenburg|46.50|24.30|at|2000|23200|0|ROU
Banat|Temesvár|45.70|21.20|at|1200|31110|0|ROU SRB
Croatia|Agram|45.50|16.60|at|900|22100|0|HRV SVN
Illyria|Trieste|45.55|14.30|at|700|12101|1|SVN HRV ITA
Venetia|Venice|45.50|12.00|at|2100|31002|1|ITA
Dalmatia|Zara|43.70|16.60|at|300|12000|1|HRV
Brandenburg|Berlin|52.45|13.30|pr|1300|22002|0|DEU POL
Pomerania|Stettin|53.80|15.60|pr|700|22000|1|POL DEU
East Prussia|Königsberg|54.30|21.30|pr|1000|32001|1|RUS POL LTU
West Prussia|Danzig|53.90|18.40|pr|850|32001|1|POL
Posen|Posen|52.20|17.30|pr|1200|31001|0|POL
Mazovia|Warsaw|52.40|21.00|pr|1500|31001|0|POL
Silesia|Breslau|50.90|17.00|pr|2000|21333|0|POL
Magdeburg|Magdeburg|52.00|11.60|pr|900|31121|0|DEU
Westphalia|Münster|51.80|7.70|pr|900|21232|0|DEU
Bavaria|Munich|48.30|11.90|by|2300|32101|0|DEU
Swabia|Stuttgart|48.50|9.00|by|2000|32102|0|DEU
Franconia|Nuremberg|49.80|11.10|by|1300|32102|0|DEU
Saxony|Dresden|51.10|13.20|by|2000|21223|0|DEU
Hesse|Frankfurt|50.50|8.90|by|1300|22111|0|DEU
Thuringia|Weimar|50.90|11.00|by|900|22101|0|DEU
Hanover|Hanover|52.70|9.30|by|1400|31110|1|DEU
Mecklenburg|Rostock|53.70|12.20|by|500|31000|1|DEU
Ingria|St. Petersburg|59.60|30.20|ru|1100|12102|1|RUS
Novgorod|Novgorod|58.40|33.00|ru|900|13100|0|RUS
Karelia|Petrozavodsk|61.80|33.50|ru|300|03200|0|RUS
Pskov|Pskov|57.10|29.20|ru|900|22001|0|RUS
Estonia|Reval|58.90|25.60|ru|500|22000|1|EST
Livonia|Riga|56.90|25.00|ru|1100|22001|1|LVA
Lithuania|Vilna|55.20|24.30|ru|1900|32000|0|LTU
White Russia|Minsk|53.70|27.60|ru|2000|23000|0|BLR
Polesia|Brest-Litovsk|52.30|25.20|ru|900|23000|0|BLR
Vitebsk|Vitebsk|55.10|29.90|ru|1100|22001|0|BLR
Smolensk|Smolensk|54.50|32.80|ru|1500|22101|0|RUS
Moscow|Moscow|55.70|37.40|ru|3300|22113|0|RUS
Tver|Tver|57.30|36.00|ru|1500|22001|0|RUS
Yaroslavl|Yaroslavl|58.30|40.00|ru|1900|13102|0|RUS
Nizhny Novgorod|Nizhny Novgorod|56.10|43.50|ru|1900|22212|0|RUS
Tula|Tula|53.60|37.20|ru|2300|31321|0|RUS
Ryazan|Ryazan|54.10|41.00|ru|2100|32111|0|RUS
Oryol|Oryol|52.40|34.90|ru|2000|32101|0|RUS
Voronezh|Voronezh|51.30|40.00|ru|1900|31100|0|RUS
Little Russia|Kharkov|49.80|35.50|ru|2300|31021|0|UKR
Chernigov|Chernigov|51.40|32.00|ru|1500|32000|0|UKR
Kiev|Kiev|49.80|30.60|ru|2100|31001|0|UKR
Volhynia|Zhitomir|50.60|27.00|ru|2300|32001|0|UKR
Kherson|Odessa|47.30|31.60|ru|700|30010|1|UKR
Yekaterinoslav|Yekaterinoslav|48.00|36.00|ru|700|30230|0|UKR
Crimea|Sevastopol|45.20|34.20|ru|250|21000|1|UKR RUS
Don Cossacks|Cherkassk|47.60|40.80|ru|500|30020|1|RUS
Svealand|Stockholm|59.50|16.80|se|700|22201|1|SWE
Götaland|Gothenburg|58.20|13.00|se|900|22101|1|SWE
Småland|Kalmar|57.30|15.90|se|500|13200|1|SWE
Scania|Malmö|55.95|13.70|se|350|31010|1|SWE
Dalarna|Falun|60.90|14.80|se|250|13300|0|SWE
Norrland|Sundsvall|63.00|16.60|se|200|03100|1|SWE
Finland Proper|Åbo|61.00|22.70|se|450|22100|1|FIN ALD
Nyland|Helsingfors|61.10|25.70|se|250|22100|1|FIN
Savonia|Kuopio|62.90|27.60|se|200|13000|0|FIN
Swedish Pomerania|Stralsund|54.20|13.20|se|120|31000|1|DEU
Zealand|Copenhagen|55.50|11.60|dk|450|31002|1|DNK
Jutland|Aarhus|56.10|9.30|dk|500|31000|1|DNK
Holstein|Kiel|54.20|9.80|dk|600|31001|1|DEU
Akershus|Christiania|60.20|10.80|dk|400|13300|1|NOR
Bergenhus|Bergen|60.50|6.60|dk|350|12100|1|NOR
Trondhjem|Trondhjem|63.30|10.80|dk|200|12200|1|NOR
Bern|Bern|46.80|7.60|ch|900|21002|0|CHE
Zürich|Zürich|47.10|8.90|ch|850|21002|0|CHE LIE
Papal States|Rome|42.30|12.40|na|1500|21101|1|ITA VAT
Ancona|Ancona|43.30|13.20|na|900|21001|1|ITA
Campania|Naples|41.00|14.60|na|2300|31002|1|ITA
Apulia|Bari|41.00|16.60|na|1200|31001|1|ITA
Calabria|Reggio|39.00|16.40|na|800|22100|1|ITA
Sicily|Palermo|37.60|14.10|na|1700|31001|1|ITA MLT
Sardinia|Cagliari|40.00|9.10|na|400|21110|1|ITA
Thrace|Constantinople|41.30|28.00|ot|1300|21002|1|TUR
Rumelia|Adrianople|42.10|25.80|ot|1000|32001|0|BGR TUR
Macedonia|Salonica|41.10|22.90|ot|1000|21102|1|GRC MKD
Morea|Athens|38.40|22.60|ot|700|21001|1|GRC
Epirus|Janina|40.00|20.60|ot|700|12000|1|GRC ALB
Bulgaria|Sofia|42.80|23.50|ot|900|22101|0|BGR
Silistria|Varna|43.50|27.00|ot|800|31000|1|BGR ROU
Serbia|Belgrade|44.10|20.90|ot|800|22210|0|SRB KOS KOS
Bosnia|Sarajevo|44.10|17.90|ot|800|13210|0|BIH MNE
Wallachia|Bucharest|44.50|26.00|ot|1500|31000|0|ROU
Moldavia|Jassy|47.00|27.50|ot|1200|32000|0|ROU MDA
Aidin|Smyrna|38.30|28.00|ot|1300|31002|1|TUR
Bursa|Bursa|39.80|29.60|ot|900|21012|1|TUR
Anatolia|Ankara|39.70|32.70|ot|1300|21001|0|TUR
Karaman|Konya|37.40|32.40|ot|900|21001|0|TUR
Crete|Candia|35.25|24.80|ot|250|21000|1|GRC
"""
PROV = []
for l in T.strip().split("\n"):
    n, c, la, lo, o, p, d, port, src = l.split("|")
    PROV.append(dict(name=n, city=c, lat=float(la), lon=float(lo), owner=o, pop=int(p), res=[int(x) for x in d], port=int(port), src=src.split()))
# where the city itself stands, when that differs from the middle of the province given above; ports lie on the coast
CITY = {"Paris": (48.86, 2.35), "Rouen": (49.49, .15), "Brest": (48.39, -4.45), "Nantes": (47.25, -2.1), "Bordeaux": (44.9, -.75), "Toulouse": (43.6, 1.44), "Marseille": (43.32, 5.4), "Lyon": (45.76, 4.84), "Dijon": (47.32, 5.04), "Reims": (49.25, 4.03), "Orléans": (47.9, 1.9), "Strasbourg": (48.57, 7.7), "Lille": (50.95, 1.95), "Brussels": (51.2, 4.2), "Amsterdam": (52.4, 4.75), "Cologne": (50.9, 6.9), "Turin": (45.07, 7.68), "Genoa": (44.42, 8.93), "Milan": (45.46, 9.19), "Florence": (43.55, 10.4), "Ajaccio": (41.93, 8.78),
 "London": (51.48, .3), "Bristol": (51.45, -2.75), "Norwich": (52.6, 1.65), "Birmingham": (52.48, -1.9), "Liverpool": (53.45, -2.95), "Newcastle": (54.98, -1.5), "Cardiff": (51.5, -3.2), "Edinburgh": (55.95, -3.15), "Inverness": (57.52, -4.1), "Dublin": (53.35, -6.2), "Cork": (51.85, -8.35), "Belfast": (54.62, -5.85),
 "Madrid": (40.42, -3.7), "Cádiz": (36.6, -6.2), "Málaga": (36.75, -4.4), "Valencia": (39.46, -.4), "Barcelona": (41.4, 2.15), "Zaragoza": (41.65, -.89), "Burgos": (42.34, -3.7), "Bilbao": (43.32, -3.0), "Corunna": (43.33, -8.35), "Badajoz": (38.88, -6.85), "Palma": (39.58, 2.68), "Lisbon": (38.72, -9.2), "Porto": (41.15, -8.58),
 "Vienna": (48.2, 16.37), "Linz": (48.3, 14.29), "Innsbruck": (47.26, 11.39), "Graz": (47.07, 15.44), "Prague": (50.08, 14.43), "Brünn": (49.2, 16.61), "Cracow": (50.1, 19.95), "Lemberg": (49.84, 24.03), "Buda": (47.5, 19.03), "Pressburg": (48.2, 17.2), "Debrecen": (47.53, 21.63), "Klausenburg": (46.77, 23.6), "Temesvár": (45.76, 21.23), "Agram": (45.8, 15.98), "Trieste": (45.6, 13.85), "Venice": (45.45, 12.2), "Zara": (44.05, 15.35),
 "Berlin": (52.52, 13.4), "Stettin": (53.85, 14.6), "Königsberg": (54.7, 20.4), "Danzig": (54.33, 18.65), "Posen": (52.4, 16.92), "Warsaw": (52.23, 21.0), "Breslau": (51.1, 17.03), "Magdeburg": (52.13, 11.63), "Münster": (51.96, 7.63), "Munich": (48.14, 11.58), "Stuttgart": (48.78, 9.18), "Nuremberg": (49.45, 11.08), "Dresden": (51.05, 13.74), "Frankfurt": (50.11, 8.68), "Weimar": (50.98, 11.33), "Hanover": (53.85, 8.75), "Rostock": (54.13, 12.1),
 "St. Petersburg": (59.93, 30.2), "Novgorod": (58.52, 31.27), "Petrozavodsk": (61.8, 34.2), "Pskov": (57.82, 28.33), "Reval": (59.42, 24.75), "Riga": (56.98, 24.1), "Vilna": (54.69, 25.28), "Minsk": (53.9, 27.57), "Brest-Litovsk": (52.1, 23.8), "Vitebsk": (55.19, 30.2), "Smolensk": (54.78, 32.05), "Moscow": (55.75, 37.62), "Tver": (56.86, 35.9), "Yaroslavl": (57.63, 39.87), "Nizhny Novgorod": (56.3, 43.9), "Tula": (54.19, 37.62), "Ryazan": (54.63, 39.74), "Oryol": (52.97, 36.06), "Voronezh": (51.67, 39.2), "Kharkov": (50.0, 36.23), "Chernigov": (51.5, 31.3), "Kiev": (50.45, 30.52), "Zhitomir": (50.25, 28.66), "Odessa": (46.5, 30.7), "Yekaterinoslav": (48.46, 35.04), "Sevastopol": (44.65, 33.6), "Cherkassk": (47.2, 39.4),
 "Stockholm": (59.32, 18.1), "Gothenburg": (57.7, 11.95), "Kalmar": (56.68, 16.33), "Malmö": (55.6, 13.02), "Falun": (60.6, 15.63), "Sundsvall": (62.4, 17.3), "Åbo": (60.45, 22.25), "Helsingfors": (60.2, 24.95), "Kuopio": (62.9, 27.68), "Stralsund": (54.33, 13.1), "Copenhagen": (55.68, 12.55), "Aarhus": (56.15, 10.2), "Kiel": (54.33, 10.12), "Christiania": (59.88, 10.72), "Bergen": (60.38, 5.32), "Trondhjem": (63.42, 10.4), "Bern": (46.95, 7.45), "Zürich": (47.37, 8.54),
 "Rome": (41.8, 12.3), "Ancona": (43.6, 13.5), "Naples": (40.85, 14.25), "Bari": (41.12, 16.85), "Reggio": (38.12, 15.67), "Palermo": (38.12, 13.35), "Cagliari": (39.22, 9.1), "Constantinople": (41.02, 28.95), "Adrianople": (41.68, 26.56), "Salonica": (40.63, 22.93), "Athens": (37.97, 23.65), "Janina": (39.55, 20.4), "Sofia": (42.7, 23.32), "Varna": (43.2, 27.9), "Belgrade": (44.75, 20.45), "Sarajevo": (43.86, 18.41), "Bucharest": (44.43, 26.1), "Jassy": (47.16, 27.59), "Smyrna": (38.42, 27.1), "Bursa": (40.35, 29.0), "Ankara": (39.93, 32.86), "Konya": (37.87, 32.48), "Candia": (35.33, 25.13)}

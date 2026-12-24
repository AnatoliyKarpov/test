extends Node
# База: предметы, рецепты, постройки, существа, добыча
const VER := "1.4.0"
var I := {}
var R := {}      # рецепты по id
var B := {}      # постройки
var story := {}

func it(id: String, n: String, t: String, d: String, x := {}) -> void:
	var e := {"id":id,"n":n,"t":t,"d":d,"m":id,"st":1}
	if t in ["mat","food","ammo","potion"]: e.st = 50 if t != "food" else 20
	if t == "ammo": e.st = 100
	if t == "potion": e.st = 10
	e.merge(x, true); I[id] = e

func rec(id: String, inp: Dictionary, at: String, how: String, hint := "", n := 1) -> void:
	R[id] = {"id":id,"in":inp,"at":at,"how":how,"hint":hint,"n":n}

func bld(id: String, n: String, cost: Dictionary, how: String, cat: String, d := "", x := {}) -> void:
	var e := {"id":id,"n":n,"in":cost,"how":how,"cat":cat,"d":d,"hp":200,"snap":"free","rad":0.0,"m":id,"hint":""}
	e.merge(x, true); e.hp = int(e.hp*2) if e.has("hp") else 0; B[id] = e  # постройки вдвое крепче

func _init() -> void:
	# ---------- материалы ----------
	for a in [["i_wood","Древесина","Горит, строит, спасает."],["i_core","Смолистый брус","Плотный ствол сосны. Держит удар и натяжение."],["i_stone","Камень","Тяжёлый. С веткой уже инструмент."],["i_flint","Кремень","Острее камня. Просится на древко."],["i_fiber","Волокно","Скрученная трава. Свяжет что угодно: тетиву, бинт, верёвку."],["i_resin","Смола","Липкая и горючая. Факелы любят смолу."],["i_hide","Шкура","Если сшить волокном, согреет."],["i_pelt","Волчий мех","Густой. Мороз его не продует."],["i_fur","Белая шкура","С великана. Тёплая даже без хозяина."],["i_cloth","Защитная ткань","Прорезиненная. Гул вязнет в ней."],["i_bone","Кость","Крепкая. Хороша для наконечников и клея."],["i_feather","Перо","Держит стрелу в полёте."],["i_coal","Уголь","Жарче дерева. Нужен любому горну."],["i_copper_ore","Медная руда","Рыжая. Плавится с углём."],["i_tin_ore","Оловянная руда","Светлая и мягкая."],["i_iron_ore","Болотное железо","Ржавая кровь топи."],["i_star_ore","Звёздная руда","Тихо звенит в кармане."],["i_copper","Слиток меди","Мягковат сам по себе. Олово сделало бы его злее."],["i_tin","Слиток олова","Добавка, а не металл для меча."],["i_bronze","Слиток бронзы","Медь, которая научилась кусаться."],["i_iron","Слиток железа","Честный металл."],["i_star","Слиток звон-стали","Поёт, если провести пальцем."],["i_crystal","Звон-кристалл","Дрожит на девяти герцах."],["i_scrap","Металлолом","Станция щедра на железки."],["i_board","Плата","Ещё живая."],["i_battery","Батарея","Кристалл в металле. Держит заряд."],["i_gland","Ядовитая железа","Осторожно: и яд, и лекарство."],["i_glow","Болотный огонь","Светит, не грея."],["i_chain","Ржавая цепь","Кто-то долго её носил."],["i_icecore","Сердце льда","Не тает."],["i_reed","Тростник","Полый, гибкий, вьётся в верёвку."],["i_tok1","Рог Рогача","Твёрже бронзы. Таким можно колоть рудные камни."],["i_tok2","Тлеющее сердце","Корень, в котором не гаснет огонь."],["i_tok3","Малый колокол","Звонит под водой."],["i_tok4","Ядро глушителя","Шумит ровно и упрямо."],["i_tok5","Рог Привратника","Один вдох, и дрожит гора."],["i_tok6","Лицо","Оно улыбается, если отвернуться."]]:
		it(a[0], a[1], "mat", a[2])
	it("i_kelp","Водоросли","mat","Солёные. Сытные, если сварить, и крепкие, если скрутить.")
	it("i_pearl","Жемчужина","mat","Холодная. Коробейник за такую отдаст многое.")
	it("i_photo","Фотография","mat","")
	# ---------- еда: hp, выносливость, минуты, восстановление ----------
	for a in [["i_berry","Ягоды","Сладкие. С мёдом травы дают варенье.",10,14,6,1],["i_mushroom","Гриб","Лучше, чем ничего. С мясом совсем другое дело.",12,12,6,1],["i_mushroom_blue","Синий гриб","Светится. Съедобен, говорят.",14,26,7,1],["i_herb","Тысячелистник","Горький. Останавливает кровь.",4,6,4,1],["i_frostberry","Морозника","Щиплет язык холодом.",18,34,8,2],["i_meat","Сырое мясо","На костёр бы его.",4,2,2,0],["i_meat_c","Жареное мясо","Просто и честно.",32,12,12,2],["i_jam","Варенье","Ягоды и трава, долгий огонь.",18,38,14,2],["i_soup","Грибная похлёбка","Греет до пяток.",26,46,15,2],["i_stew","Густое рагу","После такого идут на медведя.",55,22,18,3],["i_bluesoup","Синий суп","Язык немеет, ноги бегут.",26,68,18,3],["i_sausage","Топяная колбаса","Не спрашивай, из кого.",66,24,20,4],["i_pie","Мясной пирог","Пахнет домом, которого не помнишь.",74,42,24,4],["i_can","Тушёнка, 1974","Срок годности истёк. Или ещё не начался.",44,30,14,3],["i_roast","Печёное с морозникой","Жар и холод на одной тарелке.",60,80,24,4],["i_fish","Рыба","Серебристая. На костёр бы.",4,6,3,0],["i_fish_red","Красная рыба","Жирная, осенняя.",8,8,4,1],["i_fish_glow","Светлячковая рыба","Светится изнутри. Ночная.",10,30,6,1],["i_fish_c","Печёная рыба","С дымком и солью.",36,26,14,2],["i_chowder","Рыбацкая уха","Густая, на водорослях.",58,52,20,4],["i_feast","Пир сторожей","Едят перед долгой ночью.",100,70,30,6]]:
		it(a[0], a[1], "food", a[2], {"hp":a[3],"sta":a[4],"dur":a[5]*60.0,"reg":a[6]})
	# ---------- зелья ----------
	it("i_bandage","Повязка","potion","Останавливает кровь: +30 здоровья за 5 секунд.",{"fx":"heal","v":30.0,"cd":12.0})
	it("m_heal","Красная настойка","potion","+75 здоровья. Горчит.",{"m":"i_m_heal","fx":"heal","v":75.0,"cd":45.0})
	it("m_stam","Настойка бегуна","potion","+100 выносливости и быстрое дыхание.",{"m":"i_m_stam","fx":"stam","v":100.0,"cd":45.0})
	it("m_cold","Горячий сбор","potion","10 минут не чувствуешь мороза.",{"m":"i_m_cold","fx":"warm","v":600.0,"cd":5.0})
	it("m_anti","Противоядие","potion","Снимает яд, 10 минут защиты.",{"m":"i_m_anti","fx":"anti","v":600.0,"cd":5.0})
	it("m_hum","Сироп тишины","potion","10 минут не слышишь гула.",{"m":"i_m_hum","fx":"nohum","v":600.0,"cd":5.0})
	# ---------- оружие ----------
	var w := func(id, n, d, dmg, dt, spd, reach, arc, sta, an, x := {}):
		var e := {"dmg":float(dmg),"dt":dt,"spd":float(spd),"reach":float(reach),"arc":float(arc),"sta":float(sta),"an":an,"slot":"r","axe":0,"pick":0}
		e.merge(x, true); it(id, n, "weapon", d, e)
	w.call("w_club","Дубина","Аргумент первого дня.",13,"blunt",.62,2.1,110,9,"swing")
	w.call("w_axe_stone","Каменный топор","Рубит деревья. И не только.",13,"slash",.66,2.0,95,9,"swing",{"axe":1,"pick":1})
	w.call("w_axe_flint","Кремнёвый топор","Острее, легче.",18,"slash",.62,2.1,95,9,"swing",{"axe":2,"pick":1})
	w.call("w_axe_bronze","Бронзовый топор","Валит ели.",32,"slash",.62,2.2,100,11,"swing",{"axe":3})
	w.call("w_axe_iron","Железный топор","Валит всё.",50,"slash",.64,2.3,100,12,"swing",{"axe":4})
	w.call("w_axe_star","Звон-топор","Дерево падает от звука.",74,"slash",.6,2.4,105,12,"swing",{"axe":5})
	w.call("w_pick_horn","Роговая кирка","Берёт медь и олово.",18,"pierce",.75,2.0,60,11,"chop",{"pick":2})
	w.call("w_pick_bronze","Бронзовая кирка","Берёт болотное железо.",28,"pierce",.72,2.0,60,11,"chop",{"pick":3})
	w.call("w_pick_iron","Железная кирка","Колет звон-кристалл.",42,"pierce",.7,2.0,60,12,"chop",{"pick":4})
	w.call("w_pick_star","Звон-кирка","Для звёздной руды и терпеливых.",60,"pierce",.66,2.1,60,12,"chop",{"pick":5})
	w.call("w_spear_flint","Кремнёвое копьё","Держит зверя на расстоянии.",20,"pierce",.56,3.0,40,8,"stab")
	w.call("w_spear_bronze","Бронзовое копьё","Длинная рука.",35,"pierce",.54,3.1,40,9,"stab")
	w.call("w_spear_iron","Железное копьё","Очень длинная рука.",54,"pierce",.54,3.2,40,10,"stab")
	w.call("w_sword_bronze","Бронзовый меч","Быстрый и верный.",36,"slash",.5,2.3,120,9,"swing")
	w.call("w_sword_iron","Железный меч","Клинок сторожей.",57,"slash",.5,2.4,120,10,"swing")
	w.call("w_sword_star","Поющий меч","Каждый взмах отзывается.",84,"slash",.48,2.6,130,11,"swing",{"son":15.0})
	w.call("w_mace_bronze","Бронзовая булава","Дробит кору и кости.",42,"blunt",.76,2.2,100,13,"swing")
	w.call("w_mace_iron","Железная булава","Утопцы её не любят.",66,"blunt",.76,2.3,100,14,"swing")
	w.call("w_mace_bell","Колокол на древке","Бьёт тело и слух.",76,"blunt",.78,2.5,120,15,"swing",{"son":40.0})
	w.call("w_reson","Резонатор","Звуковой разряд. Ест батареи, сносит Тихих.",64,"sonic",.7,14.0,34,10,"cast",{"ammo":"i_battery","per":12})
	for a in [["w_bow_wood","Простой лук","Тянется туго, бьёт далеко.",16],["w_bow_core","Лук из смолистого бруса","Тугой и злой.",32],["w_bow_star","Звон-лук","Тетива поёт на девяти герцах.",58]]:
		it(a[0], a[1], "bow", a[2], {"dmg":float(a[3]),"slot":"r","dt":"pierce","sta":8.0,"spd":.55})
	for a in [["w_arrow_wood","Стрелы",8,""],["w_arrow_flint","Кремнёвые стрелы",14,""],["w_arrow_bronze","Бронзовые стрелы",22,""],["w_arrow_iron","Железные стрелы",32,""],["w_arrow_star","Кристальные стрелы",36,"son"]]:
		it(a[0], a[1], "ammo", "Урон +%d." % a[2], {"dmg":float(a[2]),"son":(20.0 if a[3] != "" else 0.0)})
	it("i_bomb","Звон-граната","throw","Бросок [ЛКМ]. Взрыв звука: 120 урона вокруг.",{"st":20,"slot":"r","dmg":120.0,"dt":"sonic"})
	# ---------- щиты, свет, броня, обереги ----------
	it("w_shield_wood","Деревянный щит","shield","Блок [ПКМ]. Вовремя подставишь — собьёшь удар.",{"slot":"l","blk":16.0})
	it("w_shield_bronze","Бронзовый щит","shield","Держит лешего.",{"slot":"l","blk":34.0})
	it("w_shield_iron","Железный щит","shield","Держит почти всё.",{"slot":"l","blk":56.0})
	it("w_torch","Факел","light","Свет и немного тепла. Тихие его не любят.",{"slot":"l","lum":9.0})
	it("w_lantern","Фонарь","light","Холодный яркий свет. Не гаснет под дождём.",{"slot":"l","lum":14.0})
	for a in [["w_dag_flint","Кремнёвый нож","Быстрый. Любит чужие спины.",11,.40],["w_dag_bronze","Бронзовый кинжал","Кто не слышал шагов, тот не успел обернуться.",22,.38],["w_dag_iron","Железный кинжал","Тихий и честный.",36,.37],["w_dag_star","Поющий кинжал","Поёт так тонко, что слышит только тот, в кого вошёл.",54,.35]]: w.call(a[0],a[1],a[2]+" Со спины по незаметившему: урон ×4.",a[3],"pierce",a[4],1.75,85,5,"swing",{"bs":4.0,"son":(8.0 if a[0].ends_with("star") else 0.0)})
	# ---------- новые виды оружия ----------
	w.call("w_sword_bone","Костяной меч","Заточенная кость на обмотке. Быстрый.",19,"slash",.52,2.2,115,8,"swing")
	w.call("w_mace_stone","Каменная кувалда","Камень на толстом древке. Оглушает.",22,"blunt",.80,2.1,95,12,"swing")
	for a in [["bronze","Бронзовый двуручник","Метёт всех вокруг.",58],["iron","Железный двуручник","Один взмах, и дорога свободна.",92],["star","Поющий двуручник","Гудит, как колокол на ветру.",135]]: w.call("w_gsw_"+a[0],a[1],a[2]+" Две руки.",a[3],"slash",.92,2.95,175,17,"great",{"two":1,"son":(20.0 if a[0] == "star" else 0.0)})
	for a in [["stone","Каменная секира","Тяжёлая и честная.",36],["bronze","Бронзовая секира","Рубит вместе с доспехом.",78],["iron","Железная секира","Её слышно за версту.",122],["star","Звон-секира","Раскалывает даже тишину.",178]]: w.call("w_gax_"+a[0],a[1],a[2]+" Две руки. Пробивает защиту.",a[3],"slash",1.14,2.6,95,19,"heavy",{"two":1,"pen":.55,"son":(24.0 if a[0] == "star" else 0.0)})
	for a in [["flint","Кремнёвые топорики","Два лучше одного.",11],["bronze","Бронзовые топорики","Стучат, как дождь.",21],["iron","Железные топорики","Не дают вздохнуть.",33],["star","Звон-топорики","Поют на два голоса.",49]]: w.call("w_dual_"+a[0],a[1],a[2]+" По одному в руке. Чем дольше попадаешь, тем быстрее бьёшь.",a[3],"slash",.38,1.95,100,6,"dual",{"two":1,"ramp":1})
	for a in [["w_jav_flint","Кремнёвые дротики","Летят далеко, втыкаются крепко.",26,1.0],["w_jav_bronze","Бронзовые дротики","Тяжёлое жало.",47,1.0],["w_jav_iron","Железные дротики","Пробивают доску.",72,1.0],["w_tkn_flint","Метательные ножи","Лёгкие и быстрые.",13,.55],["w_tkn_iron","Железные метательные ножи","Свистят тихо.",38,.55]]:
		it(a[0],a[1],"missile",a[2]+" [ЛКМ] бросить. Многие можно подобрать.",{"st":10,"slot":"r","dmg":float(a[3]),"dt":"pierce","sta":9.0 if a[4] == 1.0 else 5.0,"spd":.62*a[4]+.02,"heavy":a[4] == 1.0,"bs":3.0 if a[4] < 1 else 2.0})
	for a in [["w_xbow_bronze","Бронзовый арбалет","Взвёл, прицелился, выдохнул.",52],["w_xbow_iron","Железный арбалет","Пробивает двоих.",86],["w_xbow_star","Звон-арбалет","Тетива из звон-стали.",124]]: it(a[0],a[1],"bow",a[2]+" Бьёт сильнее лука, но взводится долго, и в это время не побегаешь. Стрелы общие.",{"dmg":float(a[3]),"slot":"r","dt":"pierce","sta":6.0,"spd":2.0,"xb":1,"two":1,"pierce":1 if a[0] != "w_xbow_bronze" else 0})
	# именные вещи: их находят
	w.call("u_fang","Волчья пара","Два клинка одной стаи. Часть урона возвращается здоровьем.",27,"slash",.36,2.0,100,6,"dual",{"two":1,"ramp":1,"leech":.06,"uniq":1,"tier":2})
	w.call("u_moon","Лунный серп","Ночью он длиннее, чем днём. Ночью урон +35%.",48,"slash",.5,2.5,140,10,"swing",{"night":.35,"uniq":1,"tier":2})
	w.call("u_butcher","Мясник","Хозяин лагеря звал его по имени. По зверям +40%.",104,"slash",1.1,2.6,100,18,"heavy",{"two":1,"pen":.55,"beast":.4,"uniq":1,"tier":3})
	w.call("u_thorn","Заноза","Рана от неё не закрывается сама.",58,"pierce",.54,3.3,40,9,"stab",{"bleed":.5,"uniq":1,"tier":3})
	it("u_long","Далёкий голос","bow","Стрелы летят дальше и проходят насквозь.",{"dmg":46.0,"slot":"r","dt":"pierce","sta":8.0,"spd":.6,"pierce":2,"far":1.35,"uniq":1,"tier":3})
	it("i_fowl","Тушка птицы","food","Ощипать, и на угли.",{"hp":4.0,"sta":3.0,"dur":120.0,"reg":0})
	it("i_fowl_c","Жареная птица","food","Хрустящая корочка, тёмное мясо.",{"hp":38.0,"sta":22.0,"dur":840.0,"reg":2})
	it("i_plume","Большое перо","mat","Длинное и упругое. Дальние стрелы любят такие.")
	it("w_arrow_long","Дальние стрелы","ammo","Урон +18. Летят заметно дальше обычных.",{"dmg":18.0,"far":1.3})
	it("t_plume","Птичий убор","trinket","+15 выносливости. Бег тратит меньше сил, шаг тише.",{"slot":"t","psta":15.0,"quiet":.8,"swift":.25})
	it("w_rod","Удочка","rod","[ЛКМ] по воде: забросить. Клюнуло: снова [ЛКМ], не зевай.",{"slot":"r"})
	it("w_hammer","Молот","hammer","Стройка: [ПКМ] меню, [ЛКМ] ставить, [R] повернуть, [X] разобрать.",{"slot":"r"})
	for a in [[1,"Меховой капюшон","Меховая куртка","Меховые штаны","Тепло первой ночи.",10.0,.35,0.0],[2,"Бронзовый шлем","Бронзовая чешуя","Бронзовые поножи","Бронза помнит кузнеца.",24.0,0.0,0.0],[3,"Железный шлем","Железный панцирь","Железные поножи","Тяжело, зато надёжно.",40.0,.35,0.0],[4,"Шлем акустика","Костюм акустика","Штаны акустика","Глушит гул станции.",46.0,.5,1.0],[5,"Шлем сторожа","Доспех сторожа","Поножи сторожа","Звон-сталь и бронза. Не для людей ковали.",64.0,.6,.5]]:
		for k in 3:
			var f: float = [.27,.43,.30][k]; var e := {"slot":["ah","ab","al"][k],"ar":a[5]*f,"vis":a[0],"set":a[0]}
			if a[6] > 0: e["cold"] = a[6]*f
			if a[7] > 0: e["hum"] = a[7]*f
			it("%s_%d" % ["hbl"[k],a[0]], a[1+k], "armor", a[4], e)
	it("i_kit","Ремнабор","kit","Чинит самую изношенную из надетых вещей наполовину. Работает где угодно.",{"st":10,"m":"i_kit"})
	it("t_cape","Волчий плащ","trinket","Мороз не страшен.",{"slot":"t","cold":1.0})
	it("t_ears","Глухие обереги","trinket","Гул не страшен.",{"slot":"t","hum":1.0})
	it("t_belt","Пояс носильщика","trinket","+25 выносливости, добыча падает щедрее.",{"slot":"t","psta":25.0,"loot":.2})
	it("t_amul","Амулет звонаря","trinket","+25 здоровья. Тишь почти не ранит.",{"slot":"t","php":25.0,"hush":1.0})
	it("t_box","Музыкальная шкатулка","trinket","Одна мелодия, всё та же. Тишь и гул почти не трогают, а у огня раны затягиваются вдвое быстрее.",{"slot":"t","hush":1.0,"hum":.5,"php":15.0})
	it("t_fang","Клык вожака","trinket","Удары по раненому зверю злее на 20%. Шаг тише.",{"slot":"t","fang":.2,"quiet":.7})
	it("t_ring","Кольцо прилива","trinket","+20 к здоровью и силам. Вода расступается.",{"slot":"t","php":20.0,"psta":20.0,"swim":1.0})
	it("t_silk","Плащ Ткачихи","trinket","Тебя замечают вдвое позже.",{"slot":"t","quiet":.5,"cold":.3})
	# ---------- призывы ----------
	it("o_1","Связка с костью","offer","Трава, ягоды, кость. Кто-то придёт на запах.",{"m":"i_herb"})
	it("o_2","Лента со смолой","offer","Смола и синий гриб. Корни это любят.",{"m":"i_resin"})
	it("o_3","Поминальная верёвка","offer","Железо, огонь и тростник. Чтобы поднять со дна.",{"m":"i_chain"})
	it("o_4","Блок вызова","offer","Батареи, кристалл, плата. Ангар ответит.",{"m":"i_battery"})
	it("o_5","Подношение порогу","offer","Лёд, шкура, тепло.",{"m":"i_icecore"})
	it("o_6","Пять отзвуков","offer","Всё, что осталось от пятерых.",{"m":"i_tok3"})

	# ================= РЕЦЕПТЫ =================
	rec("w_axe_stone",{"i_wood":3,"i_stone":2},"","start")
	rec("w_hammer",{"i_wood":2,"i_stone":1},"","start")
	rec("w_club",{"i_wood":5},"","guess","Одна только древесина, но побольше. Уже оружие.")
	rec("w_torch",{"i_wood":1,"i_resin":1},"","guess","Палка и то, что хорошо горит.")
	rec("i_fiber",{"i_herb":1,"i_reed":2},"","guess","Тростник с травой скручиваются в волокно.",5)
	rec("i_bandage",{"i_fiber":2,"i_herb":1},"","guess","Трава останавливает кровь. Чем бы её примотать?",2)
	rec("w_axe_flint",{"i_wood":4,"i_flint":4},"bench","guess","Кремень острее камня. Топору бы понравилось.")
	rec("w_spear_flint",{"i_wood":5,"i_flint":2,"i_fiber":2},"bench","guess","Кремень, привязанный к длинной палке.")
	rec("w_bow_wood",{"i_wood":8,"i_fiber":5},"bench","guess","Гибкое дерево и тетива.")
	rec("w_arrow_wood",{"i_wood":4,"i_feather":1},"","guess","Прямая щепа и перо летят ровно.",20)
	rec("w_arrow_flint",{"i_wood":4,"i_flint":1,"i_feather":1},"bench","guess","Стрелам не хватает острия.",20)
	rec("w_shield_wood",{"i_wood":8,"i_resin":3},"bench","guess","Доски, схваченные смолой. За ними можно спрятаться.")
	rec("i_kit",{"i_fiber":2,"i_resin":2,"i_flint":1},"","start")
	rec("b_1",{"i_hide":3,"i_fiber":2},"bench","guess","Шкуры, если их сшить, согреют.")
	rec("h_1",{"i_hide":1,"i_fiber":1},"bench","set"); rec("l_1",{"i_hide":2,"i_fiber":1},"bench","set")
	rec("t_belt",{"i_hide":4,"i_bone":3},"bench","scroll")
	rec("t_cape",{"i_pelt":6,"i_bone":2,"i_fiber":5},"bench","scroll")
	rec("i_meat_c",{"i_meat":1},"fire","guess","Мясо и огонь. Тут думать нечего.")
	rec("i_fish_c",{"i_fish":1},"fire","guess","Рыба и угли. Соль уже внутри.")
	rec("i_chowder",{"i_fish":1,"i_fish_red":1,"i_kelp":1,"i_herb":1},"cauldron","guess","Две рыбы, водоросли, трава. Котёл сам подскажет.",2)
	rec("w_rod",{"i_wood":3,"i_fiber":4,"i_bone":1},"","guess","Гибкая ветка, нить и костяной крючок. У воды пригодится.")
	rec("w_dag_flint",{"i_flint":3,"i_wood":1,"i_fiber":1},"","guess","Совсем короткий кремень на рукояти. Для тех, кто ходит тихо.")
	rec("w_dag_bronze",{"i_bronze":3,"i_hide":1},"forge","scroll")
	rec("w_dag_iron",{"i_iron":4,"i_hide":1,"i_bone":1},"forge","guess","Тонкое железо, кость на рукоять, кожа, чтобы не скользило.")
	rec("w_dag_star",{"i_star":4,"i_crystal":2,"i_bone":2},"forge","guess","Звон-сталь, кристалл и кость: тихий голос.")
	rec("i_coal",{"i_wood":3},"fire","guess","Если жечь дерево медленно, останется уголь.",2)
	rec("i_jam",{"i_berry":6,"i_herb":1},"cauldron","guess","Ягоды и трава в котле.",2)
	rec("i_soup",{"i_mushroom":3,"i_herb":1},"cauldron","guess","Грибы, трава, кипяток.",2)
	rec("i_stew",{"i_meat":2,"i_mushroom":2,"i_herb":1},"cauldron","guess","Мясо любит грибы и травы.",2)
	rec("i_bluesoup",{"i_mushroom_blue":3,"i_berry":2},"cauldron","guess","Синие грибы и что-нибудь сладкое.",2)
	rec("i_sausage",{"i_meat":2,"i_gland":1,"i_herb":2},"cauldron","guess","Мясо с перчинкой. Железа топника… серьёзно?",2)
	rec("i_pie",{"i_meat":3,"i_berry":3,"i_resin":1},"cauldron","scroll","",2)
	rec("i_roast",{"i_meat":3,"i_frostberry":3},"cauldron","guess","Мясо и морозника спорят и мирятся.",2)
	rec("i_feast",{"i_meat":4,"i_frostberry":3,"i_mushroom_blue":3,"i_herb":2},"cauldron","scroll","",3)
	rec("m_heal",{"i_berry":4,"i_herb":3,"i_resin":1},"cauldron","scroll","",3)
	rec("m_stam",{"i_mushroom_blue":3,"i_herb":2},"cauldron","guess","Синий гриб гонит кровь. Усиль его травой.",3)
	rec("m_cold",{"i_resin":3,"i_herb":2,"i_mushroom":2},"cauldron","guess","Смола, грибы и трава: жжёт горло, греет ноги.",3)
	rec("m_anti",{"i_gland":1,"i_herb":3},"cauldron","scroll","",3)
	rec("m_hum",{"i_glow":1,"i_mushroom_blue":2,"i_resin":1},"cauldron","scroll","",3)
	rec("i_copper",{"i_copper_ore":2,"i_coal":1},"forge","guess","Рыжая руда и жар угля.")
	rec("i_tin",{"i_tin_ore":2,"i_coal":1},"forge","guess","Светлая руда плавится легко.")
	rec("i_bronze",{"i_copper":2,"i_tin":1},"forge","guess","Медь мягкая. Олово сделает её злее.",2)
	rec("i_iron",{"i_iron_ore":2,"i_coal":2},"forge","guess","Болотной руде нужно больше угля.")
	rec("i_star",{"i_star_ore":2,"i_coal":2,"i_crystal":1},"forge","guess","Звёздная руда не плавится сама. Кристалл дрожит рядом с ней.")
	rec("w_pick_horn",{"i_tok1":1,"i_wood":5},"bench","guess","Этот рог твёрже бронзы. Насадить бы его на древко.")
	rec("w_axe_bronze",{"i_bronze":4,"i_wood":4},"forge","guess","Бронзовый топор напрашивается сам.")
	rec("w_pick_bronze",{"i_bronze":5,"i_core":2},"forge","guess","Рог сточится. Бронза и крепкий брус надёжнее.")
	rec("w_sword_bronze",{"i_bronze":5,"i_hide":2},"forge","guess","Клинок из бронзы, рукоять в коже.")
	rec("w_spear_bronze",{"i_bronze":3,"i_core":3,"i_fiber":2},"forge","guess","Бронзовое жало на длинном брусе.")
	rec("w_mace_bronze",{"i_bronze":6,"i_core":2,"i_stone":4},"forge","scroll")
	rec("w_shield_bronze",{"i_bronze":4,"i_wood":8,"i_resin":4},"forge","guess","Щит, окованный бронзой.")
	rec("b_2",{"i_bronze":4,"i_hide":2,"i_fiber":2},"forge","guess","Бронзовые чешуи на шкуре. Нашить бы их чем-нибудь."); rec("h_2",{"i_bronze":3,"i_hide":1},"forge","set"); rec("l_2",{"i_bronze":2,"i_hide":1},"forge","set")
	rec("w_bow_core",{"i_core":8,"i_fiber":8,"i_resin":4},"bench","scroll")
	rec("w_arrow_bronze",{"i_wood":4,"i_bronze":1,"i_feather":2},"forge","guess","Бронзовые наконечники для перьев.",25)
	rec("w_axe_iron",{"i_iron":5,"i_core":4},"forge","guess","Железо на крепком брусе.")
	rec("w_pick_iron",{"i_iron":6,"i_core":3,"i_resin":2},"forge","guess","Железная кирка: брус на рукоять, смола, чтобы не слетела.")
	rec("w_sword_iron",{"i_iron":7,"i_hide":3},"forge","guess","Клинок, только теперь железный.")
	rec("w_spear_iron",{"i_iron":4,"i_core":4,"i_fiber":3},"forge","guess","Железное жало.")
	rec("w_mace_iron",{"i_iron":8,"i_core":3,"i_chain":2},"forge","scroll")
	rec("w_shield_iron",{"i_iron":6,"i_wood":8,"i_chain":2},"forge","guess","Железный круг на досках, стянутый цепями.")
	rec("h_3",{"i_iron":4,"i_pelt":1},"forge","set"); rec("l_3",{"i_iron":3,"i_pelt":1,"i_chain":1},"forge","set")
	rec("b_3",{"i_iron":5,"i_pelt":2,"i_chain":1},"forge","guess","Железо, цепь и мех на ворот.")
	rec("w_arrow_iron",{"i_wood":4,"i_iron":1,"i_feather":2},"forge","guess","Железные наконечники.",25)
	rec("w_lantern",{"i_glow":2,"i_iron":1,"i_resin":2},"forge","guess","Болотный огонь можно запереть в железо.")
	rec("t_ears",{"i_bronze":2,"i_resin":3,"i_glow":1},"bench","scroll")
	rec("i_battery",{"i_crystal":1,"i_scrap":2},"lab","guess","Кристалл дрожит. Металл это удержит.",2)
	rec("i_bomb",{"i_crystal":2,"i_scrap":2,"i_resin":2},"lab","scroll","",4)
	rec("w_reson",{"i_battery":3,"i_board":2,"i_bronze":4,"i_crystal":3},"lab","scroll")
	rec("b_4",{"i_cloth":4,"i_board":1,"i_battery":1,"i_iron":2},"lab","scroll"); rec("h_4",{"i_cloth":2,"i_board":1,"i_battery":1,"i_iron":1},"lab","set"); rec("l_4",{"i_cloth":2,"i_iron":1},"lab","set")
	rec("w_arrow_star",{"i_wood":4,"i_crystal":1,"i_feather":2},"lab","guess","Осколок кристалла вместо наконечника.",25)
	rec("w_axe_star",{"i_star":5,"i_core":4},"forge","guess","Звон-сталь на топор.")
	rec("w_pick_star",{"i_star":6,"i_core":4},"forge","guess","Звон-сталь на кирку. Запас бруса не помешает… или хватит того же?")
	rec("w_sword_star",{"i_star":8,"i_crystal":4,"i_fur":2},"forge","scroll")
	rec("w_mace_bell",{"i_star":6,"i_bronze":8,"i_core":4,"i_tok3":1},"forge","scroll")
	rec("w_bow_star",{"i_star":5,"i_core":6,"i_crystal":3,"i_fiber":10},"forge","scroll")
	rec("b_5",{"i_star":5,"i_bronze":3,"i_fur":3},"forge","scroll"); rec("h_5",{"i_star":4,"i_bronze":2,"i_fur":1},"forge","set"); rec("l_5",{"i_star":3,"i_bronze":1,"i_fur":2},"forge","set")
	rec("t_amul",{"i_star":2,"i_chain":2,"i_icecore":1},"forge","scroll")
	rec("o_1",{"i_herb":3,"i_berry":5,"i_bone":2},"","guess","Камень у круга говорит о траве, ягоде и кости.")
	rec("o_2",{"i_resin":6,"i_mushroom_blue":3},"","guess","Береста говорит о смоле и синем грибе.")
	rec("o_3",{"i_iron":2,"i_glow":2,"i_reed":6},"","guess","Доска в топи: железо, болотный огонь, тростник.")
	rec("o_4",{"i_battery":3,"i_crystal":1,"i_board":1},"lab","guess","Терминал: батареи, кристалл, плата.")
	rec("o_5",{"i_icecore":1,"i_fur":2,"m_cold":1},"","guess","Щит просит сердце льда, белую шкуру и горячий мёд. Сойдёт и сбор.")
	rec("o_6",{"i_tok4":1,"i_tok5":1,"i_icecore":2},"","guess","Ядро, рог и лёд. Чаша услышит.")
	rec("w_sword_bone",{"i_bone":6,"i_fiber":2},"bench","guess","Длинная кость, заточенная с одной стороны. Обмотать, чтобы не скользила.")
	rec("w_mace_stone",{"i_stone":8,"i_fiber":3},"bench","guess","Очень большой камень и верёвка покрепче.")
	rec("w_gax_stone",{"i_stone":6,"i_flint":4,"i_hide":2},"bench","guess","Камень, кремень и кожа на двуручное древко.")
	rec("w_dual_flint",{"i_flint":6,"i_hide":2},"bench","guess","Два куска кремня, две рукояти в коже.")
	rec("w_jav_flint",{"i_wood":3,"i_flint":2,"i_feather":1,"i_fiber":1},"bench","guess","Короткое копьё с пером: его не жалко бросить.",5)
	rec("w_tkn_flint",{"i_flint":3,"i_fiber":1},"","guess","Плоский кремень с обмоткой хорошо летит.",5)
	rec("w_gsw_bronze",{"i_bronze":9,"i_hide":3,"i_core":1},"forge","guess","Меч вдвое длиннее: бронза, кожа и брус внутри рукояти.")
	rec("w_gax_bronze",{"i_bronze":9,"i_core":4,"i_fiber":2,"i_hide":2},"forge","guess","Секира на двуручном брусе: бронза, кожа, верёвка.")
	rec("w_dual_bronze",{"i_bronze":6,"i_wood":4,"i_hide":2},"forge","guess","Два маленьких топора вместо одного большого, рукояти в коже.")
	rec("w_jav_bronze",{"i_bronze":2,"i_wood":4,"i_fiber":1},"forge","guess","Бронзовое жало на короткой палке, перевязанное волокном.",5)
	rec("w_xbow_bronze",{"i_bronze":5,"i_core":5,"i_fiber":6,"i_resin":2},"forge","guess","Лук, прикреплённый к брусу. Бронза удержит тетиву, смола склеит.")
	rec("w_gsw_iron",{"i_iron":11,"i_hide":3,"i_core":2},"forge","guess","Железный клинок в человеческий рост, с брусом в рукояти.")
	rec("w_gax_iron",{"i_iron":11,"i_core":4,"i_chain":1},"forge","guess","Железо, брус и звено цепи, чтобы голова не слетела.")
	rec("w_dual_iron",{"i_iron":7,"i_wood":4,"i_hide":2},"forge","guess","Железные топорики: дерево на рукояти, кожа поверх.")
	rec("w_jav_iron",{"i_iron":2,"i_wood":4,"i_fiber":1},"forge","guess","Железное жало на короткой палке, перевязанное волокном.",5)
	rec("w_tkn_iron",{"i_iron":2,"i_fiber":1},"forge","guess","Полоска железа, обмотка, и ничего лишнего.",5)
	rec("w_xbow_iron",{"i_iron":7,"i_core":6,"i_fiber":8,"i_chain":1},"forge","guess","Арбалет злее: железные плечи и цепь для взвода.")
	rec("w_gsw_star",{"i_star":11,"i_crystal":3,"i_hide":3},"forge","guess","Звон-сталь, кристалл в навершие, кожа на рукоять. Большой клинок.")
	rec("w_gax_star",{"i_star":11,"i_core":5,"i_fur":2},"forge","guess","Звон-сталь на брусе, белая шкура под ладони.")
	rec("w_dual_star",{"i_star":7,"i_core":2,"i_crystal":2},"forge","guess","Звон-сталь пополам: два топорика с кристаллом.")
	rec("w_xbow_star",{"i_star":7,"i_core":6,"i_crystal":3,"i_chain":1},"forge","guess","Звон-сталь вместо плеч, брус под ложе, кристалл в прицел, цепь для взвода.")
	rec("i_fowl_c",{"i_fowl":1},"fire","guess","Птица и угли.")
	rec("w_arrow_long",{"i_wood":4,"i_plume":1,"i_resin":1},"bench","guess","Большое перо и капля смолы: такая стрела улетит далеко.",20)
	rec("t_plume",{"i_plume":4,"i_hide":2,"i_fiber":2},"bench","guess","Большие перья на кожаном обруче.")
	# кирка из звон-стали отличается от топора набором
	R["w_pick_star"]["in"] = {"i_star":6,"i_core":3,"i_scrap":4}; R["w_pick_star"].hint = "Звон-сталь, брус и немного лома для клина."

	for q in [["club",90],["stone",80],["flint",120],["horn",150],["bronze",220],["wood",130],["core",240],["iron",360],["star",560],["bell",520],["w_dag_flint",110],["w_dag_bronze",190],["w_dag_iron",310],["w_dag_star",480],["w_rod",120],["reson",420],["bone",110],["w_mace_stone",130],["w_gax_stone",150],["w_dual_flint",120],["w_sword_bone",110]]: for id in I: if id.begins_with("w_") and I[id].t in ["weapon","bow","shield","rod"] and id.ends_with(q[0]): I[id]["dur"] = q[1]
	for id in ["u_fang","u_moon","u_butcher","u_thorn","u_long"]: I[id]["dur"] = 480
	for k in range(1,6): for p in "hbl": I["%s_%d" % [p,k]]["dur"] = [0,130,220,340,420,620][k]
	# ================= ПОСТРОЙКИ =================
	bld("b_campfire","Костёр",{"i_wood":4,"i_stone":4},"start","Быт","Тепло, свет, жареное мясо. Тихие обходят стороной.",{"rad":.6,"st":"fire","comfort":"fire","fire":1})
	bld("b_workbench","Верстак",{"i_wood":10},"start","Станки","Открывает стройку и половину идей.",{"rad":.7,"st":"bench"})
	bld("b_chest","Сундук",{"i_wood":8,"i_resin":2},"guess","Быт","24 ячейки. Крафт рядом берёт материалы прямо из него.",{"rad":.5,"box":24,"hint":"Доски, скреплённые смолой. Туда можно складывать."})
	bld("b_bed","Кровать",{"i_wood":8,"i_hide":2},"guess","Быт","Точка возрождения. Ночь можно проспать, если лягут все.",{"rad":.7,"comfort":"bed","hint":"Дерево и шкура. Спать на земле надоело."})
	bld("b_torch","Стоячий факел",{"i_wood":2,"i_resin":2},"bench","Быт","Свет во дворе.",{"rad":.15,"lum":8.0})
	bld("b_forge","Горн",{"i_stone":20,"i_coal":6},"guess","Станки","Плавит и куёт.",{"rad":1.1,"st":"forge","hint":"Камень держит жар. Уголь его даёт. Место для металла."})
	bld("b_cauldron","Котёл",{"i_stone":6,"i_tin":4},"guess","Станки","Супы, настойки, сборы. Огонь свой.",{"rad":.6,"st":"cauldron","fire":1,"hint":"Олово легко гнётся. Из него вышла бы посуда над камнями."})
	bld("b_lab","Лабораторный стол",{"i_scrap":10,"i_board":2,"i_crystal":2},"guess","Станки","Наука 1974 года.",{"rad":.9,"st":"lab","hint":"Лом, платы и кристалл. На станции такие столы ещё работали."})
	bld("b_chime","Било",{"i_wood":10,"i_bronze":4},"scroll","Защита","Во время Тиши защищает всё в радиусе 22 метров.",{"rad":.6,"safe":22.0,"comfort":"chime"})
	bld("b_waystone","Камень-путь",{"i_stone":15,"i_tin":3,"i_copper":3},"scroll","Защита","Перемещение между камнями.",{"rad":.7,"way":1})
	bld("b_garden","Грядка",{"i_wood":6,"i_fiber":6,"i_herb":4},"scroll","Быт","Раз в день даёт травы и ягоды.",{"rad":0.0,"grow":1})
	bld("b_drill","Бур",{"i_scrap":12,"i_battery":4,"i_iron":6},"scroll","Станки","Раз в день приносит руду и уголь.",{"rad":.8,"grow":2})
	bld("b_boat","Лодка",{"i_wood":18,"i_resin":6,"i_fiber":6},"guess","Быт","Спускают на воду. [E] сесть, WASD грести, [E] выйти у берега.",{"rad":0.0,"m":"boat","hint":"Много дерева, смола в щели, верёвка из волокна. И вода рядом."})
	for a in [["b_floor","Пол",{"i_wood":2},"cell"],["b_wall","Стена",{"i_wood":3},"edge"],["b_window","Окно",{"i_wood":3},"edge"],["b_doorway","Дверь",{"i_wood":4},"edge"],["b_half","Полустенок",{"i_wood":2},"edge"],["b_roof","Кровля",{"i_wood":3},"cell"]]:
		bld(a[0],a[1],a[2],"bench","Дом","",{"snap":a[3]})
	B["b_doorway"]["door"] = 1
	bld("b_pillar","Столб",{"i_wood":2},"bench","Дом","",{"rad":.2})
	bld("b_palisade","Частокол",{"i_wood":4},"bench","Защита","Крепче стены.",{"snap":"edge","hp":450})
	bld("b_stonewall","Каменная стена",{"i_stone":8},"bench","Защита","Не горит и не гниёт.",{"snap":"edge","hp":900})
	bld("b_spikes","Рогатки",{"i_wood":5},"bench","Защита","Ранят любого чужого, кто лезет вплотную.",{"rad":.7,"spike":1})
	bld("b_gate","Ворота",{"i_wood":6,"i_core":1},"bench","Защита","Частокол, который открывается. Разбойники обычно бьют именно сюда.",{"snap":"edge","hp":500,"door":1})
	bld("b_snare","Силок",{"i_wood":2,"i_fiber":4},"bench","Защита","На кролика и мелкую птицу. Ставь в траве, подальше от людей, и загляни через полдня. [E] положить ягоды: ловит чаще.",{"rad":0.0,"snare":1})
	bld("b_trap","Капкан",{"i_iron":3,"i_wood":2},"bench","Защита","Держит и ранит любого, кто наступит, кроме своих. Потом его надо взвести заново.",{"rad":0.0,"trap":1})
	bld("b_logtrap","Волчья яма",{"i_wood":12,"i_stone":4},"bench","Защита","Колья под ветками. Ранит всех чужих подряд, пока не износится.",{"rad":0.0,"pit":1,"hp":260})
	bld("b_alarm","Сигнальная верёвка",{"i_wood":3,"i_fiber":4},"bench","Защита","Костяшки на верёвке. Загремят, если чужие подойдут на 24 метра.",{"rad":.2,"alarm":24.0})
	bld("b_table","Стол",{"i_wood":6},"bench","Уют","",{"rad":.6,"comfort":"table"})
	bld("b_chair","Стул",{"i_wood":3},"bench","Уют","Можно посидеть у огня.",{"rad":.2,"comfort":"chair"})
	bld("b_rug","Шкура на пол",{"i_hide":3},"bench","Уют","",{"comfort":"rug"})
	bld("b_banner","Знамя",{"i_wood":3,"i_fiber":4},"bench","Уют","",{"rad":.1,"comfort":"banner"})
	# ---------- именные звери: чужая сила, до которой можно дойти рано ----------
	for a in [["e_boar","boar",9.0,1.7,1.75,[["i_meat",6,8,1.0],["i_hide",5,7,1.0],["t_belt",1,1,1.0]]],["e_bear","bear",3.2,1.45,1.5,[["i_meat",8,10,1.0],["i_hide",8,10,1.0],["i_pearl",1,1,1.0]]],["e_wolf","wolf",8.0,1.8,1.6,[["i_pelt",6,8,1.0],["t_fang",1,1,1.0]]],["e_toad","toad",6.0,1.5,2.0,[["i_gland",4,6,1.0],["i_glow",3,4,1.0],["i_iron",4,6,1.0]]],["e_foreman","hazmat",5.5,1.4,1.55,[["i_cloth",5,7,1.0],["i_board",3,4,1.0],["i_battery",4,6,1.0]]],["e_brute","brute",3.4,1.35,1.4,[["i_fur",6,8,1.0],["i_icecore",2,3,1.0]]],["e_weaver","spider",9.0,1.6,2.1,[["i_fiber",12,18,1.0],["t_silk",1,1,1.0]]],["e_mother","wolf2",7.0,1.5,1.8,[["i_pelt",6,8,1.0],["i_star",4,6,1.0],["i_icecore",1,2,1.0]]]]:
		var e: Dictionary = M[a[1]].duplicate(true); e.hp *= a[2]; e.dmg *= a[3]; e.r *= a[4]*.9; e.reach *= 1+(a[4]-1)*.7; e.drop = a[5]; e["mdl"] = a[1]; e["scl"] = a[4]; e["elite"] = 1; e.sense = maxf(e.sense, 16); M[a[0]] = e
	var by := FileAccess.get_file_as_bytes("res://data/story.bin")
	var k := "gorn9tish".to_utf8_buffer()
	for i in by.size(): by[i] = by[i] ^ k[i % k.size()]
	story = JSON.parse_string(by.decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8())

# ---------- существа ----------
# hp, dmg, скорость, шаг, радиус тела, замах, дальность, кд
var M := {
	"boar":{"scl":1.18,"hp":34,"dmg":9,"run":5.6,"walk":1.3,"r":.5,"wind":.42,"reach":1.9,"cd":1.7,"ai":"charge","drop":[["i_meat",1,2,1.0],["i_hide",1,2,.9],["i_bone",1,1,.35]],"snd":"boar","sense":11},
	"deer":{"hp":22,"dmg":0,"run":8.2,"walk":1.2,"r":.45,"ai":"flee","drop":[["i_meat",2,3,1.0],["i_hide",1,2,1.0],["i_bone",1,1,.5]],"snd":"deer","sense":15},
	"hare":{"scl":1.35,"hp":4,"dmg":0,"run":9.8,"walk":1.5,"r":.2,"ai":"flee","zig":1,"drop":[["i_meat",1,1,1.0],["i_hide",1,1,.4]],"snd":"","sense":10},
	"wolf":{"hp":52,"dmg":13,"run":7.0,"walk":1.6,"r":.45,"wind":.36,"reach":2.0,"cd":1.5,"ai":"melee","drop":[["i_pelt",1,2,.9],["i_meat",1,1,.7],["i_bone",1,1,.5]],"snd":"growl","sense":17,"call":"howl"},
	"husk":{"scl":0.95,"hp":46,"dmg":12,"run":3.9,"walk":1.1,"r":.4,"wind":.5,"reach":2.0,"cd":1.8,"ai":"melee","res":{"pierce":.6,"sonic":2.5,"blunt":1.25},"drop":[["i_resin",1,2,.6],["i_bone",1,2,.7],["i_fiber",1,3,.7]],"snd":"moan","sense":14},
	"wood":{"hp":110,"dmg":21,"run":4.0,"walk":1.0,"r":.6,"wind":.6,"reach":2.6,"cd":2.0,"ai":"melee","alt":"slam","res":{"pierce":.5,"slash":1.2},"drop":[["i_resin",2,4,1.0],["i_core",1,3,.9],["i_wood",2,5,1.0]],"snd":"creak","sense":13},
	"spider":{"hp":50,"dmg":15,"run":5.6,"walk":1.4,"r":.6,"wind":.38,"reach":2.1,"cd":1.6,"ai":"melee","st":"poison","drop":[["i_fiber",2,5,1.0],["i_gland",1,1,.3]],"snd":"gurgle","sense":14},
	"bear":{"scl":1.12,"hp":260,"dmg":32,"run":6.4,"walk":1.2,"r":.9,"wind":.5,"reach":2.7,"cd":1.7,"ai":"melee","alt":"slam","drop":[["i_hide",4,6,1.0],["i_meat",4,6,1.0],["i_bone",2,3,1.0],["i_pelt",1,2,.6]],"snd":"growl","sense":12},
	"drowned":{"scl":0.95,"hp":130,"dmg":29,"run":3.9,"walk":1.0,"r":.45,"wind":.52,"reach":2.1,"cd":1.7,"ai":"melee","res":{"blunt":1.4,"pierce":.7},"drop":[["i_chain",1,1,.4],["i_bone",1,2,.8],["i_iron_ore",1,2,.35]],"snd":"gurgle","sense":14},
	"toad":{"hp":100,"dmg":24,"run":4.4,"walk":1.2,"r":.6,"wind":.5,"reach":1.9,"cd":2.3,"ai":"range","rng":10,"col":"8fd04a","st":"poison","drop":[["i_gland",1,2,.9],["i_meat",1,2,.7]],"snd":"gurgle","sense":14},
	"wisp":{"hp":66,"dmg":24,"run":4.2,"walk":1.2,"r":.4,"wind":.55,"reach":2.0,"cd":2.2,"ai":"range","rng":11,"col":"d8ffb0","res":{"slash":.7},"drop":[["i_glow",1,1,.9]],"snd":"shard","sense":15,"fly":1,"glow":"d8ffb0"},
	"hazmat":{"hp":190,"dmg":38,"run":4.2,"walk":1.0,"r":.45,"wind":.5,"reach":2.1,"cd":1.7,"ai":"melee","res":{"sonic":1.8},"drop":[["i_cloth",1,2,.85],["i_scrap",1,2,.6],["i_can",1,1,.25],["i_board",1,1,.12]],"snd":"moan","sense":13},
	"probe":{"hp":280,"dmg":42,"run":5.0,"walk":1.4,"r":.8,"wind":.5,"reach":2.6,"cd":1.9,"ai":"range","rng":9,"n":3,"col":"ff6a3c","res":{"slash":.6,"pierce":.7,"blunt":1.3},"drop":[["i_board",1,2,1.0],["i_scrap",2,4,1.0],["i_battery",1,1,.4]],"snd":"beep","sense":15},
	"shard":{"hp":120,"dmg":34,"run":3.8,"walk":1.0,"r":.5,"wind":.6,"reach":2.2,"cd":2.4,"ai":"range","rng":12,"n":3,"col":"6ff0e0","res":{"blunt":1.6,"pierce":.6},"drop":[["i_crystal",1,2,1.0]],"snd":"shard","sense":14,"fly":1,"glow":"6ff0e0"},
	"wolf2":{"hp":180,"dmg":46,"run":7.6,"walk":1.6,"r":.5,"wind":.34,"reach":2.1,"cd":1.4,"ai":"melee","st":"chill","res":{"fire":1.5},"drop":[["i_pelt",1,2,1.0],["i_meat",1,1,.7],["i_icecore",1,1,.12]],"snd":"growl","sense":18,"call":"howl"},
	"brute":{"hp":520,"dmg":66,"run":4.6,"walk":1.1,"r":.9,"wind":.62,"reach":3.0,"cd":2.0,"ai":"melee","alt":"slam","drop":[["i_fur",1,3,1.0],["i_icecore",1,1,.6],["i_meat",2,3,.8]],"snd":"roar1","sense":15},
	"echo":{"hp":240,"dmg":50,"run":6.0,"walk":1.4,"r":.4,"wind":.36,"reach":2.3,"cd":1.2,"ai":"melee","res":{"sonic":2.0},"drop":[["i_crystal",1,2,.6],["i_star_ore",1,3,.5]],"snd":"moan","sense":16},
	"brute2":{"hp":640,"dmg":72,"run":4.8,"walk":1.1,"r":1.0,"wind":.6,"reach":3.2,"cd":1.9,"ai":"melee","alt":"slam","res":{"sonic":1.8},"drop":[["i_star_ore",2,4,1.0],["i_icecore",1,1,.5]],"snd":"roar2","sense":15},
	"bandit":{"hp":70,"dmg":15,"run":4.9,"walk":1.5,"r":.42,"wind":.42,"reach":2.1,"cd":1.6,"ai":"melee","hum":1,"drop":[["i_hide",1,2,.5],["i_fiber",1,3,.5],["i_bandage",1,1,.35],["i_flint",1,2,.4],["i_meat_c",1,1,.25]],"snd":"","sense":16},
	"bandit_b":{"hp":52,"dmg":14,"run":4.7,"walk":1.5,"r":.4,"wind":.5,"reach":1.9,"cd":2.3,"ai":"range","rng":13,"hum":1,"arrow":1,"drop":[["w_arrow_flint",4,9,.9],["i_feather",1,3,.5],["i_bandage",1,1,.3]],"snd":"","sense":18},
	"bandit_l":{"hp":190,"dmg":26,"run":4.6,"walk":1.4,"r":.48,"wind":.62,"reach":2.7,"cd":1.9,"ai":"melee","alt":"slam","hum":1,"lead":1,"drop":[["i_copper",2,4,.9],["i_tin",1,2,.8],["i_hide",2,3,1.0],["m_heal",1,1,.6]],"snd":"","sense":18},
	"fox":{"scl":1.2,"hp":26,"dmg":0,"run":8.4,"walk":1.6,"r":.3,"ai":"flee","drop":[["i_hide",1,1,1.0],["i_meat",1,1,.6]],"snd":"","sense":15},
	"seal":{"hp":70,"dmg":0,"run":2.6,"walk":.6,"r":.55,"ai":"flee","drop":[["i_meat",2,3,1.0],["i_hide",2,3,1.0],["i_resin",1,2,.6]],"snd":"","sense":10},
	"frog":{"hp":3,"dmg":0,"run":3.6,"walk":.8,"r":.12,"ai":"flee","drop":[["i_meat",1,1,.3]],"snd":"","sense":5,"scl":.26,"mdl":"toad"},
	"b_part":{"scl":1.42,"hp":5,"dmg":0,"run":8.6,"walk":.7,"r":.16,"ai":"bird","alt_h":2.2,"drop":[["i_fowl",1,1,1.0],["i_feather",1,2,1.0]],"snd":"","sense":7,"flk":[4,6]},
	"b_ptar":{"scl":1.42,"hp":6,"dmg":0,"run":8.4,"walk":.7,"r":.16,"ai":"bird","alt_h":2.2,"drop":[["i_fowl",1,1,1.0],["i_feather",1,2,1.0]],"snd":"","sense":7,"flk":[3,5]},
	"b_grouse":{"scl":1.22,"hp":14,"dmg":0,"run":8.8,"walk":.7,"r":.24,"ai":"bird","alt_h":3.0,"drop":[["i_fowl",2,2,1.0],["i_plume",1,1,.7],["i_feather",1,2,1.0]],"snd":"","sense":8,"flk":[1,2]},
	"b_duck":{"scl":1.35,"hp":7,"dmg":0,"run":9.6,"walk":.6,"r":.18,"ai":"bird","alt_h":3.2,"water":1,"drop":[["i_fowl",1,1,1.0],["i_feather",1,2,1.0]],"snd":"","sense":8,"flk":[3,5]},
	"b_gull":{"scl":1.32,"hp":5,"dmg":0,"run":9.0,"walk":.8,"r":.17,"ai":"bird","alt_h":3.6,"drop":[["i_feather",1,2,1.0],["i_fish",1,1,.25]],"snd":"","sense":6,"flk":[3,6]},
	"b_raven":{"scl":1.3,"hp":5,"dmg":0,"run":9.4,"walk":.8,"r":.16,"ai":"bird","alt_h":3.4,"drop":[["i_feather",1,1,1.0]],"snd":"","sense":7,"flk":[2,4]},
	"b_owl":{"scl":1.2,"hp":9,"dmg":0,"run":8.6,"walk":.4,"r":.2,"ai":"bird","alt_h":2.6,"drop":[["i_feather",1,2,1.0],["i_plume",1,1,.4]],"snd":"","sense":8,"flk":[1,1]},
	"b_eagle":{"scl":1.08,"hp":18,"dmg":0,"run":11.0,"walk":.6,"r":.28,"ai":"bird","alt_h":4.6,"soar":1,"drop":[["i_plume",1,2,1.0],["i_feather",1,2,1.0]],"snd":"","sense":14,"flk":[1,1]},
	"boss1":{"hp":620,"dmg":22,"run":6.6,"walk":2.0,"r":1.4,"wind":.55,"reach":4.0,"cd":1.5,"ai":"boss","boss":1,"pat":[["melee","charge","slam"],["charge","slam","volley","melee"]],"col":"ffd27a","drop":[["i_tok1",2,2,1.0],["i_hide",6,8,1.0],["i_meat",6,8,1.0],["i_bone",5,8,1.0]],"snd":"roar1","sense":40,"music":"boss_a"},
	"boss2":{"hp":1900,"dmg":38,"run":3.4,"walk":1.4,"r":1.5,"wind":.7,"reach":5.0,"cd":3.0,"ai":"boss","boss":2,"pat":[["melee","rain","slam"],["rain","slam","summon","melee","volley"]],"add":"wood","col":"8fd04a","st":"poison","res":{"pierce":.6,"fire":1.5,"slash":1.15},"drop":[["i_tok2",1,1,1.0],["i_core",12,18,1.0],["i_resin",10,14,1.0]],"snd":"creak","sense":40,"music":"boss_a"},
	"boss3":{"hp":3400,"dmg":50,"run":3.6,"walk":1.4,"r":1.4,"wind":.7,"reach":4.8,"cd":1.4,"ai":"boss","boss":3,"pat":[["melee","ring","slam"],["ring","summon","rain","melee","slam"]],"add":"drowned","col":"b6ff7a","res":{"blunt":1.2,"pierce":.8},"drop":[["i_tok3",2,2,1.0],["i_chain",6,8,1.0],["i_iron",8,12,1.0]],"snd":"bell_mid","sense":40,"music":"boss_b"},
	"boss4":{"hp":5400,"dmg":60,"run":4.6,"walk":1.8,"r":2.0,"wind":.6,"reach":5.4,"cd":1.2,"ai":"boss","boss":4,"pat":[["melee","volley","charge"],["ring","volley","rain","charge","slam","summon"]],"add":"shard","col":"5ff0dd","res":{"slash":.75,"blunt":1.2},"drop":[["i_tok4",2,2,1.0],["i_board",6,8,1.0],["i_crystal",10,14,1.0],["i_battery",5,6,1.0]],"snd":"roar3","sense":40,"music":"boss_b"},
	"boss5":{"hp":8200,"dmg":78,"run":4.6,"walk":1.6,"r":1.6,"wind":.7,"reach":6.0,"cd":1.2,"ai":"boss","boss":5,"pat":[["melee","slam","rain"],["ring","charge","rain","melee","slam"],["ring","rain","volley","charge","summon","slam"]],"add":"wolf2","col":"a8e4ff","st":"chill","drop":[["i_tok5",2,2,1.0],["i_star",8,12,1.0],["i_fur",5,7,1.0]],"snd":"roar2","sense":45,"music":"boss_b"},
	"boss6":{"hp":13500,"dmg":84,"run":3.4,"walk":1.8,"r":2.6,"wind":.8,"reach":7.0,"cd":1.1,"ai":"boss","boss":6,"pat":[["melee","ring","volley"],["slam","rain","summon","volley","melee"],["ring","ring","rain","slam","volley","summon"]],"add":"echo","col":"9fd8ff","res":{"sonic":1.4},"drop":[["i_tok6",1,1,1.0]],"snd":"roar3","sense":60,"music":"boss_c","fly":1},
}
const MOB_IDS := ["boar","deer","hare","wolf","husk","wood","spider","bear","drowned","toad","wisp","hazmat","probe","shard","wolf2","brute","echo","brute2","boss1","boss2","boss3","boss4","boss5","boss6","e_boar","e_bear","e_wolf","e_toad","e_foreman","e_brute","e_weaver","e_mother","bandit","bandit_b","bandit_l","fox","seal","frog","b_part","b_ptar","b_grouse","b_duck","b_gull","b_raven","b_owl","b_eagle"]
# ---------- ресурсы мира: прочность, инструмент, уровень, добыча ----------
const P := {
	"tree_birch":[45,"axe",1,.32,[["i_wood",5,7,1.0],["i_resin",1,1,.3]]],"tree_birch2":[40,"axe",1,.32,[["i_wood",4,6,1.0],["i_resin",1,1,.3]]],"tree_oak":[95,"axe",2,.5,[["i_wood",9,13,1.0],["i_resin",1,2,.5]]],
	"tree_spruce":[70,"axe",1,.4,[["i_wood",7,10,1.0],["i_resin",1,2,.6]]],"tree_spruce2":[50,"axe",1,.35,[["i_wood",5,8,1.0],["i_resin",1,1,.5]]],"tree_pine":[90,"axe",2,.38,[["i_core",3,5,1.0],["i_wood",3,5,1.0],["i_resin",1,2,.5]]],
	"tree_dead":[35,"axe",1,.3,[["i_wood",4,6,1.0]]],"tree_willow":[80,"axe",2,.45,[["i_wood",7,10,1.0],["i_fiber",2,4,1.0]]],"tree_burn":[40,"axe",1,.3,[["i_coal",2,4,1.0],["i_wood",1,3,1.0]]],"tree_burn2":[25,"axe",1,.3,[["i_coal",1,3,1.0]]],
	"tree_snow":[80,"axe",3,.4,[["i_wood",7,10,1.0],["i_core",1,3,.7],["i_resin",1,2,.6]]],"tree_snow2":[60,"axe",3,.35,[["i_wood",5,8,1.0],["i_resin",1,1,.6]]],
	"bush":[8,"any",0,0.0,[["i_fiber",1,3,1.0],["i_feather",1,1,.12]]],"rock1":[50,"pick",1,.75,[["i_stone",5,8,1.0],["i_flint",1,2,.4]]],"rock2":[90,"pick",1,1.3,[["i_stone",9,14,1.0],["i_flint",1,3,.5]]],"rock3":[160,"pick",2,2.3,[["i_stone",18,26,1.0],["i_flint",2,4,.6]]],
	"rock_snow":[100,"pick",2,1.4,[["i_stone",9,14,1.0]]],"rock_ash":[90,"pick",2,1.3,[["i_stone",8,12,1.0],["i_coal",2,4,.8]]],
	"ore_copper":[120,"pick",2,1.05,[["i_copper_ore",6,9,1.0],["i_stone",2,4,1.0]]],"ore_tin":[110,"pick",2,1.05,[["i_tin_ore",5,8,1.0],["i_stone",2,4,1.0]]],"ore_iron":[180,"pick",3,1.05,[["i_iron_ore",6,9,1.0]]],"ore_crystal":[230,"pick",4,1.05,[["i_crystal",3,5,1.0]]],"ore_star":[320,"pick",4,1.05,[["i_star_ore",5,8,1.0]]],
	"ice_spike":[60,"pick",2,.7,[["i_icecore",1,1,.05],["i_stone",1,3,.6]]],"crystal_big":[140,"pick",4,.8,[["i_crystal",1,3,1.0]]],"s_scrap":[60,"any",0,.8,[["i_scrap",3,5,1.0],["i_board",1,1,.2]]],"s_barrel":[25,"any",0,.35,[["i_scrap",1,2,1.0],["i_resin",2,3,.6]]],"reed":[8,"any",0,0.0,[["i_reed",2,4,1.0]]],"stalag":[70,"pick",1,.45,[["i_stone",4,7,1.0],["i_flint",1,2,.5]]],"crystal_small":[60,"pick",3,.3,[["i_crystal",1,2,1.0]]],"bones":[10,"any",0,0.0,[["i_bone",2,3,1.0]]],
}
const TAKE := {"kelp":[["i_kelp",2,3,1.0]],"glowshroom":[["i_mushroom_blue",1,2,1.0],["i_glow",1,1,.12]],"p_branch":[["i_wood",1,2,1.0]],"p_stone":[["i_stone",1,2,1.0]],"p_flint":[["i_flint",1,2,1.0]],"bush_berry":[["i_berry",3,5,1.0]],"bush_snow":[["i_frostberry",2,4,1.0]],"mushroom":[["i_mushroom",1,3,1.0]],"mushroom_blue":[["i_mushroom_blue",1,2,1.0]],"herb":[["i_herb",1,2,1.0]],"reed":[["i_reed",2,3,1.0]],"bones":[["i_bone",1,2,1.0]]}
const TAKE_N := {"kelp":"Водоросли","glowshroom":"Светящиеся грибы","p_branch":"Ветка","p_stone":"Камни","p_flint":"Кремень","bush_berry":"Ягоды","bush_snow":"Морозника","mushroom":"Грибы","mushroom_blue":"Синие грибы","herb":"Тысячелистник","reed":"Тростник","bones":"Кости"}
# ступени: чьё железо против кого
const TIER := {"boar":1,"deer":1,"hare":1,"wolf":1,"husk":1,"bandit":1,"bandit_b":1,"bandit_l":1,"wood":2,"spider":2,"bear":2,"drowned":3,"toad":3,"wisp":3,"hazmat":3,"probe":3,"shard":3,"wolf2":4,"brute":4,"echo":4,"brute2":4,"boss1":1,"boss2":2,"boss3":3,"boss4":3,"boss5":4,"boss6":4}
const TN := ["","камень и кость","бронза","железо","звон-сталь"]
func tier(id: String) -> int:
	var D: Dictionary = I.get(id,{}); if D.has("tier"): return D.tier
	for q in [["star",4],["bell",4],["reson",4],["iron",3],["bronze",2],["core",2],["long",2]]: if id.ends_with(q[0]): return q[1]
	return 1
func mtier(t: String) -> int:
	if t.begins_with("e_"): t = M[t].get("mdl",t)
	return TIER.get(t,1)
static func tmul(df: int) -> float: return 1.15 if df > 0 else [1.0,.65,.45,.30][mini(3,-df)]
# старые постройки мира: [чем ломать, прочность, что внутри]
const DISM := {"s_fence":["pick",60,{"i_scrap":2}],"b_palisade":["axe",60,{"i_wood":3}],"r_house":["axe",420,{"i_wood":14,"i_stone":8}],"r_tent":["axe",50,{"i_hide":2,"i_wood":3,"i_fiber":2}],"r_boat":["axe",160,{"i_wood":9,"i_resin":2}],"b_table":["axe",45,{"i_wood":4}],"b_chair":["axe",30,{"i_wood":2}],"b_banner":["axe",25,{"i_wood":2,"i_fiber":2}],"b_bed":["axe",50,{"i_wood":5,"i_hide":1}],"s_barrel":["pick",40,{"i_scrap":2}],"s_scrap":["pick",50,{"i_scrap":4}],"s_lamp":["pick",70,{"i_scrap":3}],"s_crate":["axe",60,{"i_wood":2,"i_scrap":2}],"chest_old":["axe",60,{"i_wood":4}],"s_module":["pick",420,{"i_scrap":14,"i_board":1}],"s_antenna":["pick",320,{"i_scrap":10,"i_board":1}],"s_tank":["pick",240,{"i_scrap":8,"i_cloth":1}],"rock1":["pick",50,{"i_stone":5}]}
const LOOT := {
	"camp1":[["u_fang",1,1,1.0],["i_hide",4,7,1.0],["i_resin",4,7,.9],["w_arrow_flint",12,20,.9],["i_bandage",2,3,.9]],
	"camp2":[["u_moon",1,1,1.0],["i_bronze",3,5,1.0],["i_core",4,7,.9],["w_arrow_bronze",12,18,.8],["m_heal",1,2,.9]],
	"camp3":[["u_long",1,1,1.0],["i_iron",3,5,1.0],["i_plume",2,3,1.0],["i_stew",1,2,.8],["m_heal",2,3,.9]],
	"camp4":[["u_thorn",1,1,1.0],["i_iron",4,7,1.0],["i_chain",2,3,.9],["m_anti",1,2,.9],["i_can",2,3,.8]],
	"camp5":[["u_butcher",1,1,1.0],["i_iron",5,8,1.0],["i_crystal",2,4,.9],["m_cold",2,3,1.0],["i_fur",2,3,.9]],
	"isle":[["i_pearl",1,2,1.0],["i_kelp",3,6,1.0],["i_can",1,3,.7],["i_iron",3,5,.6],["m_heal",2,3,.8],["i_battery",1,2,.4],["w_arrow_iron",15,25,.6]],
	"fisher":[["i_pearl",1,1,1.0],["i_fish_c",2,3,1.0],["i_kelp",3,5,1.0],["i_fiber",5,8,1.0]],
	"deep_c1":[["i_flint",5,8,1.0],["i_resin",4,8,1.0],["i_tin",1,2,.8],["i_bandage",2,3,1.0],["i_glow",1,1,.6]],
	"deep_c2":[["i_bronze",4,6,1.0],["i_core",5,8,1.0],["m_heal",2,3,1.0],["i_pearl",1,1,.7]],
	"deep_c3":[["i_copper",5,8,1.0],["i_tin",4,6,1.0],["i_coal",10,15,1.0],["i_scrap",2,4,1.0]],
	"deep_c4":[["i_battery",3,5,1.0],["i_board",2,3,1.0],["i_crystal",4,6,1.0],["m_hum",2,3,1.0]],
	"deep_c5":[["i_star",3,5,1.0],["i_star_ore",8,12,1.0],["m_cold",2,4,1.0],["i_icecore",1,1,1.0]],
	"deep_c6":[["i_iron",6,9,1.0],["i_chain",3,4,1.0],["m_anti",2,3,1.0],["i_pearl",1,2,1.0]],
	"start":[["i_meat_c",3,3,1.0],["i_resin",4,4,1.0],["i_flint",3,3,1.0],["i_fiber",4,4,1.0]],
	"meadow":[["i_resin",3,6,.9],["i_flint",3,6,.8],["i_feather",4,8,.8],["i_fiber",3,6,.7],["w_arrow_flint",10,20,.4],["i_hide",2,4,.5],["i_bandage",1,3,.5],["i_jam",1,2,.3]],
	"forest":[["i_coal",4,8,.8],["i_copper",1,3,.6],["i_tin",1,3,.6],["i_core",3,6,.6],["w_arrow_flint",15,25,.5],["i_bandage",2,4,.6],["i_soup",1,2,.4],["m_heal",1,2,.35],["i_pelt",1,3,.4]],
	"swamp":[["i_iron",1,3,.8],["i_bronze",2,4,.7],["i_chain",1,2,.7],["i_glow",1,2,.5],["w_arrow_bronze",15,25,.5],["m_heal",2,3,.6],["m_anti",1,3,.6],["i_stew",1,2,.4]],
	"ash":[["i_scrap",3,6,.9],["i_board",1,2,.55],["i_can",1,3,.8],["i_battery",1,2,.45],["i_cloth",1,3,.6],["m_hum",1,2,.5],["w_arrow_iron",15,25,.5]],
	"snow":[["i_star_ore",3,6,.8],["m_cold",2,3,.8],["i_star",1,2,.4],["m_heal",2,4,.7],["i_battery",1,3,.5],["i_can",2,3,.6],["i_fur",1,2,.4]],
}
const TRAITS := {"wood":["Лесоруб","+30% к рубке и добыче, больше древесины.","w_axe_flint"],"cook":["Повар","Еда действует на 40% дольше и сытнее.","i_meat"],"eng":["Инженер","Удачный опыт иногда не тратит материалы. Постройки крепче.","i_resin"],"scout":["Разведчик","+10% к скорости, шире обзор карты.","w_bow_wood"]}
const POWERS := {1:["Отзвук Рогача","Бег почти не тратит силы, 5 мин",300.0],2:["Отзвук Корневика","Раны затягиваются сами, 4 мин",240.0],3:["Отзвук Звонаря","Урон по вам и друзьям рядом −40%, 3 мин",180.0],4:["Отзвук Добровольца","Удары бьют звуком, 3 мин",180.0],5:["Отзвук Привратника","Холод не берёт, урон +30%, 3 мин",180.0]}
const SK := {"melee":"Ближний бой","bow":"Стрельба","gather":"Добыча","run":"Бег","craft":"Ремесло"}

func nm(id: String) -> String:
	if I.has(id): return I[id].n
	if B.has(id): return B[id].n
	return id
func mob_name(t: String) -> String:
	if t.begins_with("boss"): return story.bosses[t][0]
	if t.begins_with("e_"): return story.elites[t][0]
	return story.mobs.get(t, t)
func roll(tab: Array, mul := 1.0, cut := 1.0) -> Array: # cut < 1: чуть меньше обычного, но верная вещь остаётся верной
	var o := []
	for e in tab:
		if randf() < (e[3] if e[3] >= 1.0 else e[3]*(.5+.5*cut)): 
			var x: float = (randi_range(e[1], e[2]) * mul + randf() * .4 * (mul - 1.0))*cut; var n := int(floorf(x+randf())) if cut < 1.0 else int(round(x))
			if e[3] >= 1.0: n = maxi(n,1)
			if n > 0: o.append([e[0], n])
	return o
# ---------- прочность: d в ячейке, нет d значит целая ----------
func mdur(s) -> int: return int(round(I[s.id].dur*1.15*(1+.25*(s.get("q",1)-1)))) if s and I[s.id].has("dur") and I[s.id].t != "food" else 0
func dur(s) -> int: return mini(int(s.get("d",mdur(s))),mdur(s))
func enc(s) -> int: return int(s.get("q",1))+((int(s.d)+1)*16 if s.has("d") else 0)
func dec(id: String, n: int, q: int) -> Dictionary:
	var e := {"id":id,"n":n,"q":q%16}
	if q >= 16: e["d"] = int(q/16)-1
	return e
func fix_cost(s) -> Dictionary:
	var m := mdur(s); if m <= 0 or dur(s) >= m or not R.has(s.id): return {}
	var c := {}; var k := 1.0-float(dur(s))/m; var first := true
	for i in R[s.id].in:
		if i.begins_with("i_tok"): continue
		var n := int(floor(R[s.id].in[i]*.45*k+(.5 if first else .15))); if first: n = maxi(1,n)
		if n > 0: c[i] = n
		first = false
	return c
const SPLIT := {"a_1":1,"a_2":2,"a_3":3,"a_4":4,"a_5":5}
# ---------- что даёт прокачка: [сейчас, на следующем уровне] ----------
func sk_text(k: String, lv: float) -> Array:
	var f := func(v: float) -> Array:
		match k:
			"melee": return ["Урон в ближнем бою +%.1f%%" % (v*1.2),"Шанс сильного удара %.1f%%" % (6+v*.4)]
			"bow": return ["Урон стрел и бросков +%.1f%%" % (v*1.5),"Рука твёрже: разброс −%d%%" % mini(80,int(v*4))]
			"gather": return ["Рубка и добыча быстрее на %d%%" % int(v*2),"Рыба клюёт чаще на %d%%" % int(v)]
			"run": return ["Бег тратит сил меньше на %.1f%%" % minf(60,v*1.5),"Кувырок дешевле на %.1f%%" % minf(30,v)]
			"craft": return ["Шанс сделать вещь сразу качества 2: %.1f%%" % minf(45,v*2),"Шанс лишней порции: %.1f%%" % minf(45,v*2)]
		return []
	return [f.call(lv),f.call(lv+1)]
const SK_HOW := {"melee":"Растёт, когда попадаешь по врагу или зверю.","bow":"Растёт только за попадания. Дальние и точные дают больше.","gather":"Растёт от удара по дереву, камню и руде, и от рыбалки.","run":"Растёт от пройденного бегом пути и от уворотов кувырком.","craft":"Растёт от создания, починки, улучшения и стройки."}

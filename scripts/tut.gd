class_name Tut extends Control
# Обучение: карточка слева говорит одно дело за раз и сама видит, что оно сделано. Включается в новом мире, повторить можно в паузе.
var game
var ui
var i := 0
var seen := {}
var t := 0.0
var done := 0.0
var p0 := Vector3.INF
var walk := 0.0
const S := [
	["Осмотрись","[WASD] ходить. Мышь показывает, куда смотрит герой.","move"],
	["Беги и уворачивайся","Держи [Shift], чтобы бежать. [Пробел]: кувырок, в нём тебя не ранить.","roll"],
	["Покрути камеру","Держи [Alt] и веди мышью. Колесо приближает.","orbit"],
	["Собери ветки и камни","Подойди к ветке или камню на земле и нажми [E]. Нужно 3 древесины и 2 камня.","pick"],
	["Открой сумку","[Tab] показывает вещи и рецепты.","inv"],
	["Сделай каменный топор","В списке рецептов выбери топор и нажми «Создать».","axe"],
	["Возьми топор в руку","Закрой сумку и нажми цифру, под которой он лежит внизу экрана.","hold"],
	["Свали дерево","Подойди к дереву и держи [ЛКМ]. Набери 14 древесины.","wood"],
	["Разбей камень","Каменный топор берёт и небольшие валуны. Нужно ещё 5 камня.","stone"],
	["Сделай молот","Снова [Tab], рецепт «Молот». Он строит всё.","ham"],
	["Поставь костёр","[B] взять молот, [ПКМ] открыть список, [ЛКМ] поставить.","fire"],
	["Поставь верстак","Выбери верстак. Колесо крутит постройку, [C] переносит уже стоящую, [X] разбирает.","bench"],
	["Поешь","Нажми на еду в сумке правой кнопкой или возьми её в руку и щёлкни. Сытость лечит понемногу.","eat"],
	["Закройся от удара","Держи [ПКМ] с оружием в руке. Блок в последний миг оглушает врага.","block"],
	["Сильный удар","Держи [ЛКМ], пока не блеснёт, и отпусти.","heavy"],
	["Загляни в карту и журнал","[M] карта, [J] журнал: там цель, записи и что просят алтари.","map"],
	["Скажи другу","[G] фразы и метки. Колёсико сразу ставит метку на то, куда смотришь.","soc"]]
func _init(g, u) -> void:
	game = g; ui = u; mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_preset(Control.PRESET_FULL_RECT); i = int(Main.G.get("tut",0))
	if Main.G.get("tutw","") != game.S.get("wid",""): i = 0 if i != -1 else -1; Main.G["tutw"] = game.S.get("wid","") # новый мир: всё с первого шага
	if i == 0 and game.S.t > Game.DAY*.6: i = -1 # старый мир: не мешаем, включить можно в паузе
func on() -> bool: return i >= 0 and i < S.size()
func start() -> void: i = 0; seen = {}; done = 0.0; save()
func stop() -> void: i = -1; save()
func _idx(k: String) -> int:
	for j in S.size(): if S[j][2] == k: return j
	return 0
func save() -> void: Main.G["tut"] = i if i != 0 else 0; Main.save_cfg()
func _ok(k: String) -> bool:
	var me: Player = game.me; var ax: bool = me.eqd("r").get("axe",0) > 0
	match k:
		"move": return walk > 5.0
		"roll": return seen.has("roll")
		"orbit": return seen.has("orbit")
		"pick": return me.count("i_wood") >= 3 and me.count("i_stone") >= 2 or _axe()
		"inv": return ui.wkind == "inv" or _axe()
		"axe": return _axe()
		"hold": return ax
		"wood": return me.count("i_wood") >= 14 or _has("b_campfire")
		"stone": return me.count("i_stone") >= 5 or _has("b_campfire")
		"ham": return me.count("w_hammer") > 0
		"fire": return _has("b_campfire")
		"bench": return _has("b_workbench")
		"eat": return seen.has("eat") or me.foods.size() > 0
		"block": return seen.has("block")
		"heavy": return seen.has("heavy")
		"map": return ui.wkind in ["map","jour"]
		"soc": return ui.soc.on
	return true
func _axe() -> bool:
	for q in game.me.inv: if q and DB.I[q.id].get("axe",0) > 0: return true
	return false
func _has(b: String) -> bool:
	for k in game.S.builds: if game.S.builds[k].t == b: return true
	return false
func _process(d: float) -> void:
	if game.me == null or not on(): visible = false; return
	visible = ui.over.color.a < .3 and game.boss == null and ui.wkind in ["","inv","build","map","jour"]; var me: Player = game.me; t += d
	if p0 != Vector3.INF: walk += minf(1.0,Vector2(me.position.x-p0.x,me.position.z-p0.z).length())
	p0 = me.position
	if me.roll_t > 0: seen["roll"] = 1
	if game.orbit: seen["orbit"] = 1
	if me.block: seen["block"] = 1
	if me.chg >= .95: seen["heavy"] = 1
	if done <= 0: # шаг не просит того, чего у героя ещё нет
		var k: String = S[i][2]
		if k == "axe" and not _axe() and (me.count("i_wood") < 3 or me.count("i_stone") < 2) and t > 1.5: i = _idx("pick"); t = 0
		elif k in ["hold","wood","stone"] and not _axe(): i = _idx("axe") if ui.wkind == "inv" else _idx("inv"); t = 0
		elif k in ["fire","bench"] and me.count("w_hammer") < 1: i = _idx("ham"); t = 0
	if done > 0:
		done -= d
		if done <= 0:
			i += 1; t = 0; while on() and i > 2 and _ok(S[i][2]) and not S[i][2] in ["map","soc"]: i += 1
			if not on(): i = S.size(); ui.toast("Обучение пройдено. Дальше остров сам всё покажет.","quest")
			save()
	elif visible and t > .6 and _ok(S[i][2]): done = 1.1; Snd.play("learn",null,-9)
	queue_redraw()
func _draw() -> void:
	if not on(): return
	var q: Array = S[i]; var a := minf(1.0,t*2.5)*(1.0 if done <= 0 else minf(1.0,done*3)); var o := Vector2(26,118-10*(1-a)); var W := 372.0; if ui.win: o = Vector2(26,8)
	var L := _wrap(q[1],W-34,17); var H := 62.0+L.size()*23
	draw_style_box(Th.box(Color(.05,.05,.055,.88*a),Color(Th.GRN if done > 0 else Th.GOLD,.6*a),7,0,1),Rect2(o,Vector2(W,H))); draw_string(Th.head,o+Vector2(17,32),("✓ " if done > 0 else "")+q[0],HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color(Th.GRN if done > 0 else Th.GOLD,a)); draw_string(Th.body,o+Vector2(W-75,30),"%d / %d" % [i+1,S.size()],HORIZONTAL_ALIGNMENT_RIGHT,58,14,Color(Th.DIM,a))
	for j in L.size():
		var x := o.x+17; for w in L[j]:
			var key: bool = w.begins_with("["); draw_string(Th.body,Vector2(x,o.y+58+j*23),w,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color(Th.GOLD if key else Th.TXT,a)); x += Th.body.get_string_size(w+" ",HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	draw_rect(Rect2(o+Vector2(17,H-7),Vector2(W-34,2)),Color(1,1,1,.10*a)); draw_rect(Rect2(o+Vector2(17,H-7),Vector2((W-34)*(i+(1.0 if done > 0 else 0.0))/S.size(),2)),Color(Th.GOLD,.8*a))
func _wrap(s: String, w: float, z: int) -> Array:
	var o := [[]]; var x := 0.0
	for q in s.split(" "):
		var k: float = Th.body.get_string_size(q+" ",HORIZONTAL_ALIGNMENT_LEFT,-1,z).x
		if x+k > w: o.append([]); x = 0
		o[-1].append(q); x += k
	return o

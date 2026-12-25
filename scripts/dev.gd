class_name Dev extends Control
# Режим разработчика. Только у хозяина мира и только с кодовым словом: гостям команды не доступны, сервер их и не слушает
const HASH := "1a5c27eae7dd34c0c2b488f8db8751ad90433bfa7434f0ee7994dad5800ae38c"
var game; var ui; var open_ := false
var fly := false; var god := false; var free := false; var ghost := false; var still := false; var stam := false; var sp := 1.0; var alt := 0.0
var lab: Label
func _init(g, u) -> void:
	game = g; ui = u; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; open_ = FileAccess.file_exists("user://dev.key") and FileAccess.get_file_as_string("user://dev.key") == _pc()
	lab = Th.lab("",16,Color("ffb45a")); lab.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); lab.grow_horizontal = Control.GROW_DIRECTION_BOTH; lab.offset_top = 8; add_child(lab)
static func sum(s: String) -> String:
	var b := s.to_utf8_buffer(); var c := HashingContext.new()
	for i in 20000: c.start(HashingContext.HASH_SHA256); c.update(b); b = c.finish()
	return b.hex_encode()
static func _pc() -> String: return (HASH+OS.get_unique_id()).sha256_text()
func ok() -> bool: return open_ and Net.is_host()
func key(k: int, ctrl: bool, shift: bool) -> bool:
	if not Net.is_host(): return false
	if k == KEY_D and ctrl and shift:
		if ui.wkind == "dev" and ui.win: ui.close()
		elif open_: panel()
		else: ask()
		return true
	if ok() and k == KEY_F2: _fly(not fly); return true
	if ok() and k == KEY_F3: god = not god; game.god = god; say(); return true
	if ok() and k == KEY_F4: stam = not stam; say(); return true
	return false
func _fly(v: bool) -> void: fly = v; alt = maxf(1.2,game.me.position.y-game.gy(game.me.position.x,game.me.position.z)) if v else 0.0; say()
func say() -> void:
	var a := []; for q in [[fly,"полёт (F2, выше Пробел, ниже Ctrl)"],[god,"бессмертие (F3)"],[stam,"силы не кончаются"],[free,"всё бесплатно"],[ghost,"враги не видят"],[still,"время стоит"],[sp > 1.0,"скорость ×%d" % int(sp)]]: if q[0]: a.append(q[1])
	lab.text = "DEV: "+", ".join(a) if a.size() else ""
func ask() -> void:
	var v: VBoxContainer = ui._win("dev","Кодовое слово",Vector2(420,170)); var n := LineEdit.new(); n.secret = true; n.placeholder_text = "слово-слово-число"; v.add_child(n); n.grab_focus.call_deferred(); var l := Th.lab("",16,Th.DIM); v.add_child(l)
	n.text_submitted.connect(func(t: String):
		if sum("tish:"+t.strip_edges().to_lower()) == HASH: open_ = true; var f := FileAccess.open("user://dev.key",FileAccess.WRITE); f.store_string(_pc()); f.close(); panel()
		else: l.text = "Не то слово."; n.clear())
func _row(v: Control, t: String) -> HFlowContainer:
	v.add_child(Th.lab(t,17,Th.GOLD)); var h := HFlowContainer.new(); h.custom_minimum_size.x = 860; v.add_child(h); return h
func _tog(h: Control, t: String, on: bool, f: Callable) -> void:
	var b := Button.new(); b.text = t; b.toggle_mode = true; b.set_pressed_no_signal(on); b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size",16); b.toggled.connect(func(x): f.call(x); say()); h.add_child(b)
func panel() -> void:
	var v0: VBoxContainer = ui._win("dev","Режим разработчика",Vector2(920,720)); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(900,640); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v0.add_child(sc); var v := VBoxContainer.new(); v.add_theme_constant_override("separation",7); sc.add_child(v)
	var h := _row(v,"Герой")
	_tog(h,"Полёт [F2]",fly,func(x): _fly(x)); _tog(h,"Бессмертие [F3]",god,func(x): god = x; game.god = x); _tog(h,"Бесконечная выносливость [F4]",stam,func(x): stam = x); _tog(h,"Крафт и стройка бесплатно",free,func(x): free = x); _tog(h,"Враги не видят",ghost,func(x): ghost = x)
	for k in [1,2,4]: h.add_child(Th.btn("Скорость ×%d" % k,func(): sp = float(k); say(),16))
	h.add_child(Th.btn("Вылечить",func(): game.me.hp = game.me.max_hp(); game.me.sta = game.me.max_sta(); game.me.flask = game.me.flask_max(); game.me.cold = 0; game.me.hum = 0; game.me.burn = 0,16)); h.add_child(Th.btn("Изучить все рецепты",func(): _learn(),16)); h.add_child(Th.btn("Открыть всю карту",func(): game.explored.fill(Color.WHITE); ui.toast("Карта открыта."),16)); h.add_child(Th.btn("Очистить сумку",func(): for i in range(8,32): game.me.inv[i] = null; ui.dirty = true,16))
	h = _row(v,"Время и погода"); for q in [["Утро",.27],["Полдень",.5],["Вечер",.74],["Ночь",.95]]: h.add_child(Th.btn(q[0],func(): _time(q[1]),16))
	h.add_child(Th.btn("+1 день",func(): game.S.t += Game.DAY; Net.all("time",[game.S.t]),16)); _tog(h,"Остановить время",still,func(x): still = x)
	for q in [["Ясно","clear",.0],["Пасмурно","cloud",.6],["Дождь","rain",.8],["Гроза","storm",1.0],["Туман","fog",.7]]: h.add_child(Th.btn(q[0],func(): Net.all("weather",[q[1],q[2]]); game.env.tick(0.0,true); game.S.wt = game.S.t+Game.DAY*.4; game.S.plan = [],16))
	h.add_child(Th.btn("Замер кадров (12 секунд, не двигайся)",func(): ui.close(); var b := Bench.new(game,ui); game.add_child(b); b.run(),16)); h = _row(v,"Полные наборы"); for i in range(1,6): h.add_child(Th.btn("Ступень %d" % i,func(): _kit(i),16))
	h = _row(v,"Любая вещь: клик даёт одну, Shift+клик десять"); var f := LineEdit.new(); f.placeholder_text = "найти…"; f.custom_minimum_size.x = 260; h.add_child(f); var g := GridContainer.new(); g.columns = 15; v.add_child(g); var A := []
	for id in DB.I:
		var s := Slot.new(54); s.icon_id = id; s.kind = "ex"; s.tip = ui.tip; g.add_child(s); A.append([s,(id+" "+DB.nm(id)).to_lower()]); s.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _give(id,10 if e.shift_pressed else 1))
	f.text_changed.connect(func(t: String): for a in A: a[0].visible = t == "" or t.to_lower() in a[1])
	h = _row(v,"Существа рядом (появятся в 8 шагах)")
	for t in DB.MOB_IDS: if not t.begins_with("boss") and not t.begins_with("e_"): h.add_child(Th.btn(DB.mob_name(t),func(): _spawn(t),14))
	h.add_child(Th.btn("Убрать всех вокруг",func(): for k in game.mobs.keys(): if game.mobs[k].position.distance_to(game.me.position) < 60: Net.all("mdie",[k,0]),14)); h.add_child(Th.btn("Набег сейчас",func(): _raid(8.0),14)); h.add_child(Th.btn("Набег с предупреждением",func(): _raid(180.0),14))
	h = _row(v,"Быстро попасть"); h.add_child(Th.btn("Лагерь на берегу",func(): tp(0,800),15)); h.add_child(Th.btn("Свои постройки",func(): if game.S.builds.size(): var b = game.S.builds.values()[0]; tp(b.x+2,b.z+2),15))
	for q in [["Изба","q_house"],["Башня","q_tower"],["Мельница","q_mill"],["Часовня","q_chapel"],["Амбар","q_barn"],["Акведук","q_aqua"],["Хижина на сваях","q_stilt"],["Лаборатория","q_lab"],["Теплица","q_dome"],["Каменный ход","q_tomb"],["Сгоревшая изба","q_burnt"]]: h.add_child(Th.btn(q[0],func(): _ruin(q[1]),15))
	h.add_child(Th.lab("Ещё: открой карту [M] и нажми Ctrl+клик, перенесёт в эту точку.",15,Th.DIM))
	var hid := Th.btn("Показать сюжет: боссы, места, шаги (спойлеры!)",func(): pass,15); v.add_child(hid); hid.pressed.connect(func(): hid.queue_free(); _story(v))
func _story(v: Control) -> void:
	var h := _row(v,"Боссы и вожаки"); for t in DB.MOB_IDS: if t.begins_with("boss") or t.begins_with("e_"): h.add_child(Th.btn(DB.mob_name(t),func(): _spawn(t),14))
	h = _row(v,"Места"); for k in game.world.info.poi: h.add_child(Th.btn(str(DB.story.places.get(k,k)),func(): var p = game.world.info.poi[k]; tp(p.x+4,p.z+p.r*.7),14))
	for k in game.world.info.caves: h.add_child(Th.btn(str(DB.story.caves.get(k,k)),func(): var a = game.world.info.caves[k].at; tp(a[0],a[1]+2),14))
	h = _row(v,"Сюжет сейчас: шаг %d" % game.S.stage); h.add_child(Th.btn("Следующий шаг",func(): game._stage(int(game.S.stage)+1); ui.close(),14))
func _learn() -> void:
	for k in DB.R: game.S.recipes[k] = 1
	for k in DB.B: game.S.kb[k] = 1
	for k in DB.I: game.S.seen[k] = 1
	game.S.flags["bench"] = 1; ui.dirty = true; ui.toast("Все рецепты и постройки открыты.")
func _give(id: String, n: int) -> void: var l: int = game.me.add(id,n); if l > 0: ui.toast("Сумка полна.")
func _kit(k: int) -> void:
	var T: Array = [["w_spear_flint","w_axe_stone","w_pick_stone","w_shield_wood","w_bow_wood"],["w_sword_bronze","w_spear_bronze","w_axe_bronze","w_pick_bronze","w_gsw_bronze","w_shield_wood","w_bow_core"],["w_sword_iron","w_spear_iron","w_axe_iron","w_pick_iron","w_gsw_iron","w_gax_iron","w_xbow_iron","w_shield_iron"],["w_sword_star","w_axe_iron","w_xbow_star","w_bow_star","w_shield_iron"],["w_sword_star","w_bow_star","w_gsw_star","w_mace_bell","w_shield_iron"]][k-1]
	for p in "hbl": T.append("%s_%d" % [p,k])
	for id in T: if DB.I.has(id): _give(id,1)
	for q in [["w_hammer",1],["w_shovel",1],["w_torch",1],["i_meat_c",10],["i_bandage",10],["w_arrow_iron",40]]: if DB.I.has(q[0]): _give(q[0],q[1])
func _time(f: float) -> void: game.S.t = (floorf(game.S.t/Game.DAY)+(1.0 if fposmod(game.S.t/Game.DAY,1.0) > f else 0.0)+f)*Game.DAY; Net.all("time",[game.S.t])
func _spawn(t: String) -> void: var a: float = game.me.yaw; var p: Vector3 = game.me.position+Vector3(sin(a),0,cos(a))*8; var m = game.spawn(t,p); m.enr = 0.0; if m.def.has("boss"): Net.all("boss",[m.id,t])
func _raid(w: float) -> void:
	var L: Array = game.raid.bases(); if L.is_empty(): ui.toast("Сначала нужен лагерь с сундуком и постройками."); return
	game.raid.start(L[0],w); ui.close()
func _ruin(m: String) -> void:
	var b := 1e9; var at: Array = []; var far: Array = []
	for s in game.world.statics: if s[0] == m: var d := Vector2(s[1]-game.me.position.x,s[2]-game.me.position.z).length(); if d < b and d > 25: b = d; at = s
	if at.size(): tp(at[1]+sin(at[3])*9,at[2]+cos(at[3])*9)
func tp(x: float, z: float) -> void:
	if ui.win: ui.close()
	var me = game.me; if me.seat != 0: me._unseat()
	me.position = Vector3(x,game.gy(x,z)+alt,z); me.vel = Vector3.ZERO; me.spawn = me.spawn; game.cam_snap(); for i in 12: game.world.update_view(me.position)

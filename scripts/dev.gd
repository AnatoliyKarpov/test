class_name Dev extends Control
# Режим разработчика. Включает только хозяин мира своим кодовым словом. Пока он включён, команды работают и у друзей в этом мире;
# выключил — пропали у всех. Окно стоит у края экрана, сворачивается и не мешает играть
const HASH := "1a5c27eae7dd34c0c2b488f8db8751ad90433bfa7434f0ee7994dad5800ae38c"
var game; var ui; var open_ := false
var on := false # включён сейчас в этом мире (у гостя: разрешил хозяин)
var fly := false; var god := false; var free := false; var ghost := false; var still := false; var stam := false; var sp := 1.0; var alt := 0.0
var gh := {} # хозяин помнит, кого не видят враги
var lab: Label; var box: PanelContainer; var body: Control; var sc: ScrollContainer; var min_ := false; var fold := {}; var find: LineEdit; var pin: Button
func _init(g, u) -> void:
	game = g; ui = u; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; open_ = FileAccess.file_exists("user://dev.key") and FileAccess.get_file_as_string("user://dev.key") == _pc()
	lab = Th.lab("",15,Color("ffb45a")); lab.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); lab.grow_horizontal = Control.GROW_DIRECTION_BOTH; lab.offset_top = 8; add_child(lab)
static func sum(s: String) -> String:
	var b := s.to_utf8_buffer(); var c := HashingContext.new()
	for i in 20000: c.start(HashingContext.HASH_SHA256); c.update(b); b = c.finish()
	return b.hex_encode()
static func _pc() -> String: return (HASH+OS.get_unique_id()).sha256_text()
func ok() -> bool: return on and (open_ or not Net.is_host())
func over() -> bool: return box != null and box.visible and box.get_global_rect().has_point(box.get_global_mouse_position())
func typing() -> bool: return find != null and is_instance_valid(find) and find.has_focus()
func key(k: int, ctrl: bool, shift: bool) -> bool:
	if typing() and k == KEY_ESCAPE: find.release_focus(); return true
	if k == KEY_D and ctrl and shift:
		if not Net.is_host() and not on: return false
		if Net.is_host() and not open_: ask(); return true
		if not on: turn(true)
		elif box and box.visible: box.visible = false; _free_focus()
		else: panel()
		return true
	if not ok(): return false
	if k == KEY_F2: _fly(not fly); _sync(); return true
	if k == KEY_F3: god = not god; game.god = god; say(); _sync(); return true
	if k == KEY_F4: stam = not stam; say(); _sync(); return true
	return false
func _free_focus() -> void: if typing(): find.release_focus()
func turn(v: bool) -> void: Net.all("dev",[v]) # только хозяин
func on_dev(v: bool) -> void: # всем: хозяин включил или выключил
	on = v
	if v:
		if Net.is_host(): panel()
		else: ui.toast("Хозяин включил режим разработчика. Окно: Ctrl+Shift+D")
	else:
		fly = false; god = false; free = false; ghost = false; stam = false; sp = 1.0; still = false; gh.clear(); game.god = false; if box: box.visible = false; _free_focus()
		if not Net.is_host(): ui.toast("Режим разработчика выключен.")
	say()
func do(c: String, a := []) -> void: if ok(): Net.ask("devdo",[c]+a) # всё, что меняет мир, делает хозяин
func on_do(a: Array, from: int) -> void: # хозяин
	if not on or not game.players.has(from): return
	var P = game.players[from]
	match String(a[0]):
		"ghost":
			if a[1]: gh[from] = 1
			else: gh.erase(from)
		"still": still = a[1]
		"time": var f: float = a[1]; game.S.t = game.S.t+Game.DAY if f < 0 else (floorf(game.S.t/Game.DAY)+(1.0 if fposmod(game.S.t/Game.DAY,1.0) > f else 0.0)+f)*Game.DAY; Net.all("time",[game.S.t])
		"weather": Net.all("weather",[a[1],a[2]]); game.env.tick(0.0,true); game.S.wt = game.S.t+Game.DAY*.4; game.S.plan = []
		"learn": Net.all("devlearn")
		"spawn": var p := Vector3(a[2],0,a[3]); var m = game.spawn(a[1],p); m.enr = 0.0; if m.def.has("boss"): Net.all("boss",[m.id,a[1]])
		"clear": for k in game.mobs.keys(): if game.mobs[k].position.distance_to(P.position) < 60: Net.all("mdie",[k,0])
		"raid":
			var L: Array = game.raid.bases(); if L.is_empty(): Net.to(from,"toast",["Сначала нужен лагерь с сундуком и постройками."]); return
			game.raid.start(L[0],a[1])
		"stage": game._stage(int(game.S.stage)+1)
func on_learn() -> void:
	for k in DB.R: game.S.recipes[k] = 1
	for k in DB.B: game.S.kb[k] = 1
	for k in DB.I: game.S.seen[k] = 1
	game.S.flags["bench"] = 1; ui.dirty = true; ui.toast("Все рецепты и постройки открыты.")
func _fly(v: bool) -> void: fly = v; alt = maxf(1.2,game.me.position.y-game.gy(game.me.position.x,game.me.position.z)) if v else 0.0; say()
func say() -> void:
	var a := []; for q in [[fly,"полёт (F2, выше Пробел, ниже Ctrl)"],[god,"бессмертие (F3)"],[stam,"силы не кончаются"],[free,"всё бесплатно"],[ghost,"враги не видят"],[still,"время стоит"],[sp > 1.0,"скорость ×%d" % int(sp)]]: if q[0]: a.append(q[1])
	lab.text = "DEV: "+", ".join(a) if a.size() else ""
func ask() -> void:
	var v: VBoxContainer = ui._win("dev","Кодовое слово",Vector2(420,170)); var n := LineEdit.new(); n.secret = true; n.placeholder_text = "слово-слово-число"; v.add_child(n); n.grab_focus.call_deferred(); var l := Th.lab("",16,Th.DIM); v.add_child(l)
	n.text_submitted.connect(func(t: String):
		if sum("tish:"+t.strip_edges().to_lower()) == HASH: open_ = true; var f := FileAccess.open("user://dev.key",FileAccess.WRITE); f.store_string(_pc()); f.close(); ui.close(); turn(true)
		else: l.text = "Не то слово."; n.clear())

# ---------- окно у края ----------
var togs := []
func _sync() -> void: for q in togs: if is_instance_valid(q[0]): q[0].set_pressed_no_signal(q[1].call())
func _sec(v: Control, t: String, open: bool, fill: Callable) -> void: # раздел: заголовок складывает и раскрывает
	if not fold.has(t): fold[t] = open
	var h := Button.new(); h.alignment = HORIZONTAL_ALIGNMENT_LEFT; h.focus_mode = Control.FOCUS_NONE; h.add_theme_font_size_override("font_size",15); h.add_theme_color_override("font_color",Th.GOLD); h.flat = true; v.add_child(h)
	var c := VBoxContainer.new(); c.add_theme_constant_override("separation",5); v.add_child(c); var st := {"made":false}
	var upd := func():
		h.text = ("▾  " if fold[t] else "▸  ")+t; c.visible = fold[t]
		if fold[t] and not st.made: st.made = true; fill.call(c)
	h.pressed.connect(func(): fold[t] = not fold[t]; upd.call()); upd.call()
func _flow(c: Control) -> HFlowContainer: var h := HFlowContainer.new(); h.add_theme_constant_override("h_separation",5); h.add_theme_constant_override("v_separation",5); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.add_child(h); return h
func _b(h: Control, t: String, f: Callable) -> void: var b := Th.btn(t,f,14); b.focus_mode = Control.FOCUS_NONE; h.add_child(b)
func _tog(h: Control, t: String, get_: Callable, f: Callable) -> void:
	var b := Button.new(); b.text = t; b.toggle_mode = true; b.set_pressed_no_signal(get_.call()); b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size",14); b.toggled.connect(func(x): f.call(x); say()); h.add_child(b); togs.append([b,get_])
func panel() -> void:
	if box: box.visible = true; _size(); _sync(); return
	box = PanelContainer.new(); box.mouse_filter = Control.MOUSE_FILTER_STOP; box.add_theme_stylebox_override("panel",Th.box(Color(.055,.052,.05,.90),Color(1,.70,.35,.45),8,8)); add_child(box)
	box.set_anchors_preset(Control.PRESET_RIGHT_WIDE); box.offset_right = -10; box.offset_left = -10-W; box.offset_top = 250; box.offset_bottom = -14
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation",6); box.add_child(v); var t := HBoxContainer.new(); v.add_child(t)
	var nm := Th.lab("Дев-режим",17,Color("ffb45a")); nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.add_child(nm)
	if Net.is_host(): _b(t,"Выключить у всех",func(): turn(false))
	pin = Th.btn("—",func(): min_ = not min_; _size(),15); pin.focus_mode = Control.FOCUS_NONE; pin.custom_minimum_size.x = 34; pin.tooltip_text = "Свернуть / развернуть"; t.add_child(pin)
	sc = ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sc); body = VBoxContainer.new(); body.add_theme_constant_override("separation",4); body.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(body)
	_sec(body,"Герой",true,func(c):
		var h := _flow(c); _tog(h,"Полёт [F2]",func(): return fly,func(x): _fly(x)); _tog(h,"Бессмертие [F3]",func(): return god,_god); _tog(h,"Силы без конца [F4]",func(): return stam,func(x): stam = x)
		_tog(h,"Крафт бесплатно",func(): return free,func(x): free = x); _tog(h,"Враги не видят",func(): return ghost,_ghost)
		h = _flow(c); for k in [1,2,4]: _b(h,"Скорость ×%d" % k,func(): _sp(k))
		_b(h,"Вылечить",_heal); _b(h,"Все рецепты",func(): do("learn")); _b(h,"Вся карта",_map); _b(h,"Очистить сумку",_clr))
	_sec(body,"Время и погода",true,func(c):
		var h := _flow(c); for q in [["Утро",.27],["Полдень",.5],["Вечер",.74],["Ночь",.95],["+1 день",-1.0]]: _b(h,q[0],func(): do("time",[q[1]]))
		_tog(h,"Время стоит",func(): return still,_still)
		h = _flow(c); for q in [["Ясно","clear",.0],["Пасмурно","cloud",.6],["Дождь","rain",.8],["Гроза","storm",1.0],["Туман","fog",.7]]: _b(h,q[0],func(): do("weather",[q[1],q[2]])))
	_sec(body,"Полные наборы",false,func(c): var h := _flow(c); for i in range(1,6): _b(h,"Ступень %d" % i,func(): _kit(i)))
	_sec(body,"Любая вещь",false,_items)
	_sec(body,"Существа и набеги",false,func(c):
		var h := _flow(c); _b(h,"Убрать всех вокруг",func(): do("clear")); _b(h,"Набег сейчас",func(): do("raid",[8.0])); _b(h,"Набег с предупреждением",func(): do("raid",[180.0])); h = _flow(c)
		for t2 in DB.MOB_IDS: if not t2.begins_with("boss") and not t2.begins_with("e_"): _b(h,DB.mob_name(t2),func(): _spawn(t2)))
	_sec(body,"Быстро попасть",false,func(c):
		var h := _flow(c); _b(h,"Лагерь на берегу",func(): tp(0,800)); _b(h,"Свои постройки",_base)
		for k in game.players: if game.players[k] != game.me: _b(h,"К другу: "+str(game.players[k].info.get("name","друг")),func(): _friend(k))
		for q in [["Изба","q_house"],["Башня","q_tower"],["Мельница","q_mill"],["Часовня","q_chapel"],["Амбар","q_barn"],["Акведук","q_aqua"],["Хижина на сваях","q_stilt"],["Лаборатория","q_lab"],["Теплица","q_dome"],["Каменный ход","q_tomb"],["Сгоревшая изба","q_burnt"]]: _b(h,q[0],func(): _ruin(q[1]))
		c.add_child(Th.lab("Ещё: карта [M], затем Ctrl+клик.",13,Th.DIM)))
	_sec(body,"Замер кадров",false,func(c): var h := _flow(c); _b(h,"Начать, 12 секунд не двигайся",_bench))
	_sec(body,"Сюжет, боссы, места (спойлеры!)",false,_story)
	_size()
const W := 372.0
func _size() -> void:
	sc.visible = not min_; pin.text = "+" if min_ else "—"; box.offset_left = -10-(W if not min_ else 250.0)
	if min_: box.anchor_bottom = 0.0; box.offset_bottom = 250+44; _free_focus()
	else: box.anchor_bottom = 1.0; box.offset_bottom = -14
func _items(c: Control) -> void:
	find = LineEdit.new(); find.placeholder_text = "найти… (Esc: вернуться в игру)"; find.add_theme_font_size_override("font_size",14); c.add_child(find); c.add_child(Th.lab("Клик даёт одну, Shift+клик десять.",13,Th.DIM)); var g := GridContainer.new(); g.columns = 7; g.add_theme_constant_override("h_separation",3); g.add_theme_constant_override("v_separation",3); c.add_child(g); var A := []
	for id in DB.I:
		var s := Slot.new(46); s.icon_id = id; s.kind = "ex"; s.tip = ui.tip; g.add_child(s); A.append([s,(id+" "+DB.nm(id)).to_lower()]); s.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: _give(id,10 if e.shift_pressed else 1))
	find.text_changed.connect(func(t: String): for a in A: a[0].visible = t == "" or t.to_lower() in a[1])
	find.text_submitted.connect(func(_t): find.release_focus())
func _story(c: Control) -> void:
	var h := _flow(c); for t in DB.MOB_IDS: if t.begins_with("boss") or t.begins_with("e_"): _b(h,DB.mob_name(t),func(): _spawn(t))
	c.add_child(Th.lab("Места",14,Th.GOLD)); h = _flow(c); for k in game.world.info.poi: _b(h,str(DB.story.places.get(k,k)),func(): _poi(k))
	for k in game.world.info.caves: _b(h,str(DB.story.caves.get(k,k)),func(): _cave(k))
	h = _flow(c); _b(h,"Следующий шаг сюжета",func(): do("stage"))
func _god(x: bool) -> void: god = x; game.god = x
func _ghost(x: bool) -> void: ghost = x; do("ghost",[x])
func _still(x: bool) -> void: still = x; do("still",[x])
func _sp(k: int) -> void: sp = float(k); say()
func _heal() -> void: var m = game.me; m.hp = m.max_hp(); m.sta = m.max_sta(); m.flask = m.flask_max(); m.cold = 0; m.hum = 0; m.burn = 0
func _map() -> void: game.explored.fill(Color.WHITE); ui.toast("Карта открыта.")
func _clr() -> void:
	for i in range(8,32): game.me.inv[i] = null
	ui.dirty = true
func _bench() -> void: box.visible = false; var b := Bench.new(game,ui); game.add_child(b); b.run()
func _base() -> void: if game.S.builds.size(): var b = game.S.builds.values()[0]; tp(b.x+2,b.z+2)
func _friend(k: int) -> void: if game.players.has(k): var p = game.players[k].position; tp(p.x+1.5,p.z)
func _poi(k: String) -> void: var p = game.world.info.poi[k]; tp(p.x+4,p.z+p.r*.7)
func _cave(k: String) -> void: var a = game.world.info.caves[k].at; tp(a[0],a[1]+2)
func _give(id: String, n: int) -> void: var l: int = game.me.add(id,n); if l > 0: ui.toast("Сумка полна.")
func _kit(k: int) -> void:
	var T: Array = [["w_spear_flint","w_axe_stone","w_pick_stone","w_shield_wood","w_bow_wood"],["w_sword_bronze","w_spear_bronze","w_axe_bronze","w_pick_bronze","w_gsw_bronze","w_shield_wood","w_bow_core"],["w_sword_iron","w_spear_iron","w_axe_iron","w_pick_iron","w_gsw_iron","w_gax_iron","w_xbow_iron","w_shield_iron"],["w_sword_star","w_axe_iron","w_xbow_star","w_bow_star","w_shield_iron"],["w_sword_star","w_bow_star","w_gsw_star","w_mace_bell","w_shield_iron"]][k-1]
	for p in "hbl": T.append("%s_%d" % [p,k])
	for id in T: if DB.I.has(id): _give(id,1)
	for q in [["w_hammer",1],["w_shovel",1],["w_torch",1],["i_meat_c",10],["i_bandage",10],["w_arrow_iron",40]]: if DB.I.has(q[0]): _give(q[0],q[1])
func _spawn(t: String) -> void: var a: float = game.me.yaw; var p: Vector3 = game.me.position+Vector3(sin(a),0,cos(a))*8; do("spawn",[t,p.x,p.z])
func _ruin(m: String) -> void:
	var b := 1e9; var at: Array = []; var far: Array = []
	for s in game.world.statics: if s[0] == m: var d := Vector2(s[1]-game.me.position.x,s[2]-game.me.position.z).length(); if d < b and d > 25: b = d; at = s
	if at.size(): tp(at[1]+sin(at[3])*9,at[2]+cos(at[3])*9)
func tp(x: float, z: float) -> void:
	if ui.win: ui.close()
	var me = game.me; if me.seat != 0: me._unseat()
	me.position = Vector3(x,game.gy(x,z)+alt,z); me.vel = Vector3.ZERO; me.spawn = me.spawn; game.cam_snap(); for i in 12: game.world.update_view(me.position)

class_name UI extends CanvasLayer
var game
var dirty := true
var hurt := 0.0
var root: Control
var hot: Array[Slot] = []
var hud: Control
var win: Control
var wkind := ""
var toasts: VBoxContainer
var itms: VBoxContainer
var sub: PanelContainer
var subl: Label
var subn: Label
var prompt: Label
var qbox: VBoxContainer
var bossb: Control
var ban: VBoxContainer
var chatb: VBoxContainer
var chate: LineEdit
var stap := 0.0
var drag := {}            # {src,i,n}: предмет остаётся в ячейке, пока его не положат
var carry := false
var dpos := Vector2.ZERO
var want := -1
var eqs: Array[Slot] = []
var stf := ""
var cat := "all"
var find := ""
var only := false
var prev: Player
var craft_t := 0.0
var invs: Array[Slot] = []
var boxs: Array[Slot] = []
var bkey := ""
var tab := 0
var exp_ids: Array = []
var exp_msg := ""
var exp_c := ""
var rsel := ""
var body_: Control
var heldn: Slot
var mini: Control
var over: ColorRect
var tmap: Texture2D
var exptex: ImageTexture
var foc := Vector2.ZERO
var mz := 1.0
var tab_note := ""
var buildp: PanelContainer
var bflash := 0.0
var statt := 0.0
var hudt := 0.0
var itw: Tween

func setup() -> void:
	layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.theme = Th.make(); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root); tmap = load("res://data/map.png")
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hud); hud.draw.connect(_draw_hud)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation",5); hb.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); hb.grow_horizontal = Control.GROW_DIRECTION_BOTH; hb.grow_vertical = Control.GROW_DIRECTION_BEGIN; hb.position.y -= 18; hb.offset_bottom = -18; hud.add_child(hb)
	for i in 8: var s := Slot.new(58); s.key = str(i+1); s.kind = "inv"; s.idx = i; s.tip = tip; s.cb = _hot_ev; hb.add_child(s); hot.append(s)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt = Th.lab("",20); prompt.add_theme_color_override("font_outline_color",Color(0,0,0,.85)); prompt.add_theme_constant_override("outline_size",7); prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER); prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH; prompt.offset_top = 96; hud.add_child(prompt)
	sub = PanelContainer.new(); sub.add_theme_stylebox_override("panel",Th.box(Color(.04,.045,.05,.82),Color(.35,.3,.22,.7),6,14)); sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); sub.grow_horizontal = Control.GROW_DIRECTION_BOTH; sub.grow_vertical = Control.GROW_DIRECTION_BEGIN; sub.offset_bottom = -100; var sv := VBoxContainer.new(); sub.add_child(sv); subn = Th.lab("",15,Th.GOLD); sv.add_child(subn); subl = Th.lab("",21); subl.custom_minimum_size.x = 760; subl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; subl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sv.add_child(subl); subn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sub.visible = false; root.add_child(sub); sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Snd.said.connect(_said); Snd.quiet.connect(_quiet)
	toasts = VBoxContainer.new(); toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH; toasts.offset_top = 150; toasts.alignment = BoxContainer.ALIGNMENT_CENTER; toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(toasts)
	itms = VBoxContainer.new(); itms.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); itms.grow_horizontal = Control.GROW_DIRECTION_BEGIN; itms.grow_vertical = Control.GROW_DIRECTION_BEGIN; itms.offset_right = -24; itms.offset_bottom = -110; itms.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(itms)
	qbox = VBoxContainer.new(); qbox.position = Vector2(26,24); qbox.custom_minimum_size.x = 340; qbox.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(qbox)
	ban = VBoxContainer.new(); ban.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); ban.grow_horizontal = Control.GROW_DIRECTION_BOTH; ban.offset_top = 210; ban.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(ban)
	chatb = VBoxContainer.new(); chatb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); chatb.grow_vertical = Control.GROW_DIRECTION_BEGIN; chatb.offset_left = 26; chatb.offset_bottom = -170; chatb.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(chatb)
	chate = LineEdit.new(); chate.custom_minimum_size.x = 380; chate.placeholder_text = "Сообщение…"; chate.visible = false; chate.gui_input.connect(func(e): if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE: chate.visible = false; chate.release_focus(); chate.accept_event()); chate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); chate.offset_left = 26; chate.offset_top = -166; chate.offset_bottom = -128; hud.add_child(chate); chate.text_submitted.connect(func(t): chate.visible = false; chate.text = ""; chate.release_focus(); if t.strip_edges() != "": Net.ask("chat",[t.left(160)]))
	mini = Control.new(); mini.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); mini.offset_left = -224; mini.offset_top = 20; mini.offset_right = -24; mini.offset_bottom = 220; mini.clip_contents = true; mini.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(mini); mini.draw.connect(func(): _draw_map(mini, Rect2(Vector2.ZERO,mini.size), Vector2(game.me.position.x,game.me.position.z), 1.15, false))
	soc = Social.new(game,self); hud.add_child(soc); tut = Tut.new(game,self); root.add_child(tut); dev = Dev.new(game,self); root.add_child(dev)
	over = ColorRect.new(); over.color = Color(0,0,0,0); over.set_anchors_preset(Control.PRESET_FULL_RECT); over.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(over)
	heldn = Slot.new(52); heldn.set_process(false); heldn.mouse_filter = Control.MOUSE_FILTER_IGNORE; heldn.visible = false; heldn.z_index = 50; root.add_child(heldn); exptex = ImageTexture.create_from_image(_fog2()); quest(false)
var soc: Social
func _key(p: Vector2, t: String, on: bool) -> void: # клавиша над кружком: крупно и с обводкой
	hud.draw_style_box(Th.box(Color(.07,.065,.06,.92),Color(Th.GOLD,.9 if on else .4),5,0,2),Rect2(p-Vector2(13,13),Vector2(26,26))); hud.draw_string_outline(Th.body,p+Vector2(-13,7),t,HORIZONTAL_ALIGNMENT_CENTER,26,19,6,Color(0,0,0,.95)); hud.draw_string(Th.body,p+Vector2(-13,7),t,HORIZONTAL_ALIGNMENT_CENTER,26,19,Color("fff3d2") if on else Color(.75,.72,.66))
# ---------- разговор ----------
var talk_i := 0
func _offer_view(v: Control, pl: String) -> void: # что просит алтарь: слова с камня и сами вещи, количество остаётся загадкой
	var r: Dictionary = DB.R[Game.OFF[pl][0]]; var t := Th.lab("«"+r.hint+"»",21,Color("ded4bd")); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size = Vector2(560,40); v.add_child(t); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",16); v.add_child(h); var kn: bool = game.S.recipes.has(r.id)
	for c in r.in:
		var a := Slot.new(58); a.icon_id = c; a.tip = tip; a.kind = "ex"; h.add_child(a); var hv: int = game.total(c); var en: bool = hv >= r.in[c]; h.add_child(Th.lab("%s\n%s" % [DB.nm(c),"%d / %d" % [hv,r.in[c]] if kn else ("хватит" if en else ("мало" if hv > 0 else "нет"))],16,Th.GRN if en else (Th.TXT if hv > 0 else Th.RED)))
func altar(pl: String) -> void:
	var o: Array = Game.OFF[pl]; var r: Dictionary = DB.R[o[0]]; Net.ask("flagq",["alt_"+pl]); var v := _win("talk",DB.story.places.get(pl,"Алтарь"),Vector2(640,260)); var have: bool = game.me.count(o[0]) > 0
	if game.S.flags.has(o[1]): v.add_child(Th.lab("Камень остыл. Здесь больше никто не ответит.",19,Th.DIM)); return
	v.add_child(Th.lab("На камне высечено:",16,Th.DIM)); _offer_view(v,pl); var pay: bool = game.can_pay(r.in) and (r.at == "" or game.stations().has(r.at))
	var go := func(): 
		close(); var me: Player = game.me
		if me.count(o[0]) == 0: game.pay(r.in); me.add(o[0],1); Net.ask("ev",["craft",o[0]])
		Net.ask("altar",[pl]); me._act("gather",.8)
	var b := Th.btn("Ударить камертоном" if have else "Собрать камертон и ударить",go,20); b.disabled = not have and not pay; v.add_child(b)
	v.add_child(Th.lab("Камни сыграют напев. Повторишь его теми же камнями, и страж проснётся. Камертон останется у тебя. Подлечись и позови друга." if have or pay else ("Это складывают за столом: %s." % Game.STN[r.at] if r.at != "" else "Собери всё и вернись. Подсказка записана в журнал [J]."),16,Th.DIM))
func talk(k: String) -> void:
	var q: Dictionary = DB.story.npc[k]; var v := _win("talk",q.n,Vector2(640,360)); talk_i += 1; var day: int = game.day(); var t := Th.lab(q.hi[(day+talk_i) % q.hi.size()],21,Color("ded4bd")); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size = Vector2(600,60); v.add_child(t); v.add_child(HSeparator.new()); Snd.play("think",null,-10)
	var T := []
	if k == "trader": T = [[{"i_hide":3},"w_arrow_flint",20],[{"i_resin":6},"i_bandage",3],[{"i_meat_c":2},"i_feather",6],[{"i_pelt":2},"i_tin",2],[{"i_bronze":2},"m_heal",2],[{"i_pearl":1},"i_star",2],[{"i_pearl":2},"t_belt",1],[{"i_fish_glow":2},"i_battery",1]]
	else: T = [[{"i_wood":4},"w_rod",1],[{"i_meat_c":2},"i_fish_red",2],[{"i_fish":4},"i_pearl",1],[{"i_resin":4},"i_kelp",5]]
	if k == "fisher" and not game.S.kb.has("b_boat"): v.add_child(Th.btn("Как сколотить лодку?",func(): Net.ask("learn",["b_boat",true]); t.text = "Бери доски, смолы не жалей. Спускай на воду, где по пояс. И не плыви в туман: он не любит гостей."))
	if k == "trader": v.add_child(Th.btn("Что слышно на дороге?",func():
		if get_meta("rumd",-1) == game.day(): t.text = ["На сегодня всё. Дорога длинная, новостей мало.","Больше ничего не слышал. Приходи завтра.","Одного слуха на день хватит, а то собьёшься."].pick_random(); return
		set_meta("rumd",game.day()); var L: Array = q.rum; var i: int = get_meta("rum",randi()) % L.size(); set_meta("rum",i+1); t.text = L[i][1]; var id: String = L[i][0]
		if game.world.info.caves.has(id): Net.ask("flagq",["rum_"+id]); toast("Метка на карте: %s" % DB.story.caves[id],"quest")
		elif id == "isle1": Net.ask("flagq",["rum_isle"])))
	v.add_child(Th.lab("Меняю:",17,Th.DIM)); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation",14); v.add_child(g)
	for e in T:
		var h := HBoxContainer.new(); g.add_child(h); for c in e[0]: var a := Slot.new(46); a.icon_id = c; a.tip = tip; a.kind = "ex"; h.add_child(a); h.add_child(Th.lab("%d/%d" % [game.me.count(c),e[0][c]],15,Th.TXT if game.me.count(c) >= e[0][c] else Th.RED))
		h.add_child(Th.lab("→",20,Th.GOLD)); var b := Slot.new(46); b.icon_id = e[1]; b.tip = tip; b.kind = "ex"; h.add_child(b); var bt := Th.btn("×%d" % e[2],_trade.bind(k,e),16); h.add_child(bt); for c in e[0]: if game.me.count(c) < e[0][c]: bt.disabled = true
func _trade(k: String, e: Array) -> void:
	for c in e[0]: if game.me.count(c) < e[0][c]: return
	if not game.me.has_room(e[1]): toast("Нет места."); return
	for c in e[0]: game.me.remove(c,e[0][c])
	game.me.add(e[1],e[2]); Snd.play("equip",null,-2); talk(k)
# ---------- быстрый доступ мышкой прямо в игре ----------
var tut: Tut
var dev: Dev
var lob: Lobby
func lobby() -> void: lob = Lobby.new(game,self); root.add_child(lob)
func begin() -> void: # хозяин нажал «Начать»
	if lob: lob.queue_free(); lob = null; intro()
var hdrag := false
var mhold := false
func on_bar() -> bool: return dev.over() or _on_bar()
func _on_bar() -> bool: # мышь занята панелью
	if soc and soc.on or lob or win: mhold = true
	elif mhold and not (Input.is_mouse_button_pressed(1) or Input.is_mouse_button_pressed(2)): mhold = false; return true # кнопку отпустили: этот щелчок принадлежал окну, удара не будет
	if hdrag or mhold: return true
	if win != null: return false
	for q in hot: if q.get_global_rect().grow(3).has_point(root.get_global_mouse_position()): return true
	return false
func _hot_ev(sl: Slot, e: InputEventMouseButton) -> void:
	var me: Player = game.me; var c = me.inv[sl.idx]
	if win != null: return
	if e.pressed:
		if c == null: 
			if e.button_index == 1: me.pick_slot(sl.idx)
			return
		if e.button_index == 1: drag = {"src":"inv","i":sl.idx,"n":c.n}; hdrag = true; carry = false; dpos = root.get_global_mouse_position(); _marks()
		elif e.button_index == 2: _to_bag(sl.idx)
		return
	if e.button_index == 1 and hdrag:
		hdrag = false; var q := drag; drag = {}; var m := root.get_global_mouse_position(); _marks()
		if m.distance_to(dpos) < 8: me.pick_slot(sl.idx); dirty = true; return
		for t in hot: if t.get_global_rect().grow(4).has_point(m): if t.idx != q.i: _move("inv",q.i,"inv",t.idx)
		for t in hot: if t.get_global_rect().grow(4).has_point(m): return
		_throw(q.i,q.n)
func _to_bag(i: int) -> void:
	for j in range(8,32): if game.me.inv[j] == null: _move("inv",i,"inv",j); toast("%s теперь в сумке" % DB.nm(game.me.inv[j].id)); return
	toast("В сумке нет места."); Snd.play("ui_fail",null,-6)
# ---------- подсказки при наведении ----------
var hz := []               # [Rect2, заголовок, строки] на этот кадр
var hreg := []             # [Control, заголовок, строки или функция]
var hpan: PanelContainer
var hkey := ""
var hwait := 0.0
func hint(c: Control, title: String, body) -> void: c.mouse_filter = Control.MOUSE_FILTER_PASS if c.mouse_filter == Control.MOUSE_FILTER_IGNORE else c.mouse_filter; hreg.append([c,title,body])
func _hints(d: float) -> void:
	var m := root.get_global_mouse_position(); var f := []
	if not drag and not soc.on and not get_tree().paused or win != null:
		if win == null and game.me.fight_t < 4.5: for q in hz: if q[0].has_point(m): f = q
		for i in range(hreg.size()-1,-1,-1):
			var q: Array = hreg[i]; if not is_instance_valid(q[0]): hreg.remove_at(i); continue
			if q[0].is_visible_in_tree() and q[0].get_global_rect().has_point(m): f = q; break
	var k: String = f[1] if f.size() else ""
	if k != hkey: hkey = k; hwait = 0.0; if hpan: hpan.queue_free(); hpan = null
	if k == "": return
	hwait += d
	if hpan == null and hwait > .38:
		hpan = PanelContainer.new(); hpan.add_theme_stylebox_override("panel",Th.box(Color(.055,.055,.06,.96),Color(.45,.38,.28),6,12)); hpan.mouse_filter = Control.MOUSE_FILTER_IGNORE; hpan.z_index = 60; root.add_child(hpan); var v := VBoxContainer.new(); v.add_theme_constant_override("separation",3); hpan.add_child(v); v.add_child(Th.lab(k,18,Th.GOLD,true)); var B = f[2].call() if f[2] is Callable else f[2]
		for x in B: var dim: bool = x.begins_with("~"); var l := Th.lab(x.trim_prefix("~"),15,Th.DIM if dim else Th.TXT); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 290; v.add_child(l)
		hpan.modulate.a = 0; hpan.create_tween().tween_property(hpan,"modulate:a",1.0,.12)
	if hpan: hpan.size = hpan.get_combined_minimum_size(); hpan.position = _tippos(hpan.size)
func _tippos(z: Vector2) -> Vector2:
	var p := root.get_local_mouse_position()+Vector2(16,18)
	if p.x+z.x > root.size.x-8: p.x -= z.x+30
	if p.y+z.y > root.size.y-8: p.y = root.get_local_mouse_position().y-z.y-10
	return p
func modal() -> bool: return dev.typing() or TopWin.open() or lob != null or win != null or chate.visible or over.color.a > .9
const SEA := Color("24394a")
func _fog2() -> Image: # неразведанное: с запасом за краем карты и мягкими краями
	var o := Image.create(168,168,false,Image.FORMAT_L8); var g := 20
	for y in 168: for x in 168: o.set_pixel(x,y,game.explored.get_pixel(clampi(x-g,0,127),clampi(y-g,0,127)) if x >= g-14 and y >= g-14 and x < 148+14 and y < 148+14 else Color.BLACK)
	o.resize(84,84,Image.INTERPOLATE_BILINEAR); o.resize(336,336,Image.INTERPOLATE_CUBIC); var r := Image.create(336,336,false,Image.FORMAT_RGBA8); var by := o.get_data(); var out := PackedByteArray(); out.resize(336*336*4)
	for i in 336*336: out[i*4] = 14; out[i*4+1] = 15; out[i*4+2] = 18; out[i*4+3] = clampi(int(247*(1.0-clampf((by[i]/255.0-.12)*1.35,0,1))),0,255)
	r.set_data(336,336,false,Image.FORMAT_RGBA8,out); return r

# ---------- HUD ----------
func _process(d: float) -> void:
	if game == null or game.me == null: return
	_chatfade(); _raidtick(d); hurt = move_toward(hurt,0,d*1.5); stap = move_toward(stap,0,d*2); hudt += d; statt += d
	if dirty:
		dirty = false
		for i in 8:
			hot[i].put(game.me.inv[i]); var hs: bool = game.me.hold_i == i and game.me.hold_id != ""; if hot[i].sel != hs: hot[i].sel = hs; hot[i].queue_redraw()
		if wkind in ["inv","box","craft"]: _fill()
	itms.visible = win == null; mini.visible = win == null; hud.queue_redraw(); mini.queue_redraw()
	if hudt > 3: hudt = 0; exptex.update(_fog2())
	if win == null and not game.me.sleeping and game.me.dead_t <= 0: var t: Dictionary = game.interact_target(); prompt.text = "[E]  "+t.t if t else ""; _mark(t)
	else: prompt.text = "" if not game.me.sleeping else ("Лежишь. Поспать до утра можно, когда стемнеет.   [WASD] встать" if game.night() <= .5 else ("[E]  Поспать до утра        [WASD] встать" if game.sl_all() else "Лежат %d из %d. Ждём остальных.   [WASD] встать" % game.slc))
	if game.me.boat != 0 and win == null: prompt.text = "[E]  Сойти на берег" if game.me.bv < 1.5 and game.life.fst == 0 else ""
	if game.life.fst == 2: prompt.text = "Клюёт! [ЛКМ]"
	ban.visible = win == null; _drag_tick(); _hints(d)
	for i in 8:
		var q = game.me.inv[i]; var c := 0.0
		if q and DB.I[q.id].t == "potion" and game.me.cds.has(DB.I[q.id].fx): c = clampf(game.me.cds[DB.I[q.id].fx]/DB.I[q.id].cd,0,1)
		if q and q.get("e",false) and DB.I[q.id].has("xb") and game.me.reload > 0: c = clampf(game.me.reload/DB.I[q.id].spd,0,1)
		if hot[i].cd != c: hot[i].cd = c; hot[i].queue_redraw()
	if wkind == "map" and win: win.queue_redraw()
	if Input.is_action_just_pressed("use") and win == null and not chate.visible: game.interact()
func _bar(p: Vector2, w: float, h: float, v: float, m: float, c: Color, t: String) -> void:
	hud.draw_style_box(Th.box(Color(.04,.04,.045,.8),Color(.28,.25,.2),4,0), Rect2(p,Vector2(w,h))); hud.draw_style_box(Th.box(c,Color.TRANSPARENT,3,0), Rect2(p+Vector2(2,2),Vector2(maxf(3,(w-4)*clampf(v/m,0,1)),h-4))); hud.draw_string_outline(Th.body,p+Vector2(9,h-6),t,HORIZONTAL_ALIGNMENT_LEFT,-1,16,4,Color(0,0,0,.7)); hud.draw_string(Th.body,p+Vector2(9,h-6),t,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Th.TXT)
func _draw_hud() -> void:
	var me: Player = game.me; var H := hud.size; var x := 26.0; var y := H.y-46
	var mh := me.max_hp(); var ms := me.max_sta(); _bar(Vector2(x,y-26), 120+mh*1.1, 24, me.hp, mh, Color("b8402f") if not me.fx.has("poison") else Color("6f9a2f"), "%d / %d" % [ceil(me.hp),mh]); _bar(Vector2(x,y+4), 100+ms*.9, 20, me.sta, ms, Color("d3a33e").lerp(Color.WHITE,stap), "%d" % me.sta)
	for i in 3:
		var r := Rect2(x+i*48, y-80, 44, 44); hud.draw_style_box(Th.box(Color(.05,.05,.055,.7),Color(.28,.25,.2),4,0), r)
		if i < me.foods.size(): var f: Array = me.foods[i]; hud.draw_texture_rect(Lib.icon(f[0]), r.grow(-3), false); hud.draw_rect(Rect2(r.position+Vector2(3,39),Vector2(38*f[1]/f[2],3)), Th.GRN if f[1] > 60 else Th.RED)
	var st := []; hz.clear(); var off: Vector2 = hud.global_position; var rn: float = game.env.rain
	hz.append([Rect2(Vector2(x,y-26),Vector2(120+mh*1.1,24)),"Здоровье",["Предел растёт от еды: три разных блюда разом.","~Само лечится медленно. Отдых у огня и сытость ускоряют."]]); hz.append([Rect2(Vector2(x,y+4),Vector2(100+ms*.9,20)),"Силы",["Тратятся на бег, удары, блок и кувырок.","~Еда поднимает предел. Мокрому и замёрзшему возвращаются медленнее."]])
	for i in 3: var fi: Array = me.foods[i] if i < me.foods.size() else []; hz.append([Rect2(x+i*48,y-80,44,44),DB.nm(fi[0]) if fi.size() else "Место для еды",["Здоровье +%d, силы +%d" % [DB.I[fi[0]].hp,DB.I[fi[0]].sta],"Ещё %d мин. К концу действует слабее." % ceil(fi[1]/60)] if fi.size() else ["Съешь что-нибудь: поднимет здоровье и силы.","~Одинаковое дважды не считается."]])
	if me.cold > .3: st.append(["Мёрзну" if me.cold < .98 else "ЗАМЕРЗАЮ", Th.BLU, me.cold,["Когда полоска заполнится, начнёт уходить здоровье. Силы возвращаются вдвое медленнее.","~Поможет огонь, крыша, тёплая одежда, факел или горячий сбор."]])
	if me.hum > .25: st.append(["Гул" if game.world.biome(me.position.x,me.position.z) == 4 else "Тишь", Color("6ff0e0"), me.hum,["Копится и давит на голову. На пределе отнимает здоровье.","~Спасают огонь, било, обереги и сироп тишины."]])
	if me.wet > .5: st.append(["Мокро",Color("7fa8c8"),me.wet,["Холод берёт быстрее, силы возвращаются медленнее. Зато огонь на тебе гаснет.","~Просохнешь у огня за полминуты, без огня за несколько минут."]])
	if rn > .05 and (me.cover < 1 or me.shelter): st.append(["Под крышей" if me.shelter else "Под кроной",Color("9fc89a"),1.0-(0.0 if me.shelter else me.cover*.6),["Дождь сюда не достаёт." if me.shelter else "Густая крона держит часть дождя: мокнешь медленнее.","~В грозу у дерева стоять рискованно."]])
	if me.burn > 0: st.append(["ГОРЮ",Color("ff7a3a"),clampf(me.burn/3,0,1),["Горишь и теряешь здоровье.","~Кувырок сбивает пламя, вода и ливень гасят сразу."]])
	if me.fx.has("poison"): st.append(["Яд",Th.GRN,me.fx.poison/8,["Отнимает здоровье и не даёт лечиться само.","~Пройдёт за несколько секунд. Противоядие снимает сразу."]])
	if me.fx.has("chill"): st.append(["Озноб",Th.BLU,me.fx.chill/4,["Ноги не слушаются: шаг медленнее на 30%.","~Тёплая одежда защищает."]])
	if me.warm: st.append(["У огня",Color("ffb060"),1,["Греет, сушит и отпугивает Тихих. Сядь рядом [E], и фляга наполнится.","~Девять секунд сидя у огня дают «Отдых»."]])
	if me.fx.has("rested"): st.append(["Отдых %d мин" % ceil(me.fx.rested/60),Th.GOLD,1,["Силы возвращаются быстрее, раны затягиваются в полтора раза скорее.","~Чем уютнее место, тем дольше держится."]])
	for q in [["warmp","Горячий сбор","Мороз не чувствуется."],["nohum","Глухота","Гул станции не слышен."],["anti","Противоядие","Яд не берёт."]]: if me.fx.has(q[0]): st.append(["%s %d мин" % [q[1],ceil(me.fx[q[0]]/60)],Color("d8a8ff"),1,[q[2]]])
	for i in range(1,6): if me.fx.has("p%d" % i): st.append(["%s %d с" % [DB.POWERS[i][0],me.fx["p%d" % i]],Color("ffe08a"),1,[DB.POWERS[i][1]]])
	var sx := x+156; var sy := y-80
	for s in st:
		var w := Th.body.get_string_size(s[0],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+18
		if sx+w > H.x*.5-330 and sx > x+160: sx = x+156; sy -= 26
		hz.append([Rect2(sx,sy,w,22),s[0].rstrip("0123456789 мин с") if s[0][s[0].length()-1] in "нс" and s[0].contains(" ") and s[0][0] != "П" else s[0],s[3]])
		hud.draw_style_box(Th.box(Color(.05,.05,.055,.75),Color(s[1],.5),4,0),Rect2(sx,sy,w,22)); hud.draw_rect(Rect2(sx+2,sy+18,(w-4)*s[2],2),s[1]); hud.draw_string(Th.body,Vector2(sx+9,sy+16),s[0],HORIZONTAL_ALIGNMENT_LEFT,-1,15,s[1]); sx += w+6
	hz.append([Rect2(H.x*.5-320,H.y-76,58,58),"Фляга [F]",["Глоток быстро лечит. Осталось: %d из %d." % [me.flask,me.flask_max()],"~Наполняется, если посидеть у огня."]]); if me.power > 0: hz.append([Rect2(H.x*.5+262,H.y-76,58,58),"%s [Q]" % DB.POWERS[me.power][0],[DB.POWERS[me.power][1],"~Готов." if me.power_cd <= 0 else "~Молчит ещё %d с." % me.power_cd]])
	hz.append([Rect2(H.x-224,226,200,22),"Погода",[{"clear":"Ясно.","cloud":"Облака. Перед дождём всегда затягивает.","fog":"Туман: видно плохо и тебе, и врагам.","rain":"Дождь тушит костры под открытым небом и глушит твои шаги.","storm":"Гроза. Молния любит деревья, не стой под ними."}[game.weather]]])
	if chg_on(me): var cc := root.get_local_mouse_position(); hud.draw_arc(cc,18,-PI/2,-PI/2+TAU*me.chg,32,Color("ffb45a") if me.chg < .95 else Color.WHITE,3.5,true)
	if Main.G.fps: hud.draw_string_outline(Th.body,Vector2(H.x-120,14),"%d FPS" % Engine.get_frames_per_second(),HORIZONTAL_ALIGNMENT_RIGHT,96,15,4,Color(0,0,0,.8)); hud.draw_string(Th.body,Vector2(H.x-120,14),"%d FPS" % Engine.get_frames_per_second(),HORIZONTAL_ALIGNMENT_RIGHT,96,15,Th.TXT)
	var fr := Rect2(H.x*.5-320,H.y-76,58,58); hud.draw_style_box(Th.box(Color(.12,.1,.07,.9),Th.GOLD if me.flask > 0 else Color(.3,.27,.23),29,0,2),fr); hud.draw_texture_rect(Lib.icon("w_flask"),fr.grow(-6),false,Color.WHITE if me.flask > 0 else Color(1,1,1,.3)); _key(fr.position+Vector2(29,-16),"F",me.flask > 0); hud.draw_string_outline(Th.body,fr.position+Vector2(0,54),"%d" % me.flask,HORIZONTAL_ALIGNMENT_RIGHT,56,18,5,Color(0,0,0,.9)); hud.draw_string(Th.body,fr.position+Vector2(0,54),"%d" % me.flask,HORIZONTAL_ALIGNMENT_RIGHT,56,18,Th.TXT)
	if me.pstate & 32: st_eye(H)
	if me.power > 0: var r := Rect2(H.x*.5+262,H.y-76,58,58); hud.draw_style_box(Th.box(Color(.12,.1,.07,.9),Th.GOLD if me.power_cd <= 0 else Color(.3,.27,.23),29,0,2),r); hud.draw_texture_rect(Lib.icon("i_tok%d" % me.power),r.grow(-9),false,Color.WHITE if me.power_cd <= 0 else Color(1,1,1,.3)); _key(r.position+Vector2(29,-16),"Q",me.power_cd <= 0); if me.power_cd > 0: hud.draw_string(Th.body,r.position+Vector2(0,36),str(int(me.power_cd)),HORIZONTAL_ALIGNMENT_CENTER,58,17,Th.TXT)
	_rune(H,me)
	if me.draw > 0: var c := root.get_local_mouse_position(); hud.draw_arc(c,16,-PI/2,-PI/2+TAU*clampf(me.draw/.8,0,1),32,Th.GOLD if me.draw < .8 else Color.WHITE,3,true)
	var f: float = fposmod(game.S.t/1200.0,1.0); var hh := int(f*24); var ct := "День %d   %02d:%02d   %s" % [game.day(),hh,int((f*24-hh)*60),wname()]; hud.draw_string_outline(Th.body,Vector2(H.x-224,242),ct,HORIZONTAL_ALIGNMENT_CENTER,200,15,5,Color(0,0,0,.7)); hud.draw_string(Th.body,Vector2(H.x-224,242),ct,HORIZONTAL_ALIGNMENT_CENTER,200,15,Th.TXT)
	if game.boss and is_instance_valid(game.boss) and not game.boss.dead:
		var b: Mob = game.boss; var w := 620.0; var p := Vector2(H.x/2-w/2,58); bflash = lerpf(bflash,b.frac,.04); hud.draw_string_outline(Th.head,p+Vector2(0,-10),DB.story.bosses[b.type][0],HORIZONTAL_ALIGNMENT_CENTER,w,28,8,Color(0,0,0,.8)); hud.draw_string(Th.head,p+Vector2(0,-10),DB.story.bosses[b.type][0],HORIZONTAL_ALIGNMENT_CENTER,w,28,Color("f0dcb8"))
		hud.draw_style_box(Th.box(Color(.03,.03,.035,.88),Color(.45,.36,.24),3,0),Rect2(p,Vector2(w,17))); hud.draw_rect(Rect2(p+Vector2(3,3),Vector2((w-6)*bflash,11)),Color("e0c090",.6)); hud.draw_rect(Rect2(p+Vector2(3,3),Vector2((w-6)*b.frac,11)),Color("b02f22")); 
		for i in range(1,BossAI.L[b.type].size()): hud.draw_rect(Rect2(p+Vector2(3+(w-6)*(1.0-float(i)/BossAI.L[b.type].size()),1),Vector2(2,15)),Color(.9,.8,.6,.8))
	else: bflash = 1.0
	var py := 268.0
	for k in game.players:
		if k == me.pid: continue
		var o: Player = game.players[k]; hud.draw_string_outline(Th.body,Vector2(H.x-224,py),o.info.name,HORIZONTAL_ALIGNMENT_LEFT,150,16,4,Color(0,0,0,.7)); hud.draw_string(Th.body,Vector2(H.x-224,py),o.info.name,HORIZONTAL_ALIGNMENT_LEFT,150,16,o.info.col.lightened(.3)); hud.draw_rect(Rect2(H.x-224,py+5,200,6),Color(0,0,0,.6)); hud.draw_rect(Rect2(H.x-223,py+6,198*clampf(o.hp/100.0,0,1),4),Color("b8402f")); py += 32
	if game.building and game.btype == "": var p := Vector2(H.x/2-170,H.y-128); hud.draw_style_box(Th.box(Color(.05,.05,.055,.85),Th.LINE,5,0),Rect2(p,Vector2(340,34))); hud.draw_string(Th.body,p+Vector2(0,22),"[ПКМ] что строить   [C] перенести   [X] разобрать",HORIZONTAL_ALIGNMENT_CENTER,340,15,Th.TXT)
	elif game.building: var D: Dictionary = DB.B[game.btype]; var p := Vector2(H.x/2-150,H.y-150); hud.draw_style_box(Th.box(Color(.05,.05,.055,.85),Th.LINE,5,0),Rect2(p,Vector2(300,58))); hud.draw_texture_rect(Lib.icon(game.btype),Rect2(p+Vector2(6,4),Vector2(50,50)),false); hud.draw_string(Th.body,p+Vector2(64,23),(D.n+("   колесо: крутить" if D.snap != "edge" else "")+"  [ПКМ] меню" if game.moving == 0 else "Перенос: "+D.n+"   [C] отмена"),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Th.TXT)
	if game.building and game.btype != "":
		var D: Dictionary = DB.B[game.btype]; var p := Vector2(H.x/2-150,H.y-150); var cx := 64.0
		for k in D.in: hud.draw_texture_rect(Lib.icon(k),Rect2(p+Vector2(cx,29),Vector2(24,24)),false); var n: int = game.total(k); var s := "%d/%d" % [mini_(n,999),D.in[k]]; hud.draw_string(Th.body,p+Vector2(cx+27,47),s,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Th.TXT if n >= D.in[k] else Th.RED); cx += 78
func chg_on(me: Player) -> bool: return me.chg > .02
func wname() -> String:
	var r: float = game.env.rain; if game.weather == "storm" and r < .15: return "сухая гроза"
	if game.weather == "storm" and game.env.storm > .4: return "гроза"
	if r > .03: return "морось" if r < .3 else ("дождь" if r < .7 else "ливень")
	return {"clear":"ясно","cloud":"облачно","fog":"туман","rain":"собирается дождь","storm":"надвигается гроза"}[game.weather]
func mini_(a: int, b: int) -> int: return a if a < b else b
func st_eye(H: Vector2) -> void: # видят ли тебя сейчас
	var a := 0.0; for id in game.mobs: var m = game.mobs[id]; if not m.dead and m.def.ai != "flee": a = maxf(a,1.0 if m.st == "chase" and m.position.distance_to(game.me.position) < 30 else m.aware)
	var c := Vector2(H.x*.5,H.y-104); var col := Color(.8,.78,.7).lerp(Color("ff6a4a"),a); var o := 3.0+7.0*a; var P := PackedVector2Array(); for i in 13: P.append(c+Vector2(-22+i*44/12.0,-sin(i*PI/12)*o))
	for i in 13: P.append(c+Vector2(22-i*44/12.0,sin(i*PI/12)*o))
	hud.draw_polyline(P,Color(0,0,0,.6),5,true); hud.draw_polyline(P,col,2,true); hud.draw_circle(c,minf(o*.8,5.5),col)
func _draw_map(c: Control, r: Rect2, cen: Vector2, z: float, full: bool) -> void:
	if game.world.biome(game.me.position.x,game.me.position.z) == 7: # под землёй карты нет
		c.draw_rect(r,Color(.03,.035,.04,.92)); c.draw_string(Th.body,Vector2(0,r.size.y/2),"Под землёй карта молчит",HORIZONTAL_ALIGNMENT_CENTER,r.size.x,15 if not full else 24,Th.DIM); c.draw_rect(r,Color(.45,.38,.28),false,2); return
	var sc := z*.5; var o := r.size/2-(cen+Vector2(1024,1024))*sc; c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; c.draw_rect(r,SEA); c.draw_texture_rect(tmap,Rect2(o,Vector2(2048,2048)*sc),false); var fm := 320.0; c.draw_texture_rect(exptex,Rect2(o-Vector2(fm,fm)*sc,Vector2(2048+fm*2,2048+fm*2)*sc),false)
	if full: var fz := Rect2(o-Vector2(fm,fm)*sc,Vector2(2048+fm*2,2048+fm*2)*sc); for q in [Rect2(0,0,r.size.x,fz.position.y),Rect2(0,fz.end.y,r.size.x,r.size.y-fz.end.y),Rect2(0,fz.position.y,fz.position.x,fz.size.y),Rect2(fz.end.x,fz.position.y,r.size.x-fz.end.x,fz.size.y)]: if q.size.x > 0 and q.size.y > 0: c.draw_rect(q,Color(.055,.06,.07))
	var tp := func(x: float, y: float) -> Vector2: return o+Vector2(x+1024,y+1024)*sc
	for k in game.world.info.poi:
		var q: Dictionary = game.world.info.poi[k]
		if game.S.flags.has("p_"+k): var p: Vector2 = tp.call(q.x,q.z); c.draw_circle(p,5 if full else 3.5,Color(0,0,0,.7)); c.draw_circle(p,3.6 if full else 2.4,Th.GOLD if not k.begins_with("circle") else Color("ff8a5a")); if full: c.draw_string_outline(Th.body,p+Vector2(9,5),DB.story.places.get(k,"Бункер"),HORIZONTAL_ALIGNMENT_LEFT,-1,15,5,Color(0,0,0,.8)); c.draw_string(Th.body,p+Vector2(9,5),DB.story.places.get(k,"Бункер"),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Th.TXT)
	for k in game.S.ways: if game.world.info.poi.has(k): var q: Dictionary = game.world.info.poi[k]; var p: Vector2 = tp.call(q.x,q.z)+Vector2(0,-10); c.draw_colored_polygon([p+Vector2(0,-5),p+Vector2(4,0),p+Vector2(0,5),p+Vector2(-4,0)],Th.BLU)
	for id in game.S.builds: var b: Dictionary = game.S.builds[id]; if b.t in ["b_bed","b_bed2","b_waystone","b_workbench"]: c.draw_rect(Rect2(tp.call(b.x,b.z)-Vector2(3,3),Vector2(6,6)),Color("ffd9a0") if b.t != "b_waystone" else Th.BLU)
	var qm: String = DB.story.quests[game.S.stage].m
	if qm != "": var q: Dictionary = game.world.info.poi[qm]; var p: Vector2 = tp.call(q.x,q.z); var a := .5+.5*sin(Time.get_ticks_msec()*.004); var pc := p; if not full: pc = r.size/2+(p-r.size/2).limit_length(r.size.x/2-12); c.draw_arc(pc,9+a*3,0,TAU,24,Color(Th.GOLD,.9),2.5,true); if full: c.draw_arc(p,70*z,0,TAU,48,Color(Th.GOLD,.25),2,true)
	for k in game.world.info.caves:
		if not game.S.flags.has("cv_"+k) and not game.S.flags.has("rum_"+k): continue
		var q: Array = game.world.info.caves[k].at; var p: Vector2 = tp.call(q[0],q[1]); var on: bool = game.S.flags.has("cv_"+k); c.draw_circle(p,5,Color(0,0,0,.8)); c.draw_arc(p,4.5,PI,TAU,12,Color("cfc4ae") if on else Color("9a8f7a"),3,true); if full: c.draw_string_outline(Th.body,p+Vector2(9,5),DB.story.caves[k],HORIZONTAL_ALIGNMENT_LEFT,-1,14,5,Color(0,0,0,.8)); c.draw_string(Th.body,p+Vector2(9,5),DB.story.caves[k],HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("cfc4ae"))
	for g in game.pings: var p: Vector2 = tp.call(g[0],g[1]); c.draw_arc(p,6,0,TAU,16,g[3],2.5,true); if full: c.draw_string(Th.body,p+Vector2(10,-4),g[2],HORIZONTAL_ALIGNMENT_LEFT,-1,14,g[3])
	for k in game.players: var pl: Player = game.players[k]; var p: Vector2 = tp.call(pl.position.x,pl.position.z); var f := Vector2(sin(pl.yaw),cos(pl.yaw)); var s := Vector2(-f.y,f.x); c.draw_colored_polygon([p+f*10,p-f*5+s*6,p-f*5-s*6],Color(0,0,0,.8)); c.draw_colored_polygon([p+f*7.5,p-f*3.5+s*4,p-f*3.5-s*4],pl.info.col.lightened(.35))
	c.draw_rect(r,Color(.45,.38,.28),false,2)
func toast(t: String, k := "") -> void:
	for c in toasts.get_children(): if c.text == t: return
	if toasts.get_child_count() > 4: toasts.get_child(0).free()
	var l := Th.lab(t,21,{"":Th.TXT,"skill":Th.GOLD,"quest":Color("ffe2b0")}[k]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_color_override("font_outline_color",Color(0,0,0,.85)); l.add_theme_constant_override("outline_size",8); toasts.add_child(l); var tw := l.create_tween(); tw.tween_interval(2.6); tw.tween_property(l,"modulate:a",0.0,.6); tw.tween_callback(l.queue_free)
func toast_item(id: String, n: int) -> void:
	for c in itms.get_children(): if c.get_meta("id") == id and c.modulate.a > .6: c.set_meta("n",c.get_meta("n")+n); c.get_child(0).text = "+%d  %s" % [c.get_meta("n"),DB.nm(id)]; return
	if itms.get_child_count() > 8: itms.get_child(0).free()
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_END; h.set_meta("id",id); h.set_meta("n",n); var l := Th.lab("+%d  %s" % [n,DB.nm(id)],18); l.add_theme_color_override("font_outline_color",Color(0,0,0,.85)); l.add_theme_constant_override("outline_size",6); h.add_child(l); var t := TextureRect.new(); t.texture = Lib.icon(id); t.custom_minimum_size = Vector2(34,34); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; h.add_child(t); itms.add_child(h); var tw := h.create_tween(); tw.tween_interval(3.0); tw.tween_property(h,"modulate:a",0.0,.5); tw.tween_callback(h.queue_free)
func pulse_sta() -> void: stap = 1.0
func saved() -> void: pass
func banner(a: String, b := "") -> void:
	for c in ban.get_children(): c.queue_free()
	var l := Th.lab(a,52,Color("f3e3c3"),true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_color_override("font_outline_color",Color(0,0,0,.6)); l.add_theme_constant_override("outline_size",14); ban.add_child(l); var m := Th.lab(b,21,Color("cfc4ae")); m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; m.add_theme_color_override("font_outline_color",Color(0,0,0,.7)); m.add_theme_constant_override("outline_size",8); ban.add_child(m); ban.modulate.a = 0
	var tw := l.create_tween(); tw.tween_property(ban,"modulate:a",1.0,.7); tw.tween_interval(2.8); tw.tween_property(ban,"modulate:a",0.0,1.0)
func boss_intro(t: String) -> void: banner(DB.story.bosses[t][0].to_upper(),DB.story.bosses[t][1])
const WHO := {"V":"Рация","V0":"Плёнка","S":"Камень","M":"Плёнка","D":"Плёнка","K":"???","L":"…"}
func _said(id: String) -> void: var q: Dictionary = DB.story.lines[id]; subn.text = WHO[q.w]; subl.text = q.t; sub.visible = true; sub.reset_size()
func _quiet() -> void: sub.visible = false
func quest(nw: bool) -> void:
	for c in qbox.get_children(): c.queue_free()
	var q: Dictionary = DB.story.quests[game.S.stage]; var a := Th.lab(q.t,21,Color("f0dcb8"),true); var b := Th.lab(q.h,16,Color("c9c0ae"))
	for l in [a,b]: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_color_override("font_outline_color",Color(0,0,0,.75)); l.add_theme_constant_override("outline_size",6); qbox.add_child(l)
	if nw: qbox.modulate = Color(2.2,1.9,1.3); qbox.create_tween().tween_property(qbox,"modulate",Color.WHITE,2.0)
func learned(id: String, bd: bool, who: String) -> void: toast(("Новая постройка: %s" if bd else "Новый рецепт: %s") % DB.nm(id)+("" if who == "" or who == game.me.info.name else "  ("+who+")"),"skill")
var rcd := 0.0; var rcs := ""; var rcl: Label
func raid_cd(t: float, sd: String) -> void: rcd = t; rcs = sd # обратный отсчёт до набега
func _raidtick(d: float) -> void:
	if rcl == null: rcl = Th.lab("",19,Color("ffb27a"),true); rcl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); rcl.grow_horizontal = Control.GROW_DIRECTION_BOTH; rcl.offset_top = 34; rcl.add_theme_color_override("font_outline_color",Color(0,0,0,.85)); rcl.add_theme_constant_override("outline_size",6); hud.add_child(rcl)
	if rcd > 0: rcd -= d
	rcl.visible = rcd > 0; if rcd > 0: rcl.text = "Набег с %s через %d:%02d" % [rcs,int(rcd)/60,int(rcd)%60]
func chat_line(n: String, t: String, c := "") -> void:
	if c == "": for p in game.players: if game.players[p].info.name == n: c = game.players[p].info.col.lightened(.35).to_html(false)
	_chat("[color=#%s]%s[/color]  %s" % [c if c != "" else "f0dcb8",_esc(n),_esc(t)],Color(.05,.05,.055,.62))
func chat_mark(n: String, c: String, w: String, t: String, mc: String) -> void: # кто-то поставил метку: видно всем
	_chat("[color=#%s]●[/color]  [color=#%s]%s[/color] отмечает: [color=#%s]%s[/color]" % [mc,Color(c).lightened(.35).to_html(false),_esc(n),mc,_esc(w.to_lower() if t == "" else "%s, %s" % [w.to_lower(),t])],Color(Color(mc).darkened(.72),.72))
static func _esc(t: String) -> String: return t.replace("[","[lb]")
func _chat(b: String, bg: Color) -> void:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel",Th.box(bg,Color(1,1,1,.05),5,8)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var l := RichTextLabel.new(); l.bbcode_enabled = true; l.fit_content = true; l.scroll_active = false; l.autowrap_mode = TextServer.AUTOWRAP_OFF; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_font_size_override("normal_font_size",17); l.add_theme_color_override("default_color",Color("e9dfc8")); l.add_theme_color_override("font_outline_color",Color(0,0,0,.7)); l.add_theme_constant_override("outline_size",4); l.text = b; p.add_child(l); chatb.add_child(p); Snd.play("ui_click",null,-9)
	p.set_meta("t",Time.get_ticks_msec()); p.modulate.a = 0.0; p.create_tween().tween_property(p,"modulate:a",1.0,.15)
	while chatb.get_child_count() > 9: var o := chatb.get_child(0); chatb.remove_child(o); o.queue_free()
func _chatfade() -> void: # строки тают через 14 секунд, а с открытым чатом видна вся история
	for p in chatb.get_children():
		var a: float = (Time.get_ticks_msec()-p.get_meta("t",0))*.001; if a < .2: continue
		p.modulate.a = 1.0 if chate.visible else clampf(15.0-a,0.0,1.0)

# ---------- окна ----------
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and game and game.me: key(e)
func key(e: InputEventKey) -> void:
	var k := e.physical_keycode
	if dev.key(k,e.ctrl_pressed,e.shift_pressed): return
	if lob: return
	if itw and itw.is_valid(): itw.set_speed_scale(9.0)
	if chate.visible: if k == KEY_ESCAPE: chate.visible = false; chate.release_focus()
	if chate.visible or over.color.a > .9: return
	if k == KEY_ESCAPE:
		if win: close() 
		else: pause()
		return
	if k == KEY_TAB or k == KEY_I:
		if win: close()
		else: open_inv()
		return
	if k == KEY_M:
		if wkind == "map": close()
		elif win == null: open_map()
		return
	if k == KEY_J:
		if wkind == "jour": close()
		elif win == null: journal()
		return
	if k == KEY_E and win and wkind in ["inv","box","note","ways","craft","talk","gift","fix"]: close(); return
	if win and wkind in ["inv","box","craft"] and Slot.over and Slot.over.s:
		if k >= KEY_1 and k <= KEY_8 and Slot.over.kind != "ex": _move("inv" if Slot.over.kind == "hand" else Slot.over.kind,Slot.over.idx,"inv",k-KEY_1,0); return
		if k == KEY_X and Slot.over.kind in ["inv","hand"]: _throw(Slot.over.idx,0); return
	if win: return
	if k >= KEY_1 and k <= KEY_8: game.me.pick_slot(k-KEY_1)
	elif k == KEY_F: game.me.sip()
	elif k == KEY_G: soc.set_meta("kd",true); soc.open()
	elif k == KEY_R and not game.building:
		var lr: int = game.me.last_r
		if lr >= 0 and game.me.inv[lr] and DB.I[game.me.inv[lr].id].get("slot","") == "r": game.me.use_slot(lr)
	elif k == KEY_Q: game.me.use_power()
	elif k == KEY_R and game.building: game.brot = fposmod(game.brot+1,8); Snd.play("ui_click",null,-6)
	elif k == KEY_X and game.building: game.try_unbuild()
	elif k == KEY_C and game.building: game.start_move()
	elif k == KEY_X and Slot.over and Slot.over in hot and Slot.over.s: _throw(Slot.over.idx,0)
	elif k == KEY_B: 
		for i in 32: if game.me.inv[i] and game.me.inv[i].id == "w_hammer": game.me.use_slot(i); break
	elif k == KEY_T or k == KEY_ENTER: chate.visible = true; chate.grab_focus.call_deferred()
	elif k == KEY_V: soc.quick()
	elif k == KEY_H: game.home.use()
var mk3: Label3D
func _mark(t: Dictionary) -> void: # стрелка над постройкой, которая откроется по E
	if mk3 == null: mk3 = Label3D.new(); mk3.text = "▼"; mk3.font_size = 44; mk3.pixel_size = .0062; mk3.outline_size = 10; mk3.billboard = BaseMaterial3D.BILLBOARD_ENABLED; mk3.no_depth_test = true; mk3.modulate = Color("ffd98a"); game.add_child(mk3)
	mk3.visible = not game.me.sit and t.get("k","") == "b" and game.S.builds.has(t.i)
	if mk3.visible: var q: Dictionary = game.S.builds[t.i]; mk3.position = Vector3(q.x,q.y+1.35+sin(Time.get_ticks_msec()*.005)*.06,q.z)
func _keep() -> void: if doll and doll.get_parent(): doll.get_parent().remove_child(doll)
func _exit_tree() -> void: if doll and doll.get_parent() == null: doll.free()
func close() -> void:
	mhold = true; drag = {}; carry = false; prev = null
	get_tree().paused = false
	if win: _keep(); _fade(win); Snd.play("ui_close",null,-6)
	win = null; wkind = ""; dirty = true
func _win(k: String, title: String, sz: Vector2) -> VBoxContainer:
	_keep(); var fresh := win == null; if win: win.queue_free()
	wkind = k; win = Control.new(); win.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(win); root.move_child(win,sub.get_index()); var bg := ColorRect.new(); bg.color = Color(0,0,0,.38); bg.set_anchors_preset(Control.PRESET_FULL_RECT); win.add_child(bg); bg.gui_input.connect(func(e): if e is InputEventMouseButton: _bg_ev(e))
	var p := PanelContainer.new(); p.custom_minimum_size = sz; p.set_anchors_and_offsets_preset(Control.PRESET_CENTER); p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH; win.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation",10); p.add_child(v)
	if title != "": var h := HBoxContainer.new(); v.add_child(h); var l := Th.lab(title,30,Color("f0dcb8"),true); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(Th.btn("  ×  ",close,20))
	Snd.play("ui_open",null,-6)
	if fresh: win.modulate.a = 0.0; p.scale = Vector2(.985,.985); p.resized.connect(func(): p.pivot_offset = p.size/2); var tw := win.create_tween().set_parallel(); tw.tween_property(win,"modulate:a",1.0,.11); tw.tween_property(p,"scale",Vector2.ONE,.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return v
func _fade(c: Control) -> void: # окно тает, но мыши уже не мешает
	c.process_mode = Node.PROCESS_MODE_ALWAYS; for q in c.find_children("*","Control",true,false): q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE; Slot.over = null; var tw := c.create_tween(); tw.tween_property(c,"modulate:a",0.0,.08); tw.tween_callback(c.queue_free)
func _bg_ev(e: InputEventMouseButton) -> void: # мышь мимо окна: там видна нижняя панель, с неё тоже можно брать
	if not e.pressed:
		if e.button_index == 1: _release()
		return
	if wkind in ["inv","box","craft"]:
		for hs in hot:
			if hs.get_global_rect().grow(3).has_point(root.get_global_mouse_position()): _slot_ev(hs,e); return
	_outside(e.button_index)
func _release() -> void:
	if drag.is_empty() or carry: return
	var m := root.get_global_mouse_position(); var t := _slot_at()
	if t == null:
		if drag.src == "inv" and win and not win.get_child(1).get_global_rect().has_point(m): _toss(m)
		drag = {}
	elif t.kind == drag.src and t.idx == drag.i:
		if m.distance_to(dpos) >= 8: drag = {}
		elif wkind == "inv" and tab == 1 and t.idx < 32: # вкладка опытов: щелчок кладёт в опыт, а тащить можно как везде
			var id: String = _cell(drag.src,drag.i).id; drag = {}
			if id in exp_ids: exp_ids.erase(id)
			elif exp_ids.size() < 4: exp_ids.append(id); Snd.play("ui_pick",null,-4)
			exp_msg = ""; _fill_tab()
		else: carry = true
	else: _drop_on(t)
	_marks()
func _toss(m: Vector2) -> void: # справа от окна вещь разбирают, в остальных местах бросают
	if dropz.size() == 2 and dropz[1].visible and dropz[1].get_meta("un",false) and dropz[1].get_global_rect().has_point(m): game.unmake(drag.i)
	else: _throw(drag.i,drag.n)
func _outside(b: int) -> void:
	if drag and b == 1:
		for hq in hot: if hq.get_global_rect().grow(4).has_point(root.get_global_mouse_position()): _drop_on(hq); _marks(); return
		if drag.src == "inv": _toss(root.get_global_mouse_position())
		drag = {}; carry = false
	elif b == 1 and wkind in ["inv","box","craft"]: close()
func tip(id: String, s) -> Control:
	var v := VBoxContainer.new(); v.custom_minimum_size.x = 260; var D: Dictionary = DB.I.get(id,DB.B.get(id,{}))
	if D.is_empty(): return v
	var hh := HBoxContainer.new(); v.add_child(hh); var ic := TextureRect.new(); ic.texture = Lib.icon(id); ic.custom_minimum_size = Vector2(54,54); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; hh.add_child(ic); var hv := VBoxContainer.new(); hh.add_child(hv); hv.add_child(Th.lab(D.n,20,Th.GOLD,true)); hv.add_child(Th.lab({"weapon":"Оружие","missile":"Метательное","bow":"Лук","shield":"Щит","armor":"Броня","trinket":"Оберег","light":"Свет","food":"Еда","potion":"Снадобье","ammo":"Стрелы","mat":"Материал","throw":"Бросок","offer":"Подношение","kit":"Ремонт","rod":"Удочка","hammer":"Инструмент","shovel":"Инструмент","scythe":"Инструмент"}.get(D.get("t",""),"Постройка"),14,Th.DIM))
	var o := []; var q: int = s.q if s else 1; var m := 1+.15*(q-1); var cmp = null
	if D.has("slot") and game and game.me and not (s and s.get("e",false)): cmp = game.me.eq(D.slot)
	var df := func(a: float, key_: String, mm: float) -> String:
		if not cmp or not DB.I[cmp.id].has(key_): return ""
		var x: int = roundi(a)-roundi(DB.I[cmp.id][key_]*(1+mm*(cmp.get("q",1)-1))); return "" if x == 0 else ("  (+%d)" % x if x > 0 else "  (%d)" % x)
	if D.get("t","") in ["weapon","bow","throw","missile"]:
		o.append("Урон %d%s  ·  %s" % [D.dmg*m,df.call(D.dmg*m,"dmg",.15),{"slash":"режущий","blunt":"дробящий","pierce":"колющий","sonic":"звуковой"}[D.dt]])
		if D.get("reach",0) > 0: o.append("Скорость %.1f  ·  дальность %.1f" % [1.0/D.spd,D.reach])
		if D.get("axe",0) > 0: o.append("Рубит: уровень %d" % D.axe)
		if D.get("pick",0) > 0: o.append("Долбит: уровень %d" % D.pick)
		if D.has("son"): o.append("Звук +%d" % D.son)
	if D.has("bs"): o.append("Удар в спину ×%d" % D.bs)
	if D.get("t","") in ["weapon","bow","missile","ammo"]: o.append("Ступень: %s" % DB.TN[DB.tier(id)])
	if D.get("t","") == "weapon" and D.get("an","") != "chop": o.append("Держи ЛКМ: "+{"stab":"рывок с уколом","great":"круговой взмах","heavy":"удар с двух рук","dual":"вихрь клинков","cast":"луч насквозь"}.get(D.an,"удар, что оглушает вокруг" if D.dt == "blunt" else ("рывок в спину" if D.has("bs") else "сильный удар")))
	if D.has("uniq"): o.append("Именная вещь: второй такой нет")
	if D.get("t","") == "trinket": for tq in [["php","Здоровье +%d"],["psta","Выносливость +%d"]]: if D.has(tq[0]): o.append(tq[1] % D[tq[0]])
	if D.has("per"): o.append("Заряд: %d из %d" % [s.get("ch",0) if s else 0,D.per])
	if D.get("t","") == "food": o.append("Здоровье +%d  ·  силы +%d  ·  %d мин" % [D.hp,D.sta,D.dur/60])
	if D.has("ar"): o.append("Броня %d%s" % [roundi(D.ar*(1+.12*(q-1))),df.call(D.ar*(1+.12*(q-1)),"ar",.12)])
	if D.has("blk"): o.append("Блок %d%s" % [D.blk*m,df.call(D.blk*m,"blk",.15)])
	if D.has("set"): o.append("Полный комплект: броня +12%")
	if D.has("dur") and D.t != "food": var z = s if s else {"id":id,"q":1}; o.append("Прочность %d / %d" % [DB.dur(z),DB.mdur(z)])
	for k in [["cold","Защита от холода"],["hum","Защита от гула"]]: if D.has(k[0]): o.append("%s %d%%" % [k[1],D[k[0]]*100])
	if q > 1: o.append("Качество %d" % q)
	for x in o: v.add_child(Th.lab(x,16,Th.TXT))
	if D.get("d","") != "": var l := Th.lab(D.d,16,Th.DIM); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 260; v.add_child(l)
	return v
func _grid(p: Control, n: int, cols: int, arr: Array[Slot], kind: String, sz := 56) -> void:
	var g := GridContainer.new(); g.columns = cols; g.add_theme_constant_override("h_separation",5); g.add_theme_constant_override("v_separation",5); p.add_child(g)
	for i in n: var s := Slot.new(sz); s.tip = tip; s.kind = kind; s.idx = arr.size(); s.cb = _slot_ev; g.add_child(s); arr.append(s)
# ---------- перенос вещей ----------
func _cell(src: String, i: int):
	if src in ["inv","hand"]: return game.me.inv[i] if i >= 0 else null
	var b: Array = game.S.boxes.get(bkey,[]); return b[i] if i < b.size() else null
func _slot_ev(sl: Slot, e: InputEventMouseButton) -> void:
	var c = _cell(sl.kind,sl.idx)
	if not e.pressed:
		if e.button_index == 1: _release()
		return
	if e.button_index == 1:
		if e.double_click and c and not (wkind == "inv" and tab == 1):
			drag = {}; carry = false; _marks()
			if sl.kind == "inv": game.me.use_slot(sl.idx); dirty = true
			return
		if drag: _drop_on(sl); _marks(); return
		if c == null: return
		if e.alt_pressed: _take(sl, ceili(c.n/2.0)); carry = true; heldn.visible = true; return
		if e.ctrl_pressed: _away(sl); return
		if e.shift_pressed: _quick(sl); return
		_take(sl, c.n)
	elif e.button_index == 3 and c and drag.is_empty(): _take(sl, ceili(c.n/2.0)); carry = true
	elif e.button_index == 2:
		if drag: # по одной штуке
			if carry and (c == null or c.id == _cell(drag.src,drag.i).id):
				_move(drag.src,drag.i,sl.kind,sl.idx,1); drag.n -= 1
				if drag.n <= 0 or _cell(drag.src,drag.i) == null: drag = {}; carry = false
			else: drag = {}; carry = false
			_marks(); return
		if c == null: return
		if sl.kind == "box": _quick(sl)
		elif wkind == "box": _quick(sl)
		else: game.me.use_slot(sl.idx); dirty = true
func _take(sl: Slot, n: int) -> void: drag = {"src":sl.kind,"i":sl.idx,"n":n}; carry = false; dpos = root.get_global_mouse_position(); Snd.play("ui_pick",null,-3); _marks()
func _slot_at() -> Slot:
	var m := root.get_global_mouse_position()
	for a in [invs,boxs,eqs,hot]: for q in a: if is_instance_valid(q) and q.is_visible_in_tree() and q.get_global_rect().grow(2).has_point(m): return q
	return null
func _marks() -> void:
	if drag and _cell(drag.src,drag.i) == null: drag = {}; carry = false
	for a in [invs,boxs,eqs,hot]:
		for q in a:
			if not is_instance_valid(q): continue
			var g: bool = not drag.is_empty() and q.kind == drag.src and q.idx == drag.i; var k := 0
			if drag and (q.idx >= 32 or q.kind == "hand") and not g and drag.src != "box": k = 1 if DB.I[_cell(drag.src,drag.i).id].get("slot","") == q.get_meta("sl","") else 0
			if q.ghost != g or q.ok != k: q.ghost = g; q.ok = k; q.queue_redraw()
var dropz: Array[PanelContainer] = []
func _dropzone() -> void: # пока вещь в руке, по бокам от окна видно, куда её бросить
	var on: bool = win != null and not drag.is_empty() and drag.src == "inv" and heldn.visible and win.get_child_count() > 1
	if on and dropz.is_empty():
		for i in 2:
			var p := PanelContainer.new(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(p); var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(v)
			for q in [["▼",34],["Бросить\nна землю",17]]: var l := Th.lab(q[0],q[1],Color("f0dcb8")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.autowrap_mode = TextServer.AUTOWRAP_WORD if q[1] == 17 else TextServer.AUTOWRAP_OFF; v.add_child(l)
			dropz.append(p)
	for i in dropz.size():
		var z := dropz[i]; z.visible = on
		if on:
			if i == 1:
				var un: Dictionary = game.unmake(drag.i,true); z.set_meta("un",not un.is_empty()); var vb: Node = z.get_child(0); var tx := "Бросить\nна землю"
				if un: tx = "Разобрать\n"+", ".join(un.back.keys().map(func(k): return "%s ×%d" % [DB.nm(k),un.back[k]]))+("" if un.full else "\n(половина)")
				if vb.get_child(1).text != tx: vb.get_child(1).text = tx; vb.get_child(0).text = "✕" if un else "▼"
			var R: Rect2 = win.get_child(1).get_global_rect(); var W: float = root.get_global_rect().size.x; var free: float = R.position.x if i == 0 else W-R.end.x; var w := clampf(free-18,132,230); z.visible = free > 60
			z.size = Vector2(w,minf(420,R.size.y)); z.global_position = Vector2(maxf(6,R.position.x-w-10) if i == 0 else minf(W-w-6,R.end.x+10),R.get_center().y-z.size.y/2); var hov: bool = z.get_global_rect().has_point(root.get_global_mouse_position())
			z.add_theme_stylebox_override("panel",Th.box(Color(.19,.14,.09,.98) if hov else Color(.07,.068,.066,.96),Th.GOLD if hov else Color(.45,.38,.28),8,12))
func _drag_tick() -> void:
	if hdrag and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and win == null and drag: # отпустили мимо панели
		var hq := drag; drag = {}; hdrag = false; if root.get_global_mouse_position().distance_to(dpos) > 8: _throw(hq.i,hq.n)
	if drag and win == null and not hdrag: drag = {}
	if drag:
		var c = _cell(drag.src,drag.i)
		if c == null: drag = {}; carry = false; _marks(); heldn.visible = false; return
		var h: Dictionary = c.duplicate(); h.n = mini(drag.n,c.n); h.e = false; heldn.s = h; heldn.visible = carry or root.get_global_mouse_position().distance_to(dpos) > 5; heldn.position = root.get_local_mouse_position()-Vector2(26,26); heldn.queue_redraw()
	else: heldn.visible = false
	Slot.busy = not drag.is_empty(); _dropzone()
func _drop_on(t: Slot) -> void: hside = t.get_meta("hand","r"); var q := drag; drag = {}; carry = false; if q and not (q.src == t.kind and q.i == t.idx) and not (t.kind == "hand" and q.i == t.idx and q.src != "box"): _move(q.src,q.i,t.kind,t.idx,q.n)
var hside := "r"
func _to_hand(a: String, i: int, _b: String, _j: int) -> void: # положили на ячейку руки: надеть, старое останется в сумке
	var me: Player = game.me
	if a == "box": toast("Сначала возьми вещь из сундука."); Snd.play("ui_fail",null,-8); return
	var s = me.inv[i]; if s == null or i >= 32: return
	var sl: String = DB.I[s.id].get("slot","")
	if hside == "l" and sl != "l": toast("В левую руку берут щит, факел или фонарь."); Snd.play("ui_fail",null,-8); return
	if hside == "r" and sl == "l": hside = "l"
	if sl in ["r","l"]:
		if not s.get("e",false): me.use_slot(i)
	elif sl == "": me.take_in_hand(i)
	else: me.use_slot(i)
	dirty = true
func _throw(i: int, n: int) -> void:
	var me: Player = game.me; var s = me.inv[i]
	if s == null: return
	if n <= 0 or n > s.n: n = s.n
	var ta: float = me.yaw+randf_range(-.8,.8); game.thrown_t = game.tms; Net.ask("drop",[s.id,n,me.position.x+sin(ta)*1.5,me.position.z+cos(ta)*1.5,DB.enc(s)]); s.n -= n; if s.n <= 0: me.inv[i] = null
	me.upd_eq(); dirty = true; Snd.play("swing",null,-10); toast("Брошено: %s%s" % [DB.nm(s.id)," ×%d" % n if n > 1 else ""])
func _move(a: String, i: int, b: String, j: int, n := 0) -> void:
	var me: Player = game.me; var s = _cell(a,i); var t = _cell(b,j)
	if s == null or a == b and i == j: return
	if b == "hand": _to_hand(a,i,b,j); return
	if a == "hand": # снять с руки в выбранную ячейку
		if b == "box": s.e = false; me.unhand(); a = "inv"
		else:
			if s.get("e",false): me.use_slot(i)
			else: me.unhand()
			if j != i and j < 32: if t == null or t.get("e",false) == false: me.inv[j] = s; me.inv[i] = t
			me.upd_eq(); dirty = true; return
	if n <= 0 or n > s.n: n = s.n
	var ES := {32:"ah",33:"ab",34:"al",35:"t"}
	if a == "inv" and b == "inv":
		if j >= 32:
			if DB.I[s.id].get("slot","") != ES[j]: Snd.play("ui_fail",null,-8)
			elif me.broken(s): toast("Сломано. Сначала почини.")
			elif i < 32: me.wear(i)
			dirty = true; return
		if i >= 32:
			if t == null: s.e = false; me.inv[j] = s; me.inv[i] = null; Snd.play("equip",null,-6)
			elif DB.I[t.id].get("slot","") == ES[i]: me.wear(j)
			else: me.wear(i)
			me.upd_eq(); dirty = true; return
		if t and t.id == s.id and DB.I[s.id].st > 1: 
			var k: int = mini_(n,DB.I[s.id].st-t.n); t.n += k; s.n -= k
			if s.n <= 0: me.inv[i] = null
		elif t == null and n < s.n: s.n -= n; me.inv[j] = {"id":s.id,"n":n,"q":s.q}
		else: me.inv[j] = s; me.inv[i] = t
	elif a == "inv":
		var c: Dictionary = s.duplicate(); c.erase("e"); c.n = n; s.n -= n
		if s.n <= 0: me.inv[i] = null
		if t and not (t.id == s.id and DB.I[s.id].st > 1): Net.ask("box_take",[bkey,j])
		Net.ask("box_put",[bkey,c,j])
	elif b == "inv":
		if j < 32: want = j if t == null else -1
		if t and j < 32 and not (t.id == s.id and DB.I[s.id].st > 1): var c: Dictionary = t.duplicate(); c.erase("e"); me.inv[j] = null; want = j; Net.ask("box_take",[bkey,i]); Net.ask("box_put",[bkey,c,i])
		else: Net.ask("box_take",[bkey,i])
	else: Net.ask("box_move",[bkey,i,j])
	Snd.play("ui_drop",null,-3); me.upd_eq(); dirty = true
func _away(sl: Slot) -> void: # Ctrl+клик: вон из сумки. Открыт сундук, значит в сундук, иначе на землю
	var me: Player = game.me; var i := sl.idx; var s = _cell(sl.kind,i)
	if s == null: return
	if sl.kind == "box": want = -1; Net.ask("box_take",[bkey,i]); Snd.play("ui_drop",null,-3); return
	if s.get("e",false): s.e = false
	if wkind == "box": var c: Dictionary = s.duplicate(); c.erase("e"); me.inv[i] = null; me.upd_eq(); Net.ask("box_put",[bkey,c]); Snd.play("ui_drop",null,-3); dirty = true; return
	_throw(i,0)
func _split(e: InputEventMouseButton) -> void: # пачка на курсоре: колесо меняет, сколько в руке
	var c = _cell(drag.src,drag.i)
	if c == null: return
	var n: int = clampi(drag.n+(1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1)*(5 if e.shift_pressed else 1),1,c.n)
	if n != drag.n: drag.n = n; Snd.play("ui_click",null,-14,.06)
func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and win and drag and carry: _split(e); get_viewport().set_input_as_handled()
func _quick(sl: Slot) -> void:
	var me: Player = game.me; var s = _cell(sl.kind,sl.idx)
	if sl.kind == "hand": _move("hand",sl.idx,"inv",sl.idx); return
	if sl.kind == "box": want = -1; Net.ask("box_take",[bkey,sl.idx]); Snd.play("ui_drop",null,-3); return
	if sl.idx >= 32: me.wear(sl.idx); return
	var sq: String = DB.I[s.id].get("slot","")
	if Player.ESLOT.has(sq) or sq in ["r","l"]: me.use_slot(sl.idx); dirty = true; return # доспех, щит, оружие: сразу на место
	for j in (range(0,8) if sl.idx >= 8 else range(8,32)): if me.inv[j] == null: _move("inv",sl.idx,"inv",j); return
static func sort_cells(L: Array, from: int, to := 999) -> void:
	var a := []; to = mini(to,L.size())
	for i in range(from,to):
		var s = L[i]; if s == null: continue
		var st: int = DB.I[s.id].st
		if st > 1:
			for q in a: if q.id == s.id and q.n < st and s.n > 0: var k := mini(s.n,st-q.n); q.n += k; s.n -= k
		if s.n > 0: a.append(s)
	var O := ["weapon","bow","missile","throw","ammo","shield","light","hammer","shovel","scythe","armor","trinket","kit","potion","food","offer","mat"]; var ids := DB.I.keys()
	a.sort_custom(func(x,y): var p: int = O.find(DB.I[x.id].t); var q: int = O.find(DB.I[y.id].t); return p < q or p == q and (ids.find(x.id) < ids.find(y.id) or x.id == y.id and x.n > y.n))
	for i in range(from,to): L[i] = a[i-from] if i-from < a.size() else null
# ---------- снаряжение ----------
func _rune(H: Vector2, me: Player) -> void: # руна возврата: остывает по кругу
	if me.eq("rn").is_empty(): return
	var r := Rect2(H.x*.5+(330 if me.power > 0 else 262),H.y-76,58,58); var l: float = game.home.left(); var ok := l <= 0; hud.draw_style_box(Th.box(Color(.07,.11,.13,.9),Color("7fdcff") if ok else Color(.24,.28,.31),29,0,2),r); hud.draw_texture_rect(Lib.icon("i_rune"),r.grow(-9),false,Color.WHITE if ok else Color(1,1,1,.3)); _key(r.position+Vector2(29,-16),"H",ok)
	if not ok: hud.draw_arc(r.get_center(),27,-PI/2,-PI/2+TAU*(1-l/Home.CD),40,Color("7fdcff"),2.5,true); hud.draw_string(Th.body,r.position+Vector2(0,36),"%d:%02d" % [int(l)/60,int(l)%60] if l >= 60 else str(ceili(l)),HORIZONTAL_ALIGNMENT_CENTER,58,16,Th.TXT)
var bench := 0
func open_station(st: String, id := 0) -> void:
	stf = st; tab = 0; rsel = ""; cat = "all"; bench = id if st == "bench" else 0; var lv: int = game.S.builds[id].get("lv",1) if bench else 1
	_open_inv("craft",{"bench":"Верстак" if lv < 2 else DB.BENCH[lv].n,"forge":"Горн","cauldron":"Котёл","lab":"Лабораторный стол"}[st])
	if bench: var b := Th.btn("Улучшить верстак" if lv < 5 else "Ступени верстака",open_bench); body_.get_meta("tb").add_child(b); if lv < 5 and game.can_pay(DB.BENCH[lv+1].in): b.add_theme_color_override("font_color",Th.GOLD)
func open_bench() -> void: # все ступени сразу: что уже есть, что дальше и что для этого нужно
	var id := bench; if not game.S.builds.has(id): return
	var lv: int = game.S.builds[id].get("lv",1); var v := _win("bench","Ступени верстака",Vector2(860,560)); v.add_child(Th.lab("Ступени открываются по порядку. Если разобрать верстак, вернётся всё, что в него вложено.",15,Th.DIM))
	for k in range(1,6):
		var q: Dictionary = DB.BENCH.get(k,{"n":"Верстак","in":{},"d":"Открывает стройку и простые рецепты."}); var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel",Th.box(Color(.10,.095,.09,.9) if k != lv+1 else Color(.17,.145,.10,.95),Th.GRN if k <= lv else (Th.GOLD if k == lv+1 else Th.LINE),6,10,1)); v.add_child(pc)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation",14); pc.add_child(h); var ic := TextureRect.new(); ic.texture = Lib.icon("b_workbench"+(str(k) if k > 1 else "")); ic.custom_minimum_size = Vector2(72,72); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ic.modulate = Color.WHITE if k <= lv+1 else Color(1,1,1,.45); h.add_child(ic)
		var c := VBoxContainer.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(c); c.add_child(Th.lab("%d. %s%s" % [k,q.n,"   ✓" if k <= lv else ""],19,Th.GRN if k <= lv else (Th.GOLD if k == lv+1 else Th.TXT),true)); var dl := Th.lab(q.d,15,Th.TXT if k <= lv+1 else Th.DIM); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dl.custom_minimum_size.x = 520; c.add_child(dl)
		if k > lv and q.in.size():
			var r := HFlowContainer.new(); r.add_theme_constant_override("h_separation",12); c.add_child(r)
			for m in q.in: var hh := HBoxContainer.new(); var i2 := TextureRect.new(); i2.texture = Lib.icon(m); i2.custom_minimum_size = Vector2(26,26); i2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; hh.add_child(i2); var hv: int = game.total(m); hh.add_child(Th.lab("%s %d/%d" % [DB.nm(m),mini(hv,999),q.in[m]],15,Th.TXT if hv >= q.in[m] else Th.RED)); r.add_child(hh)
		if k == lv+1:
			var b := Th.btn("Улучшить",func():
				if not game.can_pay(q.in): toast("Не хватает материалов."); Snd.play("ui_fail",null,-6); return
				game.pay(q.in); Net.ask("bup",[id,k]); close()); b.disabled = not game.can_pay(q.in); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)
func open_inv() -> void: stf = ""; _open_inv("inv","Снаряжение")
func _open_inv(kind: String, title: String) -> void:
	var v := _win(kind,title,Vector2(1290,640)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",22); v.add_child(h); invs.clear(); eqs.clear(); boxs.clear(); h.add_child(_invcol()); h.add_child(_dollcol()); var r := VBoxContainer.new(); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.custom_minimum_size = Vector2(500,530); h.add_child(r); var tb := HBoxContainer.new(); r.add_child(tb)
	for i in 3: var b := Th.btn(["Рецепты","Опыт","Персонаж"][i],func(): tab = i; _fill_tab()); b.name = "t%d" % i; b.toggle_mode = true; tb.add_child(b)
	body_ = VBoxContainer.new(); body_.size_flags_vertical = Control.SIZE_EXPAND_FILL; r.add_child(body_); body_.set_meta("tb",tb); _fill(); _fill_tab()
func _dollcol() -> Control:
	var me: Player = game.me; var v := VBoxContainer.new(); v.add_theme_constant_override("separation",8); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",6); v.add_child(h); var L := VBoxContainer.new(); var M: Stage = doll if doll else Stage.new(); var Q := VBoxContainer.new(); for c in [L,M,Q]: h.add_child(c)
	for q in [["ah","h_2",L],["ab","b_2",L],["al","l_2",L],["t","t_amul",Q],["rn","i_rune",Q]]:
		var s := Slot.new(58); s.tip = tip; s.kind = "inv"; s.idx = Player.ESLOT[q[0]]; s.hint = q[1]; s.set_meta("sl",q[0]); s.cb = _slot_ev; q[2].add_child(s); eqs.append(s)
	for q in [["r","w_sword_iron"],["l","w_shield_iron"]]: var s := Slot.new(58); s.tip = tip; s.hint = q[1]; s.set_meta("hand",q[0]); s.kind = "hand"; s.set_meta("sl",q[0]); s.cb = _slot_ev; Q.add_child(s); eqs.append(s)
	if doll == null: _doll(M)
	prev = dollp; prev.set_eq(me.eqv.duplicate()); prev.mdl.rotation.y = .35; _dollend(v); return v
var doll: Stage # герой в окне вещей: создаётся один раз, поэтому окно открывается сразу и без пустого кадра
var dollp: Player
func _doll(M: Stage) -> void:
	var me: Player = game.me; doll = M
	M.custom_minimum_size = Vector2(190,340); M.mouse_filter = Control.MOUSE_FILTER_STOP; var sv := M.sv; var cm := Camera3D.new(); cm.fov = 25; sv.add_child(cm); cm.look_at_from_position(Vector3(0,1.15,4.9),Vector3(0,.90,0)); var en := WorldEnvironment.new(); var E := Environment.new(); E.background_mode = Environment.BG_CLEAR_COLOR; E.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.ambient_light_color = Color("8a9cb8"); E.ambient_light_energy = .7; E.tonemap_mode = Environment.TONE_MAPPER_FILMIC; en.environment = E; sv.add_child(en)
	for q in [[Vector3(-35,35,0),1.6,Color(1,.92,.8)],[Vector3(-15,-150,0),1.3,Color(.6,.78,1)]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; sv.add_child(l)
	dollp = Player.new(); prev = dollp; sv.add_child(prev); prev.setup(game,-1,me.info); prev.set_process(false); prev.label.visible = false; prev.set_eq(me.eqv.duplicate()); prev.mdl.rotation.y = .35; prev.lamp.visible = false
	M.gui_input.connect(func(e): if e is InputEventMouseMotion and e.button_mask & 1 and is_instance_valid(prev): prev.mdl.rotation.y += e.relative.x*.012)
func _dollend(v: Control) -> void:
	var t := Th.lab("",16,Th.TXT); t.name = "st"; t.custom_minimum_size.x = 318; t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(t); v.set_meta("st",t); win.set_meta("doll",v); hint(t,"Защита",func(): return ["Броня гасит часть урона: чем сильнее удар, тем меньшую долю.","Холод и гул: насколько одежда защищает от мороза и от станции.","~Полный комплект одного вида даёт ещё 12% брони."])
func _invcol() -> VBoxContainer:
	var l := VBoxContainer.new(); l.add_theme_constant_override("separation",7); l.add_child(Th.lab("Быстрый доступ  1 – 8",15,Th.DIM)); _grid(l,8,8,invs,"inv",50); for i in 8: invs[i].key = str(i+1)
	var h := HBoxContainer.new(); l.add_child(h); var t := Th.lab("Сумка",15,Th.DIM); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(t); h.add_child(Th.btn("Разложить",func(): sort_cells(game.me.inv,8,32); dirty = true,15)); _grid(l,24,8,invs,"inv",50)
	var hb := GridContainer.new(); hb.columns = 2; hb.add_theme_constant_override("h_separation",10); hb.add_theme_constant_override("v_separation",3); l.add_child(hb) # подсказки по клавишам, узким столбиком
	for q in [["Мышь","перетащить или поменять местами"],["Shift+клик","надеть, взять в руки"],["Ctrl+клик","в сундук" if wkind == "box" else "бросить на землю"],["Alt+клик","разделить: колесо, ПКМ по одной"],["ПКМ","надеть, съесть"],["1 – 8","в быстрый доступ"]]: hb.add_child(Th.lab(q[0],14,Color("cdbb95"))); hb.add_child(Th.lab(q[1],14,Th.DIM))
	return l
func _handput(q: Slot): # что в этой руке и где оно лежит
	var me: Player = game.me; var s: Dictionary = me.eq(q.get_meta("hand")); if s.is_empty() and q.get_meta("hand") == "r": s = me.held()
	q.idx = me.inv.find(s) if s else -1; return s if s else null
func _fill() -> void:
	var me: Player = game.me
	for i in invs.size(): if is_instance_valid(invs[i]): invs[i].put(me.inv[i])
	for q in eqs: if is_instance_valid(q): q.put(_handput(q) if q.kind == "hand" else me.inv[q.idx])
	if is_instance_valid(prev) and prev.eqv != me.eqv: prev.set_eq(me.eqv.duplicate())
	if win and win.has_meta("doll"): win.get_meta("doll").get_meta("st").text = "Броня %d%s\nХолод %d%%  ·  Гул %d%%" % [roundi(me.armor()),"  (комплект +12%)" if me.set_n() > 0 else "",minf(1,me.res("cold"))*100,minf(1,me.res("hum"))*100]
	if wkind == "box": var b: Array = game.S.boxes.get(bkey,[]); for i in boxs.size(): boxs[i].put(b[i] if i < b.size() else null)
	_marks(); if wkind in ["inv","craft"] and is_instance_valid(body_) and tab == 0: _fill_tab()
func open_box(k: String) -> void:
	bkey = k; var D: String = (DB.nm(game.S.builds[int(k)].t) if game.S.builds.has(int(k)) else "Сундук") if not k.begins_with("s") else {"chest_old":"Старый сундук","s_crate":"Ящик экспедиции","bag":"Мешок"}.get(game.world.statics[int(k.substr(1))][0],"Тайник"); var v := _win("box",D,Vector2(940,430)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",26); v.add_child(h); invs.clear(); eqs.clear(); boxs.clear(); h.add_child(_invcol()); var r := VBoxContainer.new(); r.add_theme_constant_override("separation",7); h.add_child(r); var own := not k.begins_with("s"); r.add_child(Th.lab(D,15,Th.DIM)); _grid(r,maxi(12,game.S.boxes.get(k,[]).size()),6,boxs,"box",58); var bh := HBoxContainer.new(); r.add_child(bh)
	bh.add_child(Th.btn("Забрать всё",_take_all,16))
	if own:
		bh.add_child(Th.btn("Сложить похожее",_put_same,16))
		bh.add_child(Th.btn("Разложить",func(): Net.ask("box_sort",[bkey]),16))
	_fill()
func _take_all() -> void:
	var b: Array = game.S.boxes.get(bkey,[]); want = -1
	for i in b.size(): if b[i]: Net.ask("box_take",[bkey,i])
func _put_same() -> void:
	var b: Array = game.S.boxes.get(bkey,[])
	for i in range(8,32): var s = game.me.inv[i]; if s and b.any(func(q): return q and q.id == s.id): game.me.inv[i] = null; Net.ask("box_put",[bkey,s])
	dirty = true
func _craft5() -> void:
	for i in 5: if not game.craft(rsel): break
	dirty = true
func _rec_click(sl: Slot, e: InputEventMouseButton) -> void:
	if not e.pressed or e.button_index != 1: return
	if e.double_click and rsel == sl.icon_id: game.craft(rsel); dirty = true; return
	rsel = sl.icon_id; Snd.play("ui_click",null,-6); for c in sl.get_parent().get_children(): c.sel = c == sl; c.queue_redraw()
	_rec_detail(game.stations())
func _fill_tab() -> void:
	var keep := 0; var sc0 = body_.find_child("RS",true,false); if sc0: keep = sc0.scroll_vertical
	for c in body_.get_children(): body_.remove_child(c); c.queue_free()
	for i in 3: body_.get_meta("tb").get_node("t%d" % i).set_pressed_no_signal(i == tab)
	[_tab_rec,_tab_exp,_tab_char][tab].call(keep)
const CATS := [["all","Всё"],["tool","Инструменты"],["arms","Оружие"],["wear","Броня"],["food","Еда и зелья"],["mat","Материалы"]]
func _cat(id: String) -> String:
	var D: Dictionary = DB.I[id]
	if D.t in ["food","potion"]: return "food"
	if D.t in ["armor","trinket","shield"]: return "wear"
	if D.get("axe",0) > 0 or D.get("pick",0) > 0 or D.t in ["hammer","shovel","scythe","light","kit"]: return "tool"
	return "arms" if D.t in ["weapon","bow","ammo","throw","missile"] else "mat"
func _tab_rec(keep: int) -> void:
	var st: Dictionary = game.stations(); var n := []; for k in st: n.append(game.STN[k])
	var ch := HBoxContainer.new(); ch.add_theme_constant_override("separation",4); body_.add_child(ch)
	for c in CATS: var b := Th.btn(c[1],func(): cat = c[0]; _fill_tab(),14); b.toggle_mode = true; b.set_pressed_no_signal(cat == c[0]); ch.add_child(b)
	var fh := HBoxContainer.new(); body_.add_child(fh); var le := LineEdit.new(); le.placeholder_text = "Найти…"; le.text = find; le.size_flags_horizontal = Control.SIZE_EXPAND_FILL; le.add_theme_font_size_override("font_size",15); fh.add_child(le); le.text_changed.connect(func(t): find = t; _rec_grid.call_deferred(st))
	var ob := Th.btn("Могу сделать",func(): only = not only; _fill_tab(),15); ob.toggle_mode = true; ob.set_pressed_no_signal(only); fh.add_child(ob)
	if n.size(): var rb := Th.btn("Починить всё",game.repair_all,15); fh.add_child(rb); fh.add_child(Th.btn("Починить…",soc.fix.bind(-1),15))
	body_.add_child(Th.lab("Рядом: "+(", ".join(n) if n.size() else "ничего, но простое можно сделать и в руках")+(". Материалы берутся и из сундуков рядом: %d" % game.box_n() if game.box_n() > 0 else ""),14,Th.DIM))
	var sc := ScrollContainer.new(); sc.name = "RS"; sc.custom_minimum_size = Vector2(500,196); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; body_.add_child(sc); var g := HFlowContainer.new(); g.name = "RG"; g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_theme_constant_override("h_separation",5); g.add_theme_constant_override("v_separation",5); sc.add_child(g); body_.add_child(HSeparator.new()); var d := VBoxContainer.new(); d.name = "RD"; body_.add_child(d); _rec_grid(st); sc.set_deferred("scroll_vertical",keep)
func _rec_grid(st: Dictionary) -> void:
	var g: Control = body_.find_child("RG",true,false); if g == null: return
	for c in g.get_children(): g.remove_child(c); c.queue_free()
	var L := []; var i := 0
	for id in DB.R:
		if not game.S.recipes.has(id): continue
		var r: Dictionary = DB.R[id]; i += 1; if cat != "all" and _cat(id) != cat or find != "" and not find.to_lower() in DB.nm(id).to_lower(): continue
		if stf != "" and r.at != stf and not (stf in ["forge","cauldron"] and r.at == "fire") and find == "": continue
		var ok: bool = game.can_pay(r.in); var ns: bool = r.at == "" or st.has(r.at); if only and not (ok and ns): continue
		L.append([0 if ok and ns else (1 if ns else 2),i,id])
	L.sort(); if not L.any(func(q): return q[2] == rsel): rsel = L[0][2] if L.size() else ""
	for q in L: var s := Slot.new(56); s.icon_id = q[2]; s.kind = "ex"; s.dim = q[0] > 0; s.sel = q[2] == rsel; s.tip = tip; g.add_child(s); s.cb = _rec_click
	if L.is_empty(): g.add_child(Th.lab("Здесь пока пусто. Новые рецепты приходят из опытов и свитков.",16,Th.DIM))
	_rec_detail(st)
func _rec_detail(st: Dictionary) -> void:
	var d: Control = body_.find_child("RD",true,false); for c in d.get_children(): d.remove_child(c); c.queue_free()
	if rsel == "": return
	var r: Dictionary = DB.R[rsel]; var h := HBoxContainer.new(); h.add_theme_constant_override("separation",18); d.add_child(h); var tp := tip(rsel,null); tp.custom_minimum_size.x = 250; h.add_child(tp); var v := VBoxContainer.new(); h.add_child(v); v.add_child(Th.lab("Где: "+game.STN[r.at]+("   ·   выйдет %d" % r.n if r.n > 1 else ""),15,Th.TXT if r.at == "" or st.has(r.at) else Th.RED))
	for k in r.in: var a := HBoxContainer.new(); var t := TextureRect.new(); t.texture = Lib.icon(k); t.custom_minimum_size = Vector2(28,28); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; a.add_child(t); var hv: int = game.total(k); a.add_child(Th.lab("%s  %d / %d" % [DB.nm(k),hv,r.in[k]],16,Th.TXT if hv >= r.in[k] else Th.RED)); v.add_child(a); var ib: int = game.in_boxes(k); if ib > 0: a.add_child(Th.lab("  в сундуках %d" % ib,13,Th.DIM))
	var hb := HBoxContainer.new(); v.add_child(hb); var can: bool = game.can_pay(r.in) and (r.at == "" or st.has(r.at)); var cb_ := Th.btn("  Создать  ",func(): game.craft(rsel); dirty = true,19); cb_.disabled = not can; hb.add_child(cb_)
	if DB.I[rsel].st > 1: var c5 := Th.btn("×5",_craft5,17); c5.disabled = not can; hb.add_child(c5)
	for i in 36:
		var s = game.me.inv[i]
		if s and s.id == rsel:
			var c: Dictionary = game.up_cost(s); if c.is_empty(): break
			var tx := []; for k in c: tx.append("%s %d/%d" % [DB.nm(k),game.total(k),c[k]])
			var u := Th.lab("Качество %d: %s" % [s.q+1,", ".join(tx)],14,Th.DIM); u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; u.custom_minimum_size.x = 230; v.add_child(u); v.add_child(Th.btn("Улучшить",func(): game.upgrade(i),16)); break
func _tab_exp(_k: int) -> void:
	var t := Th.lab("Нажимай на вещи в сумке, до четырёх разных. Количество подберётся само. Неудача ничего не тратит.",16,Th.DIM); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = 490; body_.add_child(t); var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation",12); body_.add_child(h)
	for i in 4:
		var s := Slot.new(76); s.tip = tip; s.kind = "ex"; s.icon_id = exp_ids[i] if i < exp_ids.size() else ""; s.cb = func(_s,e): if e.pressed and i < exp_ids.size(): exp_ids.remove_at(i); exp_msg = ""; _fill_tab()
		h.add_child(s)
	var b := Th.btn("Попробовать соединить",func():
		var r: Dictionary = game.experiment(exp_ids); exp_msg = r.msg; exp_c = "ok" if r.ok else r.get("c",""); Snd.play("ui_fail" if exp_c == "" else ("think" if exp_c == "warm" else "craft"),null,-3)
		if r.ok: exp_ids.clear()
		if r.ok and not DB.B.has(r.id): rsel = r.id
		dirty = true; _fill_tab(),20); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; body_.add_child(b); var m := Th.lab(exp_msg,20,{"":Th.DIM,"warm":Th.GOLD,"ok":Th.GRN}[exp_c]); m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; m.custom_minimum_size = Vector2(490,54); m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; body_.add_child(m); body_.add_child(Th.lab("Догадки",22,Color("f0dcb8"),true)); var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.custom_minimum_size.y = 200; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; body_.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(l); var H: Array = game.hints()
	if H.is_empty(): l.add_child(Th.lab("Пока тихо. Подбирай новое, мысли придут.",17,Th.DIM))
	for r in H: var q := Th.lab("•  "+r.hint+("   ("+game.STN[r.at]+")" if r.get("at","") != "" else ""),17,Th.TXT); q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; q.custom_minimum_size.x = 480; l.add_child(q)
func _tab_char(_k: int) -> void:
	var me: Player = game.me; body_.add_child(Th.lab(me.info.name+"  ·  "+DB.TRAITS[me.info.trait][0],26,me.info.col.lightened(.3),true)); body_.add_child(Th.lab(DB.TRAITS[me.info.trait][1],16,Th.DIM))
	for k in DB.SK: var h := HBoxContainer.new(); var l := Th.lab(DB.SK[k],18); l.custom_minimum_size.x = 170; h.add_child(l); var pb := ProgressBar.new(); pb.custom_minimum_size = Vector2(240,14); pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER; pb.show_percentage = false; var lv := me.skill(k); pb.max_value = pow(lv+1,2)*3-lv*lv*3; pb.value = me.skills[k]-lv*lv*3; pb.add_theme_stylebox_override("background",Th.box(Color(0,0,0,.5),Th.LINE,4,0)); pb.add_theme_stylebox_override("fill",Th.box(Th.GOLD,Color.TRANSPARENT,4,0)); h.add_child(pb); h.add_child(Th.lab("  %d" % lv,18,Th.GOLD)); body_.add_child(h); hint(h,"%s: уровень %d" % [DB.SK[k],lv],func(): var q: Array = DB.sk_text(k,me.skill(k)); return ["Сейчас: "+q[0][0].to_lower(),"Сейчас: "+q[0][1].to_lower(),"Дальше: "+q[1][0].to_lower(),"~До следующего уровня: %d%%" % int(100.0*pb.value/pb.max_value),"~"+DB.SK_HOW[k]])
	var s1 := Th.lab("Повержено %d  ·  пробуждений %d  ·  пройдено %.1f км  ·  создано %d" % [me.stats.kills,me.stats.deaths,me.stats.dist/1000,me.stats.crafted],15,Th.DIM); body_.add_child(s1); var pw := []; for i in range(1,6): if game.S.flags.has("boss%d" % i): pw.append(i)
	if pw.size(): body_.add_child(Th.lab("Отзвуки [Q]",22,Color("f0dcb8"),true))
	for i in pw: var b := Th.btn(DB.POWERS[i][0]+": "+DB.POWERS[i][1],func(): me.power = i; _fill_tab(),15); b.toggle_mode = true; b.set_pressed_no_signal(me.power == i); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; body_.add_child(b)
func show_build(_on: bool) -> void: pass
func open_build() -> void:
	var v := _win("build","Стройка",Vector2(720,520)); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(680,450); v.add_child(sc); var l := VBoxContainer.new(); sc.add_child(l); var cats := {}
	for id in DB.B: if game.S.kb.has(id): var c: String = DB.B[id].cat; if not cats.has(c): cats[c] = []
	for id in DB.B: if game.S.kb.has(id): cats[DB.B[id].cat].append(id)
	for c in ["Быт","Станки","Дом","Уют","Двор","Скот","Защита"]:
		if not cats.has(c): continue
		l.add_child(Th.lab(c,20,Th.GOLD,true)); var g := HFlowContainer.new(); g.custom_minimum_size.x = 660; l.add_child(g)
		for id in cats[c]:
			var s := Slot.new(74); s.icon_id = id; s.dim = not game.can_pay(DB.B[id].in); s.sel = id == game.btype; s.tip = func(i,_s):
				var t := tip(i,null)
				for k in DB.B[i].in: t.add_child(Th.lab("%s  %d / %d" % [DB.nm(k),game.total(k),DB.B[i].in[k]],16,Th.TXT if game.total(k) >= DB.B[i].in[k] else Th.RED))
				return t
			s.cb = func(_s,e): if e.pressed: game.set_btype(id); close()
			g.add_child(s)
	if not game.S.kb.has("b_wall"): l.add_child(Th.lab("Верстак откроет стены, полы и многое другое.",17,Th.DIM))
func open_map() -> void:
	_win("map","",Vector2(100,100)).get_parent().visible = false; foc = Vector2(game.me.position.x,game.me.position.z); mz = 1.0; exptex.update(_fog2()); win.get_child(0).mouse_filter = Control.MOUSE_FILTER_IGNORE; win.draw.connect(func(): _draw_map(win,Rect2(Vector2.ZERO,win.size),foc,mz,true); win.draw_string_outline(Th.body,Vector2(30,win.size.y-28),"Тяни мышью · колесо: масштаб · ПКМ: метка для всех · M: закрыть",HORIZONTAL_ALIGNMENT_LEFT,-1,17,6,Color(0,0,0,.8)); win.draw_string(Th.body,Vector2(30,win.size.y-28),"Тяни мышью · колесо: масштаб · ПКМ: метка для всех · M: закрыть",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Th.TXT)); win.get_child(0).visible = false
	win.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask & 1: foc -= e.relative/(mz*.5)
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == 4: mz = minf(3,mz*1.15)
			if e.button_index == 5: mz = maxf(.7,mz/1.15)
			if e.button_index == 1 and e.ctrl_pressed and dev.ok(): var dw: Vector2 = (e.position-win.size/2)/(mz*.5)+foc; dev.tp(dw.x,dw.y); return
			if e.button_index == 2: var w: Vector2 = (e.position-win.size/2)/(mz*.5)+foc; Net.ask("ping",[w.x,w.y]))
var jalt := ""
func journal() -> void:
	var v := _win("jour","Журнал",Vector2(1000,600)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",20); v.add_child(h); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(320,500); h.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(l); var r := VBoxContainer.new(); r.custom_minimum_size = Vector2(600,500); h.add_child(r)
	var AL := Game.OFF.keys().filter(func(k): return game.S.flags.has("alt_"+k))
	if AL.size(): l.add_child(Th.lab("Алтари",18,Th.DIM))
	for k in AL: var ab := Th.btn(DB.story.places.get(k,k)+("  ✓" if game.S.flags.has(Game.OFF[k][1]) else ""),func(): jalt = k; tab_note = ""; journal(),17); ab.alignment = HORIZONTAL_ALIGNMENT_LEFT; ab.custom_minimum_size.x = 300; ab.toggle_mode = true; ab.set_pressed_no_signal(jalt == k and tab_note == ""); l.add_child(ab)
	l.add_child(Th.lab("Записи %d / %d" % [game.S.notes.size(),DB.story.notes.size()],18,Th.DIM))
	if game.S.notes.is_empty(): l.add_child(Th.lab("Пусто. Пока.",17,Th.DIM))
	for i in range(game.S.notes.size()-1,-1,-1): var id: String = game.S.notes[i]; var b := Th.btn(DB.story.notes[id].title,func(): tab_note = id; journal(),17); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.x = 300; b.toggle_mode = true; b.set_pressed_no_signal(tab_note == id); l.add_child(b)
	if tab_note != "": _note_body(r,tab_note,580)
	elif tab_note == "" and jalt != "": r.add_child(Th.lab(DB.story.places.get(jalt,"Алтарь"),26,Th.GOLD,true)); r.add_child(Th.lab("Алтарь просит:",17,Th.DIM)); _offer_view(r,jalt)
	else: r.add_child(Th.lab(DB.story.quests[game.S.stage].t,26,Th.GOLD,true)); var q := Th.lab(DB.story.quests[game.S.stage].h,19); q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; q.custom_minimum_size.x = 580; r.add_child(q)
func _note_body(p: Control, id: String, w: float) -> void:
	var q: Dictionary = DB.story.notes[id]; p.add_child(Th.lab(q.title,26,Th.GOLD,true)); var t := Th.lab(q.t.replace("{NAME}",game.me.info.name),20,Color("ded4bd")); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = w; p.add_child(t); if q.vo: p.add_child(Th.btn("▶  Прослушать",func(): Snd.hush_up(); Snd.say(q.vo)))
func note(id: String) -> void:
	var v := _win("note","",Vector2(620,240)); _note_body(v,id,580); v.add_child(Th.btn("Закрыть  [E]",close)); Snd.play("page"); var q: Dictionary = DB.story.notes[id]
	if q.vo: Snd.say(q.vo)
func open_ways() -> void:
	var v := _win("ways","Камни-пути",Vector2(420,300)); v.add_child(Th.lab("Камень помнит дорогу к другим.",17,Th.DIM)); var go := func(x: float, z: float): close(); Snd.play("teleport"); over.color.a = 0; var tw := create_tween(); tw.tween_property(over,"color",Color(.8,.93,1,1),.7); tw.tween_callback(func(): game.me.position = Vector3(x,game.gy(x,z),z); game.me.fx["safe"] = 4.0; game.cam_snap(); game.world.update_view(game.me.position)); tw.tween_interval(.4); tw.tween_property(over,"color",Color(.8,.93,1,0),.9)
	if game.boss: v.add_child(Th.lab("Пока он рядом, камень молчит.",18,Th.RED)); return
	for k in game.S.ways: 
		for s in game.world.info.st: if s[4] == "way" and s[5] == k: v.add_child(Th.btn(DB.story.places.get(k,"Бункер"),func(): go.call(s[1]+1.6,s[2]+1.6)))
	var n := 0
	for id in game.S.builds: var b: Dictionary = game.S.builds[id]; if b.t == "b_waystone": n += 1; v.add_child(Th.btn("Свой камень %d" % n,func(): go.call(b.x+1.4,b.z+1.4)))
func pause() -> void:
	var v := _win("pause","Пауза",Vector2(480,300)); get_tree().paused = multiplayer.get_peers().is_empty(); v.add_child(Th.btn("Продолжить",close)); v.add_child(Th.btn("Пропустить обучение" if tut.on() else "Пройти обучение",func(): (tut.stop() if tut.on() else tut.start()); close(),16)); if Net.is_host(): var dh := HBoxContainer.new(); v.add_child(dh); dh.add_child(Th.lab("Сложность  ",17)); for i in 3: var b := Th.btn(Main.DIFF[i][0],func(): pass,16); b.toggle_mode = true; b.set_pressed_no_signal(game.diff == i); b.tooltip_text = Main.DIFF[i][1]+"\n— "+"\n— ".join(PackedStringArray(Main.DIFF[i][2])); b.pressed.connect(func(): Net.all("diff",[i]); for j in 3: dh.get_child(j+1).set_pressed_no_signal(j == i)); dh.add_child(b)
	settings(v)
	if Net.is_host() and multiplayer.multiplayer_peer is ENetMultiplayerPeer: v.add_child(Th.lab({"":"Открываю порт на роутере…","ok":"Друзья заходят по адресу:  %s" % Net.ip_ext,"fail":"Роутер не открыл порт. Radmin VPN или проброс UDP 27474."}[Net.up],16,Th.GOLD))
	if Net.ip_ext != "": v.add_child(Th.btn("Скопировать адрес",func(): DisplayServer.clipboard_set(Net.ip_ext)))
	v.add_child(Th.lab("WASD ход · Shift бег · Ctrl красться · Пробел кувырок · ЛКМ удар · ПКМ блок\nдержи Alt и веди мышь: осмотреться · E действие, верстак, горн · держи ЛКМ: сильный удар · F фляга · G или колёсико: метки, фразы, жесты · R прошлое оружие · Tab вещи и крафт · B молот · M карта · J журнал\nQ отзвук · T чат · V метка · колесо: камера",15,Th.DIM)); v.add_child(Th.btn("Сохранить и выйти в меню",func(): game.save(); game.get_parent().to_menu("")))
const GO := [["scale","Чёткость",[[60,"60%"],[70,"70%"],[80,"80%"],[90,"90%"],[100,"100%"]],"Картинка рисуется мельче и растягивается. Самый верный способ поднять кадры.","Очень тяжёлое"],
	["shadow","Тени",[[0,"нет"],[1,"простые"],[2,"хорошие"],[3,"чёткие"]],"Тени от солнца, луны и молний.","Тяжёлое"],
	["soft","Мягкие края теней",[[0,"нет"],[1,"да"]],"Чем дальше тень от предмета, тем она размытее.","Среднее"],
	["lights","Тени от огней",[[0,"нет"],[1,"1"],[2,"2"],[3,"3"],[4,"4"],[5,"5"]],"Сколько ближних костров и фонарей отбрасывают живую тень. Видно ночью.","Среднее"],
	["fog","Объёмный туман",[[0,"нет"],[1,"да"],[2,"плотнее"]],"Лучи солнца в дымке, туман у земли.","Среднее"],
	["refl","Отражения",[[0,"нет"],[1,"да"],[2,"лучше"]],"Берега и огни отражаются в воде и лужах. Заметно только у воды и в дождь.","Тяжёлое"],
	["gi","Цветные отсветы",[[0,"нет"],[1,"да"]],"Цвет предмета ложится на соседние. Разница едва видна, а стоит дорого.","Очень тяжёлое"],
	["ao","Затенение щелей",[[0,"нет"],[1,"да"],[2,"лучше"]],"Мягкая темнота под камнями и у стен. Даёт объём.","Среднее"],
	["cur","Курсор",[[1,"игровой"],[0,"системный"]],"Игровой рисует сама игра: он движется так же плавно, как картинка. Системный может дёргаться, когда видеокарта занята.",""],
	["aa","Сглаживание",[[0,"нет"],[1,"×2"],[2,"×4"]],"Убирает лесенку на краях.","Среднее"],
	["grass","Трава",[[35,"мало"],[70,"средне"],[100,"густо"]],"Сколько травинок вокруг.","Среднее"],
	["part","Капли и снег",[[0,"мало"],[1,"средне"],[2,"много"]],"Сколько частиц в дождь и метель.","Лёгкое"],
	["glow","Свечение",[[0,"нет"],[1,"да"]],"Ореол у огня и кристаллов.","Лёгкое"],
	["cap","Предел кадров",[[0,"нет"],[60,"60"],[90,"90"],[120,"120"],[144,"144"]],"Держит видеокарту прохладнее и тише.","Помогает"],
	["vsync","Вертикальная синхронизация",[[0,"нет"],[1,"да"]],"Без неё картинка может рваться по горизонтали, зато отклик быстрее.",""],
	["auto","Убавлять самой при низких кадрах",[[0,"нет"],[1,"да"]],"Если кадров меньше 29, игра снимет самое дорогое и скажет что.",""],
	["steps","Звук шагов",[[1,"мягкая трава"],[2,"сухая трава"],[3,"земля"],[4,"самый тихий"]],"Как звучат шаги по траве и земле. Поменял и сразу пройдись.",""],
	["fps","Показывать кадры",[[0,"нет"],[1,"да"]],"Число кадров в секунду в углу экрана.",""],
	["arc","Линия полёта стрелы",[[0,"нет"],[1,"да"]],"Точки показывают, куда упадёт стрела.",""]]
static func settings(v: Control, back = null) -> void:
	for q in [["Master","Общая громкость"],["Music","Музыка"],["Sfx","Звуки"],["Amb","Окружение"],["Voice","Голоса"]]:
		var h := HBoxContainer.new(); var l := Th.lab(q[1],17); l.custom_minimum_size.x = 170; h.add_child(l); var s := HSlider.new(); s.max_value = 1; s.step = .02; s.value = Snd.vol[q[0]]; s.custom_minimum_size = Vector2(240,20); s.focus_mode = Control.FOCUS_NONE; s.value_changed.connect(func(x): Snd.vol[q[0]] = x; Snd.apply(); Main.save_cfg()); h.add_child(s); v.add_child(h)
	var hb := HBoxContainer.new(); v.add_child(hb); hb.add_child(Th.btn("Графика подробно…",func(): graphics(back),17)); hb.add_child(Th.btn("Полный экран / окно",func(): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_WINDOWED); Main.save_cfg(),17))
static func graphics(_b = null) -> void: # отдельное окно поверх любого меню
	var cl := TopWin.new(); Main.me_.add_child(cl); var bg := ColorRect.new(); bg.color = Color(0,0,0,.45); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.theme = Th.make(); cl.add_child(bg); var p := PanelContainer.new(); p.set_anchors_and_offsets_preset(Control.PRESET_CENTER); p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH; p.custom_minimum_size = Vector2(860,0); bg.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation",1); p.add_child(v)
	var tt := HBoxContainer.new(); v.add_child(tt); var tl := Th.lab("Графика",28,Color("f0dcb8"),true); tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tt.add_child(tl); tt.add_child(Th.btn("  ×  ",cl.shut,20))
	var ph := HBoxContainer.new(); v.add_child(ph); var pl := Th.lab("Готовый набор",17); pl.custom_minimum_size.x = 300; ph.add_child(pl); var pb := []; var all := {}; var ds := Th.lab("Наведи мышь на строку: здесь появится, что она меняет.",16,Th.DIM); ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; ds.custom_minimum_size = Vector2(820,46)
	var ref := func():
		for i in 4: pb[i].set_pressed_no_signal(Main.gq == i)
		for k in all: for q in all[k]: q[1].set_pressed_no_signal(Main.G[k] == q[0])
	for i in 4: var b := Th.btn(["Низкая","Средняя","Высокая","Ультра"][i],func(): Main.gfx(i); ref.call(),16); b.toggle_mode = true; ph.add_child(b); pb.append(b)
	v.add_child(HSeparator.new())
	for o in GO:
		var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_STOP; v.add_child(h); var l := Th.lab(o[1],16); l.custom_minimum_size.x = 300; h.add_child(l); all[o[0]] = []; h.add_theme_constant_override("separation",4)
		for q in o[2]: var b := Th.btn(q[1],func(): Main.gset(o[0],q[0]); ref.call(),14); b.toggle_mode = true; b.mouse_filter = Control.MOUSE_FILTER_PASS; h.add_child(b); all[o[0]].append([q[0],b])
		h.mouse_entered.connect(func(): ds.text = o[3]+("" if o[4] == "" else "   Нагрузка: "+o[4].to_lower()+"." if o[4] != "Помогает" else "   Снижает нагрузку."))
	v.add_child(HSeparator.new()); v.add_child(ds); ref.call()
func death(on: bool) -> void:
	if on: close(); banner("ТИШИНА","Всё, что не надето, осталось там. Метка на карте."); create_tween().tween_property(over,"color",Color(0,0,0,.93),4.5).set_delay(1.8)
	else: create_tween().tween_property(over,"color",Color(0,0,0,0),1.6)
func fade_wake() -> void: over.color = Color(0,0,0,1); create_tween().tween_property(over,"color",Color(0,0,0,0),2.5); toast("Утро. Ты выспался.","skill"); game.save()
func intro() -> void:
	over.color = Color(0,0,0,1); var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; root.add_child(v); v.add_theme_constant_override("separation",22); var tw := create_tween(); itw = tw; tw.tween_interval(.8)
	for s in DB.story.intro: var l := Th.lab(s,28,Color("d9cfb9"),true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.modulate.a = 0; v.add_child(l); tw.tween_property(l,"modulate:a",1.0,1.2); tw.tween_interval(1.6)
	tw.tween_property(v,"modulate:a",0.0,1.2); tw.tween_property(over,"color",Color(0,0,0,0),3.0); tw.tween_callback(v.queue_free); tw.tween_callback(func(): banner("ТИШЬ","Южный берег"))
func choice() -> void:
	if game.S.stage != 15: return
	var c: Dictionary = DB.story.choice; var v := _win("choice","",Vector2(620,260)); var l := Th.lab(c.q,23,Color("ded4bd"),true); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 580; v.add_child(l); v.add_child(Th.btn(c.a,func(): close(); Net.ask("choice",["a"]),22)); v.add_child(Th.btn(c.b,func(): close(); Net.ask("choice",["b"]),22)); v.add_child(Th.btn("Ещё подумать",close))
func ending(k: String) -> void:
	close(); game.ended = true; Snd.play("bell_big",null,6); Snd.hush_up(); Snd.music("ending",2.0); over.color = Color(1,1,1,0) if k == "a" else Color(0,0,0,0); var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BOTH; v.modulate.a = 0; root.add_child(v); var c := Color("2a2620") if k == "a" else Color("e9dfc8")
	var t := Th.lab(DB.story.end[k],64,c,true); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(t); var nm := []; for p in game.players: nm.append(game.players[p].info.name)
	var s := Th.lab("%s\n\nДней на острове: %d   ·   Пробуждений: %d   ·   Записей найдено: %d из %d\n\nТИШЬ" % [", ".join(nm),game.day(),game.S.deaths+1,game.S.notes.size(),DB.story.notes.size()],24,c); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(s); var a := over.color; a.a = 1; var tw := create_tween(); tw.tween_property(over,"color",a,4.0); tw.tween_callback(func(): Snd.say("e1" if k == "a" else "e2")); tw.tween_interval(28.0); tw.tween_property(v,"modulate:a",1.0,2.0); tw.tween_interval(14.0); tw.tween_property(v,"modulate:a",0.0,2.0); tw.tween_callback(v.queue_free); a.a = 0; tw.tween_property(over,"color",a,4.0); tw.tween_callback(func(): game.ended = false; toast("Остров остаётся вашим. Можно играть дальше.","quest"))

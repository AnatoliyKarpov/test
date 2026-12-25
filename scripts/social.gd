class_name Social extends Control
# Общение: колесо (G или колёсико мыши), метки по смыслу над миром, фразы и жесты, передача вещи из рук в руки
const PING := [
	["Сюда!","Сюда","6fd0ff","here"],
	["Опасно!","Опасно","ff6a4a","warn"],
	["Нашёл!","Находка","ffd86a","find"],
	["Помоги!","Нужна помощь","ff9ad0","help"]]
const SAY := [
	["Привет!","em_wave",1.7],["За мной!","em_call",1.6],["Жди здесь","em_point",1.5],["Спасибо!","em_bow",1.6],["Да","em_nod",1.0],
	["Нет","em_no",1.2],["Уходим!","em_call",1.2],["Ха-ха!","em_laugh",2.0],["Ура!","cheer",1.6],["Молодец!","em_clap",1.8],["Танец","em_dance",4.8],["Присядем?","sit",0.0]]
var game
var ui
var on := false
var org := Vector2.ZERO
var pick := -1            # 0..3 метки, 10.. фразы
var aim0 := Vector3.ZERO
var op := 0.0
func _init(g, u) -> void:
	game = g; ui = u; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
func open() -> void:
	if on or ui.win or game.me.dead_t > 0 or game.me.sleeping: return
	on = true; pick = -1; op = 0; aim0 = game.aim; org = get_local_mouse_position(); hold = 0.0; Snd.play("ui_open",null,-8)
func shut() -> void:
	if not on: return
	on = false; queue_redraw()
	if pick < 0: return
	if pick < 10: mark(pick,aim0)
	else: say(pick-10)
func quick() -> void: # V: метка сама понимает, на что ты смотришь
	var q := look(game.aim); mark(q[0],game.aim)
func look(p: Vector3) -> Array: # что под прицелом: [вид метки, подпись]
	var b := 3.2; var nm := ""
	for k in game.mobs: var m = game.mobs[k]; var d: float = Vector2(m.position.x-p.x,m.position.z-p.z).length()-m.def.r; if not m.dead and m.def.ai not in ["flee","bird"] and d < b: b = d; nm = DB.mob_name(m.type)
	if nm != "": return [1,nm]
	b = 2.4
	for k in game.mobs: var m = game.mobs[k]; var d: float = Vector2(m.position.x-p.x,m.position.z-p.z).length()-m.def.r; if not m.dead and m.def.ai in ["flee","bird"] and d < b: b = d; nm = DB.mob_name(m.type)
	if nm != "": return [2,nm]
	b = 2.0
	for k in game.drops: var D: Dictionary = game.drops[k]; var o = D.get("p",null); if o is Vector3: var d := Vector2(o.x-p.x,o.z-p.z).length(); if d < b: b = d; nm = DB.nm(D.id)
	for i in game.world.near_props(p,2.2): var t: String = game.world.ptype(i); if DB.TAKE.has(t): var d := Vector2(game.world.px[i*2]-p.x,game.world.px[i*2+1]-p.z).length(); if d < b: b = d; nm = DB.TAKE_N[t]
	return [2,nm] if nm != "" else [0,""]
func mark(k: int, p: Vector3) -> void:
	var q := look(p); var t: String = q[1] if q[0] == k else ""; if k == 3: p = game.me.position
	Net.ask("mark",[k,p.x,p.z,t]); if game.me.vel.length() < .6 and k != 3: game.me.yaw = atan2(p.x-game.me.position.x,p.z-game.me.position.z)
	game.me.emote("em_wave" if k == 3 else "em_point",1.3)
func say(i: int) -> void:
	var q: Array = SAY[i]
	if q[1] == "sit": game.me.sit = true
	else: game.me.emote(q[1],q[2])
	Net.ask("phr",[i])
func on_say(pid: int, i: int) -> void:
	var p = game.players.get(pid); if p == null: return
	if SAY[i][0] != "Танец": bubble(p,SAY[i][0],Color("fff2d8"))
	if SAY[i][0] != "Танец": ui.chat_line(p.info.name,SAY[i][0])
	if SAY[i][1] == "em_clap" or SAY[i][1] == "cheer": Snd.play("clap",p.position,-4,.05,30)
	elif SAY[i][1] == "em_dance": Snd.play("dance",p.position,-4,.02,34)
	else: Snd.play("cloth",p.position,-10,.12,18)
func on_mark(pid: int, k: int, x: float, z: float, t: String) -> void:
	var p = game.players.get(pid); var c := Color(PING[k][2]); var nm: String = p.info.name if p else ""
	game.pings = game.pings.filter(func(g): return not (g.size() > 6 and g[6] == pid)); game.pings.append([x,z,t if t != "" else PING[k][1],c,14.0 if k != 3 else 22.0,k,pid,nm])
	Snd.play("ping_"+PING[k][3],null,-9); ui.chat_mark(nm,String(p.info.col.to_html(false)) if p else "ffffff",PING[k][0].trim_suffix("!").trim_suffix("."),t,PING[k][2])
	game.fx.ring(Vector3(x,game.gy(x,z)+.05,z),2.2,c,1.1); game.fx.ring(Vector3(x,game.gy(x,z)+.05,z),1.1,c,.7)
	if p: bubble(p,PING[k][0] if t == "" else "%s %s" % [PING[k][0],t],c.lightened(.35))
func bubble(p: Node3D, t: String, c: Color) -> void:
	var o = p.get_node_or_null("bub"); if o: o.name = "x"; o.queue_free()
	var l := Label3D.new(); l.name = "bub"; l.text = t; l.font = Th.body; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.font_size = 54; l.pixel_size = .0072; l.outline_size = 16; l.outline_modulate = Color(0,0,0,.85); l.modulate = c; l.render_priority = 5; l.outline_render_priority = 4; l.position.y = 2.35 if not p.label.visible else 2.62; p.add_child(l); l.scale = Vector3.ONE*.4
	var tw := l.create_tween(); tw.tween_property(l,"scale",Vector3.ONE,.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_interval(2.4); tw.tween_property(l,"modulate:a",0.0,.5); tw.parallel().tween_property(l,"outline_modulate:a",0.0,.5); tw.tween_callback(l.queue_free)
var hold := 0.0
var RC := []              # [Rect2, номер выбора, клавиша] на этот кадр
func _process(d: float) -> void:
	if on:
		op = minf(1,op+d*8); hold += d
		if ui.win or game.me.dead_t > 0: on = false
		elif not get_meta("rt",false) and hold > .32 and get_meta("kd",false) and not Input.is_physical_key_pressed(KEY_G): if pick >= 0: shut() # держал и отпустил над кнопкой: тоже выбор
		if not Input.is_physical_key_pressed(KEY_G): set_meta("kd",false)
	queue_redraw()
func _input(e: InputEvent) -> void: # G открывает, щелчок или цифра выбирает, G, Esc или правая кнопка закрывает; колёсико сразу ставит метку
	if game == null or game.me == null: return
	if not on:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_MIDDLE and not ui.modal() and not ui.on_bar() and game.me.dead_t <= 0: quick(); get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == 1 and pick >= 0: shut()
		elif e.button_index in [1,2]: on = false; Snd.play("ui_close",null,-8)
		else: return
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		var k: int = e.physical_keycode
		if k == KEY_ESCAPE or k == KEY_G: on = false; Snd.play("ui_close",null,-8); get_viewport().set_input_as_handled(); return
		for q in RC: if q[2] == k: pick = q[1]; shut(); get_viewport().set_input_as_handled(); return
func _glyph(p: Vector2, k: int, s: float, c: Color) -> void:
	match k:
		0: draw_colored_polygon([p+Vector2(-.62,-.38)*s,p+Vector2(.62,-.38)*s,p+Vector2(0,.66)*s],c); draw_colored_polygon([p+Vector2(-.24,-.8)*s,p+Vector2(.24,-.8)*s,p+Vector2(.24,-.3)*s,p+Vector2(-.24,-.3)*s],c)
		1: draw_colored_polygon([p+Vector2(-.19,-.78)*s,p+Vector2(.19,-.78)*s,p+Vector2(.11,.22)*s,p+Vector2(-.11,.22)*s],c); draw_circle(p+Vector2(0,.56)*s,.17*s,c)
		2:
			var P := PackedVector2Array()
			for i in 10: P.append(p+Vector2.from_angle(i*TAU/10-PI/2)*s*(.82 if i%2 == 0 else .36))
			draw_colored_polygon(P,c)
		3: draw_rect(Rect2(p-Vector2(.18,.68)*s,Vector2(.36,1.36)*s),c); draw_rect(Rect2(p-Vector2(.68,.18)*s,Vector2(1.36,.36)*s),c)
func _txt(p: Vector2, t: String, z: int, c: Color) -> void:
	var w := Th.body.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x; draw_string_outline(Th.body,p-Vector2(w/2,0),t,HORIZONTAL_ALIGNMENT_LEFT,-1,z,6,Color(0,0,0,.9*c.a)); draw_string(Th.body,p-Vector2(w/2,0),t,HORIZONTAL_ALIGNMENT_LEFT,-1,z,c)
func _draw() -> void:
	_marks()
	if not on: return
	var m := get_local_mouse_position(); var e := 1-(1-op)*(1-op); var W := 830.0; var o := Vector2(size.x/2-W/2,size.y-404+18*(1-e)); if not get_meta("rt",false): pick = -1
	RC.clear(); draw_style_box(Th.box(Color(.05,.05,.055,.90*e),Color(Th.GOLD,.35*e),8,0,1),Rect2(o,Vector2(W,252)))
	draw_string(Th.body,o+Vector2(18,26),"Метка на то, куда смотришь",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(Th.DIM,e)); draw_string(Th.body,o+Vector2(18,124),"Сказать",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(Th.DIM,e)); draw_string(Th.body,o+Vector2(W-330,26),"щелчок или клавиша · [G] закрыть",HORIZONTAL_ALIGNMENT_RIGHT,312,15,Color(Th.DIM,e))
	var KN := ["1","2","3","4","5","6","7","8","9","0","","","","","",""]; var KC := [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9,KEY_0,-1,-1,-1,-1,-1,-1]
	for i in 4:
		var R := Rect2(o+Vector2(16+i*201,38),Vector2(195,58)); var h := R.has_point(m); if h: pick = i
		RC.append([R,i,KC[i]]); h = pick == i; var k := Color(PING[i][2]); draw_style_box(Th.box(Color(k,.20*e) if h else Color(.10,.10,.10,.95*e),Color(k,(1.0 if h else .45)*e),7,0,2),R); draw_circle(R.position+Vector2(32,29),20,Color(.04,.04,.045,e)); _glyph(R.position+Vector2(32,29),i,12.0,Color(k,e)); draw_string(Th.body,R.position+Vector2(62,36),PING[i][0],HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color(Th.TXT,e)); draw_string(Th.body,R.position+Vector2(177,18),KN[i],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(Th.DIM,e))
	for i in SAY.size():
		var R := Rect2(o+Vector2(16+(i%6)*133.6,136+(i/6)*52),Vector2(129,46)); var h := R.has_point(m); if h: pick = 10+i
		RC.append([R,10+i,KC[4+i]]); h = pick == 10+i; draw_style_box(Th.box(Color(.30,.24,.14,.97*e) if h else Color(.10,.10,.10,.95*e),Color(Th.GOLD,(1.0 if h else .25)*e),7,0,2),R); draw_string(Th.body,R.position+Vector2(0,29),SAY[i][0],HORIZONTAL_ALIGNMENT_CENTER,129,18,Color("fff0cf") if h else Color(Th.TXT,e)); if KN[4+i] != "": draw_string(Th.body,R.position+Vector2(115,14),KN[4+i],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(Th.DIM,e))
func _marks() -> void: # метки видно прямо в мире, а за краем экрана показывает стрелка
	var cam: Camera3D = game.get_viewport().get_camera_3d(); if cam == null or ui.win: return
	var sc: Vector2 = size/Vector2(game.get_viewport().get_visible_rect().size)
	for g in game.pings:
		if g.size() < 8: continue
		var wp := Vector3(g[0],game.gy(g[0],g[1])+1.1,g[1]); var back := cam.is_position_behind(wp); var p: Vector2 = cam.unproject_position(wp)*sc; var a := clampf(g[4]*.8,0,1); var c := Color(g[3],a); var R := Rect2(Vector2(58,70),size-Vector2(116,220)); var d := Vector2(g[0]-game.me.position.x,g[1]-game.me.position.z).length()
		if back: p = size-p
		var out := back or not R.has_point(p); var q := p
		if out:
			var o := size/2; var v := (p-o).normalized(); var k := minf((R.size.x/2)/maxf(.001,absf(v.x)),(R.size.y/2)/maxf(.001,absf(v.y))); q = R.get_center()+v*k; if q.x > size.x-250 and q.y < 290: q.y = 290.0
			var s := v.orthogonal(); draw_colored_polygon([q+v*36,q+v*20+s*11,q+v*20-s*11],c)
		else:
			q = p-Vector2(0,34+4*sin(Time.get_ticks_msec()*.005)); draw_colored_polygon([q+Vector2(-7,17),q+Vector2(7,17),q+Vector2(0,30)],c)
		draw_circle(q,20,Color(.05,.05,.055,.9*a)); draw_arc(q,20,0,TAU,32,c,2.5,true); _glyph(q,g[5],11.0,c); _txt(q-Vector2(0,27),g[2],17,c.lightened(.25)); if d > 6: _txt(q+Vector2(0,(38 if out else 48)),"%s · %d м" % [g[7],int(d)],14,Color(1,1,1,.8*a))
# ---------- передать вещь другу ----------
func friend() -> int:
	var b := 0; var bd := 2.3
	for k in game.players: var p = game.players[k]; if p != game.me and p.pid > 0 and not (p.pstate & 16): var d: float = p.position.distance_to(game.me.position); if d < bd: bd = d; b = k
	return b
func gift(pid: int) -> void:
	var p = game.players.get(pid); if p == null: return
	var v: VBoxContainer = ui._win("gift","Передать: "+p.info.name,Vector2(640,330)); v.add_child(Th.lab("Левая кнопка отдаёт всю стопку, правая одну штуку.",16,Th.DIM)); var g := GridContainer.new(); g.columns = 8; g.add_theme_constant_override("h_separation",6); g.add_theme_constant_override("v_separation",6); v.add_child(g)
	for i in 32:
		var s := Slot.new(64); s.idx = i; s.kind = "gift"; s.tip = ui.tip; s.put(game.me.inv[i]); s.dim = game.me.inv[i] != null and game.me.inv[i].get("e",false); g.add_child(s); s.cb = _give.bind(pid)
func _give(sl: Slot, e: InputEventMouseButton, pid: int) -> void:
	if not e.pressed or e.button_index > 2: return
	var me = game.me; var s = me.inv[sl.idx]; var p = game.players.get(pid)
	if s == null: return
	if p == null or p.position.distance_to(me.position) > 4.0: ui.toast("Друг отошёл слишком далеко."); ui.close(); return
	if s.get("e",false): ui.toast("Сначала сними эту вещь."); Snd.play("ui_fail",null,-8); return
	var n: int = s.n if e.button_index == 1 else 1; Net.ask("hand",[pid,s.id,n,DB.enc(s)]); s.n -= n; if s.n <= 0: me.inv[sl.idx] = null
	sl.put(me.inv[sl.idx]); me.upd_eq(); ui.dirty = true; me.yaw = atan2(p.position.x-me.position.x,p.position.z-me.position.z); me.emote("gather",.7)
# ---------- что чинить ----------
func fix(kit: int) -> void: # kit: ячейка ремнабора или -1, если чиним у станка
	var me = game.me; var L := []
	for i in me.inv.size(): var s = me.inv[i]; if s and DB.mdur(s) > 0 and DB.dur(s) < DB.mdur(s): L.append(i)
	L.sort_custom(func(a,b): return float(DB.dur(me.inv[a]))/DB.mdur(me.inv[a]) < float(DB.dur(me.inv[b]))/DB.mdur(me.inv[b]))
	if L.is_empty(): ui.toast("Чинить нечего."); if ui.wkind == "fix": ui.close()
	if L.is_empty(): return
	var v: VBoxContainer = ui._win("fix","Что починить?",Vector2(640,420)); v.add_child(Th.lab("Ремнабор вернёт половину прочности. Осталось: %d." % me.inv[kit].n if kit >= 0 else "Станок чинит полностью, но просит материалы.",16,Th.DIM))
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(620,340); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); var g := VBoxContainer.new(); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_theme_constant_override("separation",6); sc.add_child(g)
	for i in L:
		var s: Dictionary = me.inv[i]; var a := DB.dur(s); var M := DB.mdur(s); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",12); g.add_child(h); var sl := Slot.new(54); sl.put(s); sl.tip = ui.tip; sl.kind = "ex"; sl.idx = i; h.add_child(sl); var q := VBoxContainer.new(); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(q)
		q.add_child(Th.lab(DB.nm(s.id)+("  (надето)" if s.get("e",false) else ""),18,Th.TXT if a > 0 else Th.RED)); var to := mini(M,a+int(M*.5)) if kit >= 0 else M; var ln := HBoxContainer.new(); q.add_child(ln); ln.add_child(Th.lab("Прочность %d → %d из %d" % [a,to,M],15,Th.DIM))
		if kit < 0: var c: Dictionary = DB.fix_cost(s); for id in c: var cs := Slot.new(30); cs.icon_id = id; cs.tip = ui.tip; cs.kind = "ex"; ln.add_child(cs); ln.add_child(Th.lab("%d/%d" % [ui.game.total(id),c[id]],15,Th.TXT if ui.game.total(id) >= c[id] else Th.RED))
		h.add_child(Th.btn("Починить",func(): if (me.kit_fix(kit,i) if kit >= 0 else game.repair(i)): (fix(kit) if kit < 0 or me.inv[kit] and DB.I[me.inv[kit].id].t == "kit" else ui.close()),17))

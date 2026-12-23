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
var held = null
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
	for i in 8: var s := Slot.new(58); s.key = str(i+1); s.mouse_filter = Control.MOUSE_FILTER_IGNORE; hb.add_child(s); hot.append(s)
	prompt = Th.lab("",20); prompt.add_theme_color_override("font_outline_color",Color(0,0,0,.85)); prompt.add_theme_constant_override("outline_size",7); prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER); prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH; prompt.offset_top = 96; hud.add_child(prompt)
	sub = PanelContainer.new(); sub.add_theme_stylebox_override("panel",Th.box(Color(.04,.045,.05,.82),Color(.35,.3,.22,.7),6,14)); sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); sub.grow_horizontal = Control.GROW_DIRECTION_BOTH; sub.grow_vertical = Control.GROW_DIRECTION_BEGIN; sub.offset_bottom = -100; var sv := VBoxContainer.new(); sub.add_child(sv); subn = Th.lab("",15,Th.GOLD); sv.add_child(subn); subl = Th.lab("",21); subl.custom_minimum_size.x = 760; subl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; subl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sv.add_child(subl); subn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sub.visible = false; root.add_child(sub); sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Snd.said.connect(_said); Snd.quiet.connect(_quiet)
	toasts = VBoxContainer.new(); toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH; toasts.offset_top = 150; toasts.alignment = BoxContainer.ALIGNMENT_CENTER; toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(toasts)
	itms = VBoxContainer.new(); itms.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); itms.grow_horizontal = Control.GROW_DIRECTION_BEGIN; itms.grow_vertical = Control.GROW_DIRECTION_BEGIN; itms.offset_right = -24; itms.offset_bottom = -110; itms.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(itms)
	qbox = VBoxContainer.new(); qbox.position = Vector2(26,24); qbox.custom_minimum_size.x = 340; qbox.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(qbox)
	ban = VBoxContainer.new(); ban.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); ban.grow_horizontal = Control.GROW_DIRECTION_BOTH; ban.offset_top = 210; ban.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(ban)
	chatb = VBoxContainer.new(); chatb.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); chatb.grow_vertical = Control.GROW_DIRECTION_BEGIN; chatb.offset_left = 26; chatb.offset_bottom = -170; chatb.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(chatb)
	chate = LineEdit.new(); chate.custom_minimum_size.x = 380; chate.placeholder_text = "Сообщение…"; chate.visible = false; chate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); chate.offset_left = 26; chate.offset_top = -166; chate.offset_bottom = -128; hud.add_child(chate); chate.text_submitted.connect(func(t): chate.visible = false; chate.text = ""; chate.release_focus(); if t.strip_edges() != "": Net.ask("chat",[t.left(160)]))
	mini = Control.new(); mini.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); mini.offset_left = -224; mini.offset_top = 20; mini.offset_right = -24; mini.offset_bottom = 220; mini.clip_contents = true; mini.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(mini); mini.draw.connect(func(): _draw_map(mini, Rect2(Vector2.ZERO,mini.size), Vector2(game.me.position.x,game.me.position.z), 1.15, false))
	over = ColorRect.new(); over.color = Color(0,0,0,0); over.set_anchors_preset(Control.PRESET_FULL_RECT); over.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(over)
	heldn = Slot.new(52); heldn.mouse_filter = Control.MOUSE_FILTER_IGNORE; heldn.visible = false; heldn.z_index = 50; root.add_child(heldn); exptex = ImageTexture.create_from_image(_fog2()); quest(false)
func modal() -> bool: return win != null or chate.visible or over.color.a > .9
func _fog2() -> Image:
	var o := Image.create(128,128,false,Image.FORMAT_RGBA8)
	for y in 128: for x in 128: o.set_pixel(x,y,Color(.055,.06,.07,.97*(1.0-game.explored.get_pixel(x,y).r)))
	return o

# ---------- HUD ----------
func _process(d: float) -> void:
	if game == null or game.me == null: return
	hurt = move_toward(hurt,0,d*1.5); stap = move_toward(stap,0,d*2); hudt += d; statt += d
	if dirty: dirty = false; for i in 8: hot[i].put(game.me.inv[i]); if wkind in ["inv","box"]: _fill()
	hud.queue_redraw(); mini.queue_redraw()
	if hudt > 3: hudt = 0; exptex.update(_fog2())
	if win == null and not game.me.sleeping and game.me.dead_t <= 0: var t: Dictionary = game.interact_target(); prompt.text = "[E]  "+t.t if t else ""
	else: prompt.text = "Сон… [E] встать" if game.me.sleeping else ""
	if held: heldn.visible = true; heldn.put(held); heldn.position = root.get_local_mouse_position()-Vector2(26,26)
	else: heldn.visible = false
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
	var st := []
	if me.cold > .3: st.append(["Мёрзну" if me.cold < .98 else "ЗАМЕРЗАЮ", Th.BLU, me.cold])
	if me.hum > .25: st.append(["Гул" if game.world.biome(me.position.x,me.position.z) == 4 else "Тишь", Color("6ff0e0"), me.hum])
	if me.wet > .5: st.append(["Мокро",Color("7fa8c8"),me.wet])
	if me.fx.has("poison"): st.append(["Яд",Th.GRN,me.fx.poison/8])
	if me.fx.has("chill"): st.append(["Озноб",Th.BLU,me.fx.chill/4])
	if me.warm: st.append(["У огня",Color("ffb060"),1])
	if me.fx.has("rested"): st.append(["Отдых %d мин" % ceil(me.fx.rested/60),Th.GOLD,1])
	for q in [["warmp","Горячий сбор"],["nohum","Глухота"],["anti","Противоядие"]]: if me.fx.has(q[0]): st.append(["%s %d мин" % [q[1],ceil(me.fx[q[0]]/60)],Color("d8a8ff"),1])
	for i in range(1,6): if me.fx.has("p%d" % i): st.append(["%s %d с" % [DB.POWERS[i][0],me.fx["p%d" % i]],Color("ffe08a"),1])
	var sx := x+156; var sy := y-80
	for s in st:
		var w := Th.body.get_string_size(s[0],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+18
		if sx+w > H.x*.5-260 and sx > x+160: sx = x+156; sy -= 26
		hud.draw_style_box(Th.box(Color(.05,.05,.055,.75),Color(s[1],.5),4,0),Rect2(sx,sy,w,22)); hud.draw_rect(Rect2(sx+2,sy+18,(w-4)*s[2],2),s[1]); hud.draw_string(Th.body,Vector2(sx+9,sy+16),s[0],HORIZONTAL_ALIGNMENT_LEFT,-1,15,s[1]); sx += w+6
	if me.power > 0: var r := Rect2(H.x*.5+262,H.y-76,58,58); hud.draw_style_box(Th.box(Color(.12,.1,.07,.9),Th.GOLD if me.power_cd <= 0 else Color(.3,.27,.23),29,0,2),r); hud.draw_texture_rect(Lib.icon("i_tok%d" % me.power),r.grow(-9),false,Color.WHITE if me.power_cd <= 0 else Color(1,1,1,.3)); hud.draw_string(Th.body,r.position+Vector2(4,14),"Q",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Th.DIM); if me.power_cd > 0: hud.draw_string(Th.body,r.position+Vector2(0,36),str(int(me.power_cd)),HORIZONTAL_ALIGNMENT_CENTER,58,17,Th.TXT)
	if me.draw > 0: var c := root.get_local_mouse_position(); hud.draw_arc(c,16,-PI/2,-PI/2+TAU*clampf(me.draw/.8,0,1),32,Th.GOLD if me.draw < .8 else Color.WHITE,3,true)
	var f: float = fposmod(game.S.t/1200.0,1.0); var hh := int(f*24); var ct := "День %d   %02d:%02d   %s" % [game.day(),hh,int((f*24-hh)*60),{"clear":"ясно","cloud":"облачно","rain":"дождь","storm":"гроза","fog":"туман"}[game.weather]]; hud.draw_string_outline(Th.body,Vector2(H.x-224,242),ct,HORIZONTAL_ALIGNMENT_CENTER,200,15,5,Color(0,0,0,.7)); hud.draw_string(Th.body,Vector2(H.x-224,242),ct,HORIZONTAL_ALIGNMENT_CENTER,200,15,Th.TXT)
	if game.boss and is_instance_valid(game.boss) and not game.boss.dead:
		var b: Mob = game.boss; var w := 620.0; var p := Vector2(H.x/2-w/2,58); bflash = lerpf(bflash,b.frac,.04); hud.draw_string_outline(Th.head,p+Vector2(0,-10),DB.story.bosses[b.type][0],HORIZONTAL_ALIGNMENT_CENTER,w,28,8,Color(0,0,0,.8)); hud.draw_string(Th.head,p+Vector2(0,-10),DB.story.bosses[b.type][0],HORIZONTAL_ALIGNMENT_CENTER,w,28,Color("f0dcb8"))
		hud.draw_style_box(Th.box(Color(.03,.03,.035,.88),Color(.45,.36,.24),3,0),Rect2(p,Vector2(w,17))); hud.draw_rect(Rect2(p+Vector2(3,3),Vector2((w-6)*bflash,11)),Color("e0c090",.6)); hud.draw_rect(Rect2(p+Vector2(3,3),Vector2((w-6)*b.frac,11)),Color("b02f22")); 
		for i in range(1,b.def.pat.size()): hud.draw_rect(Rect2(p+Vector2(3+(w-6)*(1.0-float(i)/b.def.pat.size()),1),Vector2(2,15)),Color(.9,.8,.6,.8))
	else: bflash = 1.0
	var py := 268.0
	for k in game.players:
		if k == me.pid: continue
		var o: Player = game.players[k]; hud.draw_string_outline(Th.body,Vector2(H.x-224,py),o.info.name,HORIZONTAL_ALIGNMENT_LEFT,150,16,4,Color(0,0,0,.7)); hud.draw_string(Th.body,Vector2(H.x-224,py),o.info.name,HORIZONTAL_ALIGNMENT_LEFT,150,16,o.info.col.lightened(.3)); hud.draw_rect(Rect2(H.x-224,py+5,200,6),Color(0,0,0,.6)); hud.draw_rect(Rect2(H.x-223,py+6,198*clampf(o.hp/100.0,0,1),4),Color("b8402f")); py += 32
	if game.building: var D: Dictionary = DB.B[game.btype]; var p := Vector2(H.x/2-150,H.y-150); hud.draw_style_box(Th.box(Color(.05,.05,.055,.85),Th.LINE,5,0),Rect2(p,Vector2(300,58))); hud.draw_texture_rect(Lib.icon(game.btype),Rect2(p+Vector2(6,4),Vector2(50,50)),false); hud.draw_string(Th.body,p+Vector2(64,23),D.n+"   [ПКМ] выбрать  [R] [X]",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Th.TXT)
	if game.building:
		var D: Dictionary = DB.B[game.btype]; var p := Vector2(H.x/2-150,H.y-150); var cx := 64.0
		for k in D.in: hud.draw_texture_rect(Lib.icon(k),Rect2(p+Vector2(cx,29),Vector2(24,24)),false); var n: int = game.total(k); var s := "%d/%d" % [mini_(n,999),D.in[k]]; hud.draw_string(Th.body,p+Vector2(cx+27,47),s,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Th.TXT if n >= D.in[k] else Th.RED); cx += 78
func mini_(a: int, b: int) -> int: return a if a < b else b
func _draw_map(c: Control, r: Rect2, cen: Vector2, z: float, full: bool) -> void:
	var sc := z*.5; var o := r.size/2-(cen+Vector2(1024,1024))*sc; c.draw_rect(r,Color("24394a")); c.draw_texture_rect(tmap,Rect2(o,Vector2(2048,2048)*sc),false); c.draw_texture_rect(exptex,Rect2(o,Vector2(2048,2048)*sc),false)
	var tp := func(x: float, y: float) -> Vector2: return o+Vector2(x+1024,y+1024)*sc
	for k in game.world.info.poi:
		var q: Dictionary = game.world.info.poi[k]
		if game.S.flags.has("p_"+k): var p: Vector2 = tp.call(q.x,q.z); c.draw_circle(p,5 if full else 3.5,Color(0,0,0,.7)); c.draw_circle(p,3.6 if full else 2.4,Th.GOLD if not k.begins_with("circle") else Color("ff8a5a")); if full: c.draw_string_outline(Th.body,p+Vector2(9,5),DB.story.places.get(k,"Бункер"),HORIZONTAL_ALIGNMENT_LEFT,-1,15,5,Color(0,0,0,.8)); c.draw_string(Th.body,p+Vector2(9,5),DB.story.places.get(k,"Бункер"),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Th.TXT)
	for k in game.S.ways: if game.world.info.poi.has(k): var q: Dictionary = game.world.info.poi[k]; var p: Vector2 = tp.call(q.x,q.z)+Vector2(0,-10); c.draw_colored_polygon([p+Vector2(0,-5),p+Vector2(4,0),p+Vector2(0,5),p+Vector2(-4,0)],Th.BLU)
	for id in game.S.builds: var b: Dictionary = game.S.builds[id]; if b.t in ["b_bed","b_waystone","b_workbench"]: c.draw_rect(Rect2(tp.call(b.x,b.z)-Vector2(3,3),Vector2(6,6)),Color("ffd9a0") if b.t != "b_waystone" else Th.BLU)
	var qm: String = DB.story.quests[game.S.stage].m
	if qm != "": var q: Dictionary = game.world.info.poi[qm]; var p: Vector2 = tp.call(q.x,q.z); var a := .5+.5*sin(Time.get_ticks_msec()*.004); var pc := p; if not full: pc = r.size/2+(p-r.size/2).limit_length(r.size.x/2-12); c.draw_arc(pc,9+a*3,0,TAU,24,Color(Th.GOLD,.9),2.5,true); if full: c.draw_arc(p,70*z,0,TAU,48,Color(Th.GOLD,.25),2,true)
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
func chat_line(n: String, t: String) -> void: var l := Th.lab(n+": "+t,17); l.add_theme_color_override("font_outline_color",Color(0,0,0,.8)); l.add_theme_constant_override("outline_size",5); chatb.add_child(l); Snd.play("ui_click",null,-6); var tw := l.create_tween(); tw.tween_interval(12); tw.tween_callback(l.queue_free)

# ---------- окна ----------
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and game and game.me: key(e)
func key(e: InputEventKey) -> void:
	var k := e.physical_keycode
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
	if k == KEY_E and win and wkind in ["inv","box","note","ways"]: close(); return
	if win: return
	if k >= KEY_1 and k <= KEY_8: game.me.use_slot(k-KEY_1)
	elif k == KEY_Q: game.me.use_power()
	elif k == KEY_R and game.building: game.brot = fposmod(game.brot+1,8); Snd.play("ui_click",null,-6)
	elif k == KEY_X and game.building: game.try_unbuild()
	elif k == KEY_B: 
		for i in 32: if game.me.inv[i] and game.me.inv[i].id == "w_hammer": game.me.use_slot(i); break
	elif k == KEY_T or k == KEY_ENTER: chate.visible = true; chate.grab_focus.call_deferred()
	elif k == KEY_V: Net.ask("ping",[game.aim.x,game.aim.z])
func close() -> void:
	if held: game.me.add(held.id,held.n,held.q,true); held = null
	get_tree().paused = false
	if win: win.queue_free(); Snd.play("ui_close",null,-6)
	win = null; wkind = ""; dirty = true
func _win(k: String, title: String, sz: Vector2) -> VBoxContainer:
	if win: win.queue_free()
	wkind = k; win = Control.new(); win.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(win); root.move_child(win,sub.get_index()); var bg := ColorRect.new(); bg.color = Color(0,0,0,.38); bg.set_anchors_preset(Control.PRESET_FULL_RECT); win.add_child(bg); bg.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: _outside(e.button_index))
	var p := PanelContainer.new(); p.custom_minimum_size = sz; p.set_anchors_and_offsets_preset(Control.PRESET_CENTER); p.grow_horizontal = Control.GROW_DIRECTION_BOTH; p.grow_vertical = Control.GROW_DIRECTION_BOTH; win.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation",10); p.add_child(v)
	if title != "": var h := HBoxContainer.new(); v.add_child(h); var l := Th.lab(title,30,Color("f0dcb8"),true); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(Th.btn("  ×  ",close,20))
	Snd.play("ui_open",null,-6); return v
func _outside(b: int) -> void:
	if held and b == 1: Net.ask("drop",[held.id,held.n,game.me.position.x+sin(game.me.yaw)*1.5,game.me.position.z+cos(game.me.yaw)*1.5,held.q]); held = null; Snd.play("swing",null,-10)
func tip(id: String, s) -> Control:
	var v := VBoxContainer.new(); v.custom_minimum_size.x = 260; var D: Dictionary = DB.I.get(id,DB.B.get(id,{}))
	if D.is_empty(): return v
	v.add_child(Th.lab(D.n,20,Th.GOLD,true)); var o := []; var q: int = s.q if s else 1; var m := 1+.15*(q-1)
	if D.get("t","") in ["weapon","bow","throw"]:
		o.append("Урон %d  ·  %s" % [D.dmg*m,{"slash":"режущий","blunt":"дробящий","pierce":"колющий","sonic":"звуковой"}[D.dt]])
		if D.get("reach",0) > 0: o.append("Скорость %.1f  ·  дальность %.1f" % [1.0/D.spd,D.reach])
		if D.get("axe",0) > 0: o.append("Рубит: уровень %d" % D.axe)
		if D.get("pick",0) > 0: o.append("Долбит: уровень %d" % D.pick)
		if D.has("son"): o.append("Звук +%d" % D.son)
	if D.has("per"): o.append("Заряд: %d из %d" % [s.get("ch",0) if s else 0,D.per])
	if D.get("t","") == "food": o.append("Здоровье +%d  ·  силы +%d  ·  %d мин" % [D.hp,D.sta,D.dur/60])
	if D.has("ar"): o.append("Броня %d" % (D.ar*(1+.12*(q-1))))
	if D.has("blk"): o.append("Блок %d" % (D.blk*m))
	for k in [["cold","Защита от холода"],["hum","Защита от гула"]]: if D.has(k[0]): o.append("%s %d%%" % [k[1],D[k[0]]*100])
	if q > 1: o.append("Качество %d" % q)
	for x in o: v.add_child(Th.lab(x,16,Th.TXT))
	if D.get("d","") != "": var l := Th.lab(D.d,16,Th.DIM); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 260; v.add_child(l)
	return v
func _grid(p: Control, n: int, cols: int, arr: Array[Slot], cb: Callable) -> void:
	var g := GridContainer.new(); g.columns = cols; g.add_theme_constant_override("h_separation",5); g.add_theme_constant_override("v_separation",5); p.add_child(g); arr.clear()
	for i in n:
		var s := Slot.new(56); s.tip = tip; g.add_child(s); arr.append(s)
		s.cb = func(b,sh): cb.call(i,b,sh)
func open_inv() -> void:
	var v := _win("inv","Снаряжение",Vector2(1130,610)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",26); v.add_child(h); h.add_child(_invcol()); var r := VBoxContainer.new(); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.custom_minimum_size = Vector2(560,500); h.add_child(r); var tb := HBoxContainer.new(); r.add_child(tb)
	for i in 3: var b := Th.btn(["Рецепты","Опыт","Персонаж"][i],func(): tab = i; _fill_tab()); b.name = "t%d" % i; b.toggle_mode = true; tb.add_child(b)
	r.set_meta("tb",tb); body_ = VBoxContainer.new(); body_.size_flags_vertical = Control.SIZE_EXPAND_FILL; r.add_child(body_); body_.set_meta("tb",tb); _fill(); _fill_tab()
func _invcol() -> VBoxContainer:
	var l := VBoxContainer.new(); _grid(l,32,8,invs,_inv_click); for i in 8: invs[i].key = str(i+1)
	var t := Th.lab("ЛКМ взять · ПКМ надеть или съесть · Shift+ЛКМ быстро переложить · Shift+ПКМ разделить",14,Th.DIM); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = 480; l.add_child(t); return l
func _fill() -> void:
	for i in invs.size(): if is_instance_valid(invs[i]): invs[i].put(game.me.inv[i])
	if wkind == "box": var b: Array = game.S.boxes.get(bkey,[]); for i in boxs.size(): boxs[i].put(b[i] if i < b.size() else null)
	if wkind == "inv" and is_instance_valid(body_) and tab == 0: _fill_tab()
func _inv_click(i: int, b: int, sh: bool) -> void:
	var me: Player = game.me; var s = me.inv[i]
	if b == 2 and not sh:
		if held: return
		me.use_slot(i); dirty = true; return
	if b == 2 and sh and s and s.n > 1 and held == null: var k: int = s.n/2; s.n -= k; held = {"id":s.id,"n":k,"q":s.q}; dirty = true; return
	if wkind == "inv" and tab == 1 and not sh and held == null and s:
		if s.id in exp_ids: exp_ids.erase(s.id)
		elif exp_ids.size() < 4: exp_ids.append(s.id); Snd.play("ui_click",null,-4)
		exp_msg = ""; _fill_tab(); return
	if sh and s and held == null:
		if wkind == "box": s.erase("e"); me.inv[i] = null; me.upd_eq(); Net.ask("box_put",[bkey,s]); Snd.play("pickup",null,-6)
		else: var r := range(0,8) if i >= 8 else range(8,32); for j in r: if me.inv[j] == null: me.inv[j] = s; me.inv[i] = null; break
		dirty = true; return
	if held == null: held = s; me.inv[i] = null
	elif s == null: me.inv[i] = held; held = null
	elif s.id == held.id and DB.I[s.id].st > 1: var k: int = mini_(held.n,DB.I[s.id].st-s.n); s.n += k; held.n -= k; if held.n <= 0: held = null
	else: me.inv[i] = held; held = s
	Snd.play("ui_click",null,-6); me.upd_eq(); dirty = true
func open_box(k: String) -> void:
	bkey = k; var D: String = "Сундук" if not k.begins_with("s") else {"chest_old":"Старый сундук","s_crate":"Ящик экспедиции","bag":"Мешок"}.get(game.world.statics[int(k.substr(1))][0],"Тайник"); var v := _win("box",D,Vector2(1040,420)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",26); v.add_child(h); h.add_child(_invcol()); var r := VBoxContainer.new(); h.add_child(r); _grid(r,24 if not k.begins_with("s") else maxi(12,game.S.boxes.get(k,[]).size()),6,boxs,func(i,_b,_s):
		var b: Array = game.S.boxes.get(bkey,[])
		if held: Net.ask("box_put",[bkey,held]); held = null
		elif i < b.size() and b[i]: Net.ask("box_take",[bkey,i]))
	r.add_child(Th.btn("Забрать всё",func(): var b: Array = game.S.boxes.get(bkey,[]); for i in b.size(): if b[i]: Net.ask("box_take",[bkey,i])))
	if not k.begins_with("s"): r.add_child(Th.btn("Сложить похожее",func():
			var b: Array = game.S.boxes.get(bkey,[])
			for i in range(8,32): var s = game.me.inv[i]; if s and not s.get("e",false) and b.any(func(q): return q and q.id == s.id): game.me.inv[i] = null; Net.ask("box_put",[bkey,s])
			dirty = true))
	_fill()
func _fill_tab() -> void:
	var keep := 0
	for c in body_.get_children(): if c is HBoxContainer and c.get_child_count() and c.get_child(0) is ScrollContainer: keep = c.get_child(0).scroll_vertical
	for c in body_.get_children(): body_.remove_child(c); c.queue_free()
	for i in 3: body_.get_meta("tb").get_node("t%d" % i).set_pressed_no_signal(i == tab)
	[_tab_rec,_tab_exp,_tab_char][tab].call(keep)
func _tab_rec(keep: int) -> void:
	var st: Dictionary = game.stations(); var n := []; for k in st: n.append(game.STN[k])
	body_.add_child(Th.lab("Рядом: "+(", ".join(n) if n.size() else "ничего. Простое можно сделать и в руках"),16,Th.DIM)); var h := HBoxContainer.new(); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; h.add_theme_constant_override("separation",14); body_.add_child(h); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(290,400); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; h.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(l); var L := []
	for id in DB.R: if game.S.recipes.has(id): var r: Dictionary = DB.R[id]; var ok: bool = game.can_pay(r.in); var ns: bool = r.at == "" or st.has(r.at); L.append([0 if ok and ns else (1 if ns else 2),id])
	L.sort_custom(func(a,b): return a[0] < b[0])
	for q in L: var b := Th.btn(DB.nm(q[1])+("  ×%d" % DB.R[q[1]].n if DB.R[q[1]].n > 1 else ""),func(): rsel = q[1]; _fill_tab(),17); b.icon = Lib.icon(q[1]); b.expand_icon = true; b.custom_minimum_size = Vector2(276,44); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_constant_override("icon_max_width",32); b.modulate = [Color.WHITE,Color(.72,.7,.68),Color(.5,.5,.52)][q[0]]; b.toggle_mode = true; b.set_pressed_no_signal(rsel == q[1]); l.add_child(b)
	sc.set_deferred("scroll_vertical",keep); var d := VBoxContainer.new(); d.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(d)
	if rsel == "" and L.size(): rsel = L[0][1]
	if rsel != "":
		var r: Dictionary = DB.R[rsel]; d.add_child(tip(rsel,null)); d.add_child(HSeparator.new()); d.add_child(Th.lab("Где: "+game.STN[r.at],16,Th.TXT if r.at == "" or st.has(r.at) else Th.RED))
		for k in r.in: var a := HBoxContainer.new(); var t := TextureRect.new(); t.texture = Lib.icon(k); t.custom_minimum_size = Vector2(30,30); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; a.add_child(t); var hv: int = game.total(k); a.add_child(Th.lab("%s  %d / %d" % [DB.nm(k),hv,r.in[k]],17,Th.TXT if hv >= r.in[k] else Th.RED)); d.add_child(a)
		var hb := HBoxContainer.new(); hb.add_child(Th.btn("Создать",func(): game.craft(rsel); dirty = true)); hb.add_child(Th.btn("×5",func():
			for i in 5: if not game.craft(rsel): break
			dirty = true)); d.add_child(hb)
		for i in 32:
			var s = game.me.inv[i]
			if s and s.id == rsel: 
				var c: Dictionary = game.up_cost(s)
				if c: d.add_child(HSeparator.new()); var tx := []; for k in c: tx.append("%s %d/%d" % [DB.nm(k),game.total(k),c[k]]); var u := Th.lab("До качества %d: %s" % [s.q+1,", ".join(tx)],15,Th.DIM); u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.add_child(u); d.add_child(Th.btn("Улучшить",func(): game.upgrade(i))); break
func _tab_exp(_k: int) -> void:
	var t := Th.lab("Нажимай на вещи слева, до четырёх разных. Количество подберётся само. Неудача ничего не тратит.",17,Th.DIM); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = 540; body_.add_child(t); var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation",12); body_.add_child(h)
	for i in 4:
		var s := Slot.new(76); s.tip = tip; s.icon_id = exp_ids[i] if i < exp_ids.size() else ""; s.cb = func(_b,_s): if i < exp_ids.size(): exp_ids.remove_at(i); exp_msg = ""; _fill_tab()
		h.add_child(s)
	var b := Th.btn("Попробовать соединить",func():
		var r: Dictionary = game.experiment(exp_ids); exp_msg = r.msg; exp_c = "ok" if r.ok else r.get("c",""); Snd.play("ui_fail" if exp_c == "" else ("think" if exp_c == "warm" else "craft"),null,-3)
		if r.ok: exp_ids.clear()
		if r.ok and not DB.B.has(r.id): rsel = r.id
		dirty = true; _fill_tab(),20); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; body_.add_child(b); var m := Th.lab(exp_msg,20,{"":Th.DIM,"warm":Th.GOLD,"ok":Th.GRN}[exp_c]); m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; m.custom_minimum_size = Vector2(540,54); m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; body_.add_child(m); body_.add_child(Th.lab("Догадки",22,Color("f0dcb8"),true)); var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.custom_minimum_size.y = 200; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; body_.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(l); var H: Array = game.hints()
	if H.is_empty(): l.add_child(Th.lab("Пока тихо. Подбирай новое, мысли придут.",17,Th.DIM))
	for r in H: var q := Th.lab("•  "+r.hint+("   ("+game.STN[r.at]+")" if r.get("at","") != "" else ""),17,Th.TXT); q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; q.custom_minimum_size.x = 530; l.add_child(q)
func _tab_char(_k: int) -> void:
	var me: Player = game.me; body_.add_child(Th.lab(me.info.name+"  ·  "+DB.TRAITS[me.info.trait][0],26,me.info.col.lightened(.3),true)); body_.add_child(Th.lab(DB.TRAITS[me.info.trait][1],17,Th.DIM)); body_.add_child(Th.lab("Броня %d   ·   Холод %d%%   ·   Гул %d%%" % [me.armor(),minf(1,me.res("cold"))*100,minf(1,me.res("hum"))*100],18))
	for k in DB.SK: var h := HBoxContainer.new(); var l := Th.lab(DB.SK[k],18); l.custom_minimum_size.x = 170; h.add_child(l); var pb := ProgressBar.new(); pb.custom_minimum_size = Vector2(260,14); pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER; pb.show_percentage = false; var lv := me.skill(k); pb.max_value = pow(lv+1,2)*3-lv*lv*3; pb.value = me.skills[k]-lv*lv*3; pb.add_theme_stylebox_override("background",Th.box(Color(0,0,0,.5),Th.LINE,4,0)); pb.add_theme_stylebox_override("fill",Th.box(Th.GOLD,Color.TRANSPARENT,4,0)); h.add_child(pb); h.add_child(Th.lab("  %d" % lv,18,Th.GOLD)); body_.add_child(h)
	body_.add_child(Th.lab("Повержено %d  ·  пробуждений %d  ·  пройдено %.1f км  ·  создано %d" % [me.stats.kills,me.stats.deaths,me.stats.dist/1000,me.stats.crafted],16,Th.DIM)); var pw := []; for i in range(1,6): if game.S.flags.has("boss%d" % i): pw.append(i)
	if pw.size(): body_.add_child(Th.lab("Отзвуки [Q]",22,Color("f0dcb8"),true))
	for i in pw: var b := Th.btn(DB.POWERS[i][0]+": "+DB.POWERS[i][1],func(): me.power = i; _fill_tab(),16); b.toggle_mode = true; b.set_pressed_no_signal(me.power == i); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; body_.add_child(b)
func show_build(_on: bool) -> void: if _on: toast("ПКМ: что строить · R: повернуть · X: разобрать")
func open_build() -> void:
	var v := _win("build","Стройка",Vector2(720,520)); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(680,450); v.add_child(sc); var l := VBoxContainer.new(); sc.add_child(l); var cats := {}
	for id in DB.B: if game.S.kb.has(id): var c: String = DB.B[id].cat; if not cats.has(c): cats[c] = []
	for id in DB.B: if game.S.kb.has(id): cats[DB.B[id].cat].append(id)
	for c in ["Быт","Станки","Дом","Защита","Уют"]:
		if not cats.has(c): continue
		l.add_child(Th.lab(c,20,Th.GOLD,true)); var g := HFlowContainer.new(); g.custom_minimum_size.x = 660; l.add_child(g)
		for id in cats[c]:
			var s := Slot.new(74); s.icon_id = id; s.dim = not game.can_pay(DB.B[id].in); s.sel = id == game.btype; s.tip = func(i,_s):
				var t := tip(i,null)
				for k in DB.B[i].in: t.add_child(Th.lab("%s  %d / %d" % [DB.nm(k),game.total(k),DB.B[i].in[k]],16,Th.TXT if game.total(k) >= DB.B[i].in[k] else Th.RED))
				return t
			s.cb = func(_b,_s): game.set_btype(id); close()
			g.add_child(s)
	if not game.S.kb.has("b_wall"): l.add_child(Th.lab("Верстак откроет стены, полы и многое другое.",17,Th.DIM))
func open_map() -> void:
	_win("map","",Vector2(100,100)).get_parent().visible = false; foc = Vector2(game.me.position.x,game.me.position.z); mz = 1.0; exptex.update(_fog2()); win.get_child(0).mouse_filter = Control.MOUSE_FILTER_IGNORE; win.draw.connect(func(): _draw_map(win,Rect2(Vector2.ZERO,win.size),foc,mz,true); win.draw_string_outline(Th.body,Vector2(30,win.size.y-28),"Тяни мышью · колесо: масштаб · ПКМ: метка для всех · M: закрыть",HORIZONTAL_ALIGNMENT_LEFT,-1,17,6,Color(0,0,0,.8)); win.draw_string(Th.body,Vector2(30,win.size.y-28),"Тяни мышью · колесо: масштаб · ПКМ: метка для всех · M: закрыть",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Th.TXT)); win.get_child(0).visible = false
	win.gui_input.connect(func(e):
		if e is InputEventMouseMotion and e.button_mask & 1: foc -= e.relative/(mz*.5)
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == 4: mz = minf(3,mz*1.15)
			if e.button_index == 5: mz = maxf(.7,mz/1.15)
			if e.button_index == 2: var w: Vector2 = (e.position-win.size/2)/(mz*.5)+foc; Net.ask("ping",[w.x,w.y]))
func journal() -> void:
	var v := _win("jour","Журнал",Vector2(1000,600)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",20); v.add_child(h); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(320,500); h.add_child(sc); var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(l); var r := VBoxContainer.new(); r.custom_minimum_size = Vector2(600,500); h.add_child(r)
	l.add_child(Th.lab("Записи %d / %d" % [game.S.notes.size(),DB.story.notes.size()],18,Th.DIM))
	if game.S.notes.is_empty(): l.add_child(Th.lab("Пусто. Пока.",17,Th.DIM))
	for i in range(game.S.notes.size()-1,-1,-1): var id: String = game.S.notes[i]; var b := Th.btn(DB.story.notes[id].title,func(): tab_note = id; journal(),17); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.x = 300; b.toggle_mode = true; b.set_pressed_no_signal(tab_note == id); l.add_child(b)
	if tab_note != "": _note_body(r,tab_note,580)
	else: r.add_child(Th.lab(DB.story.quests[game.S.stage].t,26,Th.GOLD,true)); var q := Th.lab(DB.story.quests[game.S.stage].h,19); q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; q.custom_minimum_size.x = 580; r.add_child(q)
func _note_body(p: Control, id: String, w: float) -> void:
	var q: Dictionary = DB.story.notes[id]; p.add_child(Th.lab(q.title,26,Th.GOLD,true)); var t := Th.lab(q.t.replace("{NAME}",game.me.info.name),20,Color("ded4bd")); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = w; p.add_child(t); if q.vo: p.add_child(Th.btn("▶  Прослушать",func(): Snd.hush_up(); Snd.say(q.vo)))
func note(id: String) -> void:
	var v := _win("note","",Vector2(620,240)); _note_body(v,id,580); v.add_child(Th.btn("Закрыть  [E]",close)); Snd.play("pickup"); var q: Dictionary = DB.story.notes[id]
	if q.vo: Snd.say(q.vo)
func open_ways() -> void:
	var v := _win("ways","Камни-пути",Vector2(420,300)); v.add_child(Th.lab("Камень помнит дорогу к другим.",17,Th.DIM)); var go := func(x: float, z: float): close(); Snd.play("teleport"); over.color.a = 0; var tw := create_tween(); tw.tween_property(over,"color",Color(.8,.93,1,1),.7); tw.tween_callback(func(): game.me.position = Vector3(x,game.gy(x,z),z); game.me.fx["safe"] = 4.0; game.cam_snap(); game.world.update_view(game.me.position)); tw.tween_interval(.4); tw.tween_property(over,"color",Color(.8,.93,1,0),.9)
	if game.boss: v.add_child(Th.lab("Пока он рядом, камень молчит.",18,Th.RED)); return
	for k in game.S.ways: 
		for s in game.world.info.st: if s[4] == "way" and s[5] == k: v.add_child(Th.btn(DB.story.places.get(k,"Бункер"),func(): go.call(s[1]+1.6,s[2]+1.6)))
	var n := 0
	for id in game.S.builds: var b: Dictionary = game.S.builds[id]; if b.t == "b_waystone": n += 1; v.add_child(Th.btn("Свой камень %d" % n,func(): go.call(b.x+1.4,b.z+1.4)))
func pause() -> void:
	var v := _win("pause","Пауза",Vector2(480,300)); get_tree().paused = multiplayer.get_peers().is_empty(); v.add_child(Th.btn("Продолжить",close)); settings(v)
	if Net.is_host() and multiplayer.multiplayer_peer is ENetMultiplayerPeer: v.add_child(Th.lab({"":"Открываю порт на роутере…","ok":"Друзья заходят по адресу:  %s" % Net.ip_ext,"fail":"Роутер не открыл порт. Radmin VPN или проброс UDP 27474."}[Net.up],16,Th.GOLD))
	if Net.ip_ext != "": v.add_child(Th.btn("Скопировать адрес",func(): DisplayServer.clipboard_set(Net.ip_ext)))
	v.add_child(Th.lab("WASD ход · Shift бег · Пробел кувырок · ЛКМ удар · ПКМ блок\nE действие · Tab вещи и крафт · B молот · M карта · J журнал\nQ отзвук · T чат · V метка · колесо: камера",15,Th.DIM)); v.add_child(Th.btn("Сохранить и выйти в меню",func(): game.save(); game.get_parent().to_menu("")))
static func settings(v: Control) -> void:
	for q in [["Master","Общая громкость"],["Music","Музыка"],["Sfx","Звуки"],["Amb","Окружение"],["Voice","Голоса"]]:
		var h := HBoxContainer.new(); var l := Th.lab(q[1],17); l.custom_minimum_size.x = 170; h.add_child(l); var s := HSlider.new(); s.max_value = 1; s.step = .02; s.value = Snd.vol[q[0]]; s.custom_minimum_size = Vector2(240,20); s.focus_mode = Control.FOCUS_NONE; s.value_changed.connect(func(x): Snd.vol[q[0]] = x; Snd.apply(); Main.save_cfg()); h.add_child(s); v.add_child(h)
	var g := HBoxContainer.new(); g.add_child(Th.lab("Графика  ",17)); for i in 3: var b := Th.btn(["Низкая","Средняя","Высокая"][i],func(): Main.gfx(i)); g.add_child(b)
	v.add_child(g); v.add_child(Th.btn("Полный экран / окно",func(): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_WINDOWED); Main.save_cfg()))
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

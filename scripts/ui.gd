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
	heldn = Slot.new(52); heldn.set_process(false); heldn.mouse_filter = Control.MOUSE_FILTER_IGNORE; heldn.visible = false; heldn.z_index = 50; root.add_child(heldn); exptex = ImageTexture.create_from_image(_fog2()); quest(false)
# ---------- круговое меню: держишь G или колёсико, ведёшь мышью, отпускаешь ----------
var rad: Control
var radl := []
var rads := -1
func radial(on: bool) -> void:
	if on:
		if rad or win or game.me.dead_t > 0 or game.building: return
		radl = []; var seen := {}
		for i in 32: var s = game.me.inv[i]; if s and (DB.I[s.id].t in ["weapon","bow","potion","food","throw","shield","light","rod","kit"]) and not seen.has(s.id) and (i < 8 or DB.I[s.id].t != "food") and radl.size() < 14: seen[s.id] = 1; radl.append(i)
		if radl.is_empty(): return
		rads = -1; rad = Control.new(); rad.set_anchors_preset(Control.PRESET_FULL_RECT); rad.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(rad); rad.draw.connect(_draw_rad); Snd.play("ui_open",null,-8); set_meta("rc",root.get_local_mouse_position()); if multiplayer.get_peers().size() == 0: Engine.time_scale = .3*game.tscale
	elif rad:
		var k := rads; rad.queue_free(); rad = null; Engine.time_scale = game.tscale
		if k >= 0: game.me.use_slot(radl[k]); dirty = true
func _draw_rad() -> void:
	if rad == null: return
	var c: Vector2 = rad.size/2; var m: Vector2 = root.get_local_mouse_position()-get_meta("rc",c); var n := radl.size(); var R := 150.0+n*4; rads = -1
	if m.length() > 26: rads = posmod(roundi((m.angle()+PI/2)/TAU*n),n)
	rad.draw_circle(c,R+52,Color(.02,.025,.03,.62)); rad.draw_arc(c,R+52,0,TAU,64,Color(Th.GOLD,.35),2,true); rad.draw_circle(c,R-52,Color(.02,.025,.03,.35)); rad.draw_arc(c,R-52,0,TAU,64,Color(Th.GOLD,.2),1.5,true)
	for i in n:
		var a := i*TAU/n-PI/2; var p := c+Vector2.from_angle(a)*R; var s = game.me.inv[radl[i]]; if s == null: continue
		var z := 34.0 if i != rads else 42.0; var eqd: bool = s.get("e",false); rad.draw_circle(p,z,Color(.24,.2,.14,.95) if i == rads else Color(.1,.098,.095,.92)); rad.draw_arc(p,z,0,TAU,32,Th.GOLD if i == rads or eqd else Color(.4,.35,.28),2.5,true); rad.draw_texture_rect(Lib.icon(s.id),Rect2(p-Vector2(z,z)*.78,Vector2(z,z)*1.56),false)
		if s.n > 1: rad.draw_string_outline(Th.body,p+Vector2(6,z-4),str(int(s.n)),HORIZONTAL_ALIGNMENT_LEFT,-1,16,5,Color(0,0,0,.9)); rad.draw_string(Th.body,p+Vector2(6,z-4),str(int(s.n)),HORIZONTAL_ALIGNMENT_LEFT,-1,16,Th.TXT)
		var D: Dictionary = DB.I[s.id]; if D.t == "potion" and game.me.cds.get(D.fx,0.0) > 0: rad.draw_string(Th.body,p+Vector2(-8,6),str(int(game.me.cds[D.fx])),HORIZONTAL_ALIGNMENT_LEFT,-1,20,Th.RED)
	if rads >= 0 and game.me.inv[radl[rads]]: var s = game.me.inv[radl[rads]]; var D: Dictionary = DB.I[s.id]; rad.draw_string(Th.head,c+Vector2(-90,-6),D.n,HORIZONTAL_ALIGNMENT_CENTER,180,19,Th.GOLD); var t := "Урон %d" % D.dmg if D.has("dmg") else ("Блок %d" % D.blk if D.has("blk") else ("Здоровье +%d" % D.hp if D.has("hp") else "")); rad.draw_string(Th.body,c+Vector2(-90,18),t,HORIZONTAL_ALIGNMENT_CENTER,180,16,Th.TXT)
	else: rad.draw_string(Th.body,c+Vector2(-90,4),"веди мышью",HORIZONTAL_ALIGNMENT_CENTER,180,16,Th.DIM)
# ---------- разговор ----------
var talk_i := 0
func talk(k: String) -> void:
	var q: Dictionary = DB.story.npc[k]; var v := _win("talk",q.n,Vector2(640,360)); talk_i += 1; var day: int = game.day(); var t := Th.lab(q.hi[(day+talk_i) % q.hi.size()],21,Color("ded4bd")); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size = Vector2(600,60); v.add_child(t); v.add_child(HSeparator.new()); Snd.play("think",null,-10)
	var T := []
	if k == "trader": T = [[{"i_hide":3},"w_arrow_flint",20],[{"i_resin":6},"i_bandage",3],[{"i_meat_c":2},"i_feather",6],[{"i_pelt":2},"i_tin",2],[{"i_bronze":2},"m_heal",2],[{"i_pearl":1},"i_star",2],[{"i_pearl":2},"t_belt",1],[{"i_fish_glow":2},"i_battery",1]]
	else: T = [[{"i_wood":4},"w_rod",1],[{"i_meat_c":2},"i_fish_red",2],[{"i_fish":4},"i_pearl",1],[{"i_resin":4},"i_kelp",5]]
	if k == "fisher" and not game.S.kb.has("b_boat"): v.add_child(Th.btn("Как сколотить лодку?",func(): Net.ask("learn",["b_boat",true]); t.text = "Бери доски, смолы не жалей. Спускай на воду, где по пояс. И не плыви в туман: он не любит гостей."))
	if k == "trader": v.add_child(Th.btn("Что слышно на дороге?",func():
		var L: Array = q.rum; var i: int = get_meta("rum",randi()) % L.size(); set_meta("rum",i+1); t.text = L[i][1]; var id: String = L[i][0]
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
func modal() -> bool: return win != null or rad != null or chate.visible or over.color.a > .9
func _fog2() -> Image:
	var o := Image.create(128,128,false,Image.FORMAT_RGBA8)
	for y in 128: for x in 128: o.set_pixel(x,y,Color(.055,.06,.07,.97*(1.0-game.explored.get_pixel(x,y).r)))
	return o

# ---------- HUD ----------
func _process(d: float) -> void:
	if game == null or game.me == null: return
	hurt = move_toward(hurt,0,d*1.5); stap = move_toward(stap,0,d*2); hudt += d; statt += d
	if dirty: dirty = false; for i in 8: hot[i].put(game.me.inv[i]); if wkind in ["inv","box","craft"]: _fill()
	itms.visible = win == null; mini.visible = win == null; hud.queue_redraw(); mini.queue_redraw()
	if hudt > 3: hudt = 0; exptex.update(_fog2())
	if win == null and not game.me.sleeping and game.me.dead_t <= 0: var t: Dictionary = game.interact_target(); prompt.text = "[E]  "+t.t if t else ""
	else: prompt.text = "Сон… [E] встать" if game.me.sleeping else ""
	if game.me.boat != 0 and win == null: prompt.text = "[E]  Сойти на берег" if game.me.bv < 1.5 and game.life.fst == 0 else ""
	if game.life.fst == 2: prompt.text = "Клюёт! [ЛКМ]"
	_drag_tick()
	if rad:
		rad.queue_redraw()
		if not get_meta("rt",false) and not Input.is_physical_key_pressed(KEY_G) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE): radial(false)
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) and win == null: radial(true)
	for i in 8:
		var q = game.me.inv[i]; var c := 0.0
		if q and DB.I[q.id].t == "potion" and game.me.cds.has(DB.I[q.id].fx): c = clampf(game.me.cds[DB.I[q.id].fx]/DB.I[q.id].cd,0,1)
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
	var fr := Rect2(H.x*.5-320,H.y-76,58,58); hud.draw_style_box(Th.box(Color(.12,.1,.07,.9),Th.GOLD if me.flask > 0 else Color(.3,.27,.23),29,0,2),fr); hud.draw_texture_rect(Lib.icon("w_flask"),fr.grow(-6),false,Color.WHITE if me.flask > 0 else Color(1,1,1,.3)); hud.draw_string(Th.body,fr.position+Vector2(4,14),"F",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Th.DIM); hud.draw_string_outline(Th.body,fr.position+Vector2(0,54),"%d" % me.flask,HORIZONTAL_ALIGNMENT_RIGHT,56,18,5,Color(0,0,0,.9)); hud.draw_string(Th.body,fr.position+Vector2(0,54),"%d" % me.flask,HORIZONTAL_ALIGNMENT_RIGHT,56,18,Th.TXT)
	if me.pstate & 32: st_eye(H)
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
func st_eye(H: Vector2) -> void: # видят ли тебя сейчас
	var a := 0.0; for id in game.mobs: var m = game.mobs[id]; if not m.dead and m.def.ai != "flee": a = maxf(a,1.0 if m.st == "chase" and m.position.distance_to(game.me.position) < 30 else m.aware)
	var c := Vector2(H.x*.5,H.y-104); var col := Color(.8,.78,.7).lerp(Color("ff6a4a"),a); var o := 3.0+7.0*a; var P := PackedVector2Array(); for i in 13: P.append(c+Vector2(-22+i*44/12.0,-sin(i*PI/12)*o))
	for i in 13: P.append(c+Vector2(22-i*44/12.0,sin(i*PI/12)*o))
	hud.draw_polyline(P,Color(0,0,0,.6),5,true); hud.draw_polyline(P,col,2,true); hud.draw_circle(c,minf(o*.8,5.5),col)
func _draw_map(c: Control, r: Rect2, cen: Vector2, z: float, full: bool) -> void:
	if game.world.biome(game.me.position.x,game.me.position.z) == 7: # под землёй карты нет
		c.draw_rect(r,Color(.03,.035,.04,.92)); c.draw_string(Th.body,Vector2(0,r.size.y/2),"Под землёй карта молчит",HORIZONTAL_ALIGNMENT_CENTER,r.size.x,15 if not full else 24,Th.DIM); c.draw_rect(r,Color(.45,.38,.28),false,2); return
	var sc := z*.5; var o := r.size/2-(cen+Vector2(1024,1024))*sc; c.draw_rect(r,Color("24394a")); c.draw_texture_rect(tmap,Rect2(o,Vector2(2048,2048)*sc),false); c.draw_texture_rect(exptex,Rect2(o,Vector2(2048,2048)*sc),false)
	var tp := func(x: float, y: float) -> Vector2: return o+Vector2(x+1024,y+1024)*sc
	for k in game.world.info.poi:
		var q: Dictionary = game.world.info.poi[k]
		if game.S.flags.has("p_"+k): var p: Vector2 = tp.call(q.x,q.z); c.draw_circle(p,5 if full else 3.5,Color(0,0,0,.7)); c.draw_circle(p,3.6 if full else 2.4,Th.GOLD if not k.begins_with("circle") else Color("ff8a5a")); if full: c.draw_string_outline(Th.body,p+Vector2(9,5),DB.story.places.get(k,"Бункер"),HORIZONTAL_ALIGNMENT_LEFT,-1,15,5,Color(0,0,0,.8)); c.draw_string(Th.body,p+Vector2(9,5),DB.story.places.get(k,"Бункер"),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Th.TXT)
	for k in game.S.ways: if game.world.info.poi.has(k): var q: Dictionary = game.world.info.poi[k]; var p: Vector2 = tp.call(q.x,q.z)+Vector2(0,-10); c.draw_colored_polygon([p+Vector2(0,-5),p+Vector2(4,0),p+Vector2(0,5),p+Vector2(-4,0)],Th.BLU)
	for id in game.S.builds: var b: Dictionary = game.S.builds[id]; if b.t in ["b_bed","b_waystone","b_workbench"]: c.draw_rect(Rect2(tp.call(b.x,b.z)-Vector2(3,3),Vector2(6,6)),Color("ffd9a0") if b.t != "b_waystone" else Th.BLU)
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
	if k == KEY_E and win and wkind in ["inv","box","note","ways","craft","talk"]: close(); return
	if win and wkind in ["inv","box","craft"] and Slot.over and Slot.over.s:
		if k >= KEY_1 and k <= KEY_8 and Slot.over.kind != "ex": _move(Slot.over.kind,Slot.over.idx,"inv",k-KEY_1,0); return
		if k == KEY_X and Slot.over.kind == "inv": _throw(Slot.over.idx,0); return
	if win: return
	if k >= KEY_1 and k <= KEY_8: game.me.use_slot(k-KEY_1)
	elif k == KEY_F: game.me.sip()
	elif k == KEY_G: radial(true)
	elif k == KEY_R and not game.building:
		var lr: int = game.me.last_r
		if lr >= 0 and game.me.inv[lr] and DB.I[game.me.inv[lr].id].get("slot","") == "r": game.me.use_slot(lr)
	elif k == KEY_Q: game.me.use_power()
	elif k == KEY_R and game.building: game.brot = fposmod(game.brot+1,8); Snd.play("ui_click",null,-6)
	elif k == KEY_X and game.building: game.try_unbuild()
	elif k == KEY_B: 
		for i in 32: if game.me.inv[i] and game.me.inv[i].id == "w_hammer": game.me.use_slot(i); break
	elif k == KEY_T or k == KEY_ENTER: chate.visible = true; chate.grab_focus.call_deferred()
	elif k == KEY_V: Net.ask("ping",[game.aim.x,game.aim.z])
func close() -> void:
	drag = {}; carry = false; prev = null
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
	if drag and b == 1:
		if drag.src == "inv": _throw(drag.i,drag.n)
		drag = {}; carry = false
	elif b == 1 and wkind in ["inv","box","craft"]: close()
func tip(id: String, s) -> Control:
	var v := VBoxContainer.new(); v.custom_minimum_size.x = 260; var D: Dictionary = DB.I.get(id,DB.B.get(id,{}))
	if D.is_empty(): return v
	var hh := HBoxContainer.new(); v.add_child(hh); var ic := TextureRect.new(); ic.texture = Lib.icon(id); ic.custom_minimum_size = Vector2(54,54); ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; hh.add_child(ic); var hv := VBoxContainer.new(); hh.add_child(hv); hv.add_child(Th.lab(D.n,20,Th.GOLD,true)); hv.add_child(Th.lab({"weapon":"Оружие","bow":"Лук","shield":"Щит","armor":"Броня","trinket":"Оберег","light":"Свет","food":"Еда","potion":"Снадобье","ammo":"Стрелы","mat":"Материал","throw":"Бросок","offer":"Подношение","kit":"Ремонт","rod":"Удочка","hammer":"Инструмент"}.get(D.get("t",""),"Постройка"),14,Th.DIM))
	var o := []; var q: int = s.q if s else 1; var m := 1+.15*(q-1); var cmp = null
	if D.has("slot") and game and game.me and not (s and s.get("e",false)): cmp = game.me.eq(D.slot)
	var df := func(a: float, key_: String, mm: float) -> String:
		if not cmp or not DB.I[cmp.id].has(key_): return ""
		var x: int = roundi(a)-roundi(DB.I[cmp.id][key_]*(1+mm*(cmp.get("q",1)-1))); return "" if x == 0 else ("  (+%d)" % x if x > 0 else "  (%d)" % x)
	if D.get("t","") in ["weapon","bow","throw"]:
		o.append("Урон %d%s  ·  %s" % [D.dmg*m,df.call(D.dmg*m,"dmg",.15),{"slash":"режущий","blunt":"дробящий","pierce":"колющий","sonic":"звуковой"}[D.dt]])
		if D.get("reach",0) > 0: o.append("Скорость %.1f  ·  дальность %.1f" % [1.0/D.spd,D.reach])
		if D.get("axe",0) > 0: o.append("Рубит: уровень %d" % D.axe)
		if D.get("pick",0) > 0: o.append("Долбит: уровень %d" % D.pick)
		if D.has("son"): o.append("Звук +%d" % D.son)
	if D.has("bs"): o.append("Удар в спину ×%d" % D.bs)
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
	if src == "inv": return game.me.inv[i]
	var b: Array = game.S.boxes.get(bkey,[]); return b[i] if i < b.size() else null
func _slot_ev(sl: Slot, e: InputEventMouseButton) -> void:
	var c = _cell(sl.kind,sl.idx)
	if not e.pressed:
		if e.button_index != 1 or drag.is_empty() or carry: return
		var t := _slot_at()
		if t == null:
			if not win.get_child(1).get_global_rect().has_point(root.get_global_mouse_position()): _outside(1)
			else: drag = {}
		elif t.kind == drag.src and t.idx == drag.i:
			if root.get_global_mouse_position().distance_to(dpos) < 8: carry = true
			else: drag = {}
		else: _drop_on(t)
		_marks(); return
	if e.button_index == 1:
		if e.double_click and c:
			drag = {}; carry = false; _marks()
			if sl.kind == "inv": game.me.use_slot(sl.idx); dirty = true
			return
		if drag: _drop_on(sl); _marks(); return
		if c == null: return
		if e.shift_pressed: _quick(sl); return
		if wkind == "inv" and tab == 1 and sl.idx < 32:
			if c.id in exp_ids: exp_ids.erase(c.id)
			elif exp_ids.size() < 4: exp_ids.append(c.id); Snd.play("ui_pick",null,-4)
			exp_msg = ""; _fill_tab(); return
		_take(sl, ceili(c.n/2.0) if e.ctrl_pressed else c.n)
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
		elif e.shift_pressed and c.n > 1: _take(sl, ceili(c.n/2.0)); carry = true
		elif wkind == "box": _quick(sl)
		else: game.me.use_slot(sl.idx); dirty = true
func _take(sl: Slot, n: int) -> void: drag = {"src":sl.kind,"i":sl.idx,"n":n}; carry = false; dpos = root.get_global_mouse_position(); Snd.play("ui_pick",null,-3); _marks()
func _slot_at() -> Slot:
	var m := root.get_global_mouse_position()
	for a in [invs,boxs,eqs]: for q in a: if is_instance_valid(q) and q.is_visible_in_tree() and q.get_global_rect().grow(2).has_point(m): return q
	return null
func _marks() -> void:
	if drag and _cell(drag.src,drag.i) == null: drag = {}; carry = false
	for a in [invs,boxs,eqs]:
		for q in a:
			if not is_instance_valid(q): continue
			var g: bool = not drag.is_empty() and q.kind == drag.src and q.idx == drag.i; var k := 0
			if drag and q.idx >= 32 and q.kind == "inv" and not g: k = 1 if DB.I[_cell(drag.src,drag.i).id].get("slot","") == q.get_meta("sl","") else 0
			if q.ghost != g or q.ok != k: q.ghost = g; q.ok = k; q.queue_redraw()
func _drag_tick() -> void:
	if drag and win == null: drag = {}
	if drag:
		var c = _cell(drag.src,drag.i)
		if c == null: drag = {}; carry = false; _marks(); heldn.visible = false; return
		var h: Dictionary = c.duplicate(); h.n = mini(drag.n,c.n); h.e = false; heldn.s = h; heldn.visible = carry or root.get_global_mouse_position().distance_to(dpos) > 5; heldn.position = root.get_local_mouse_position()-Vector2(26,26); heldn.queue_redraw()
	else: heldn.visible = false
func _drop_on(t: Slot) -> void: var q := drag; drag = {}; carry = false; if q and not (q.src == t.kind and q.i == t.idx): _move(q.src,q.i,t.kind,t.idx,q.n)
func _throw(i: int, n: int) -> void:
	var me: Player = game.me; var s = me.inv[i]
	if s == null: return
	if n <= 0 or n > s.n: n = s.n
	Net.ask("drop",[s.id,n,me.position.x+sin(me.yaw)*1.5,me.position.z+cos(me.yaw)*1.5,DB.enc(s)]); s.n -= n; if s.n <= 0: me.inv[i] = null
	me.upd_eq(); dirty = true; Snd.play("swing",null,-10)
func _move(a: String, i: int, b: String, j: int, n := 0) -> void:
	var me: Player = game.me; var s = _cell(a,i); var t = _cell(b,j)
	if s == null or a == b and i == j: return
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
func _quick(sl: Slot) -> void:
	var me: Player = game.me; var s = _cell(sl.kind,sl.idx)
	if sl.kind == "box": want = -1; Net.ask("box_take",[bkey,sl.idx]); Snd.play("ui_drop",null,-3); return
	if sl.idx >= 32: me.wear(sl.idx); return
	if wkind == "box": var c: Dictionary = s.duplicate(); c.erase("e"); me.inv[sl.idx] = null; me.upd_eq(); Net.ask("box_put",[bkey,c]); Snd.play("ui_drop",null,-3); dirty = true; return
	if Player.ESLOT.has(DB.I[s.id].get("slot","")): me.use_slot(sl.idx); return
	for j in (range(0,8) if sl.idx >= 8 else range(8,32)): if me.inv[j] == null: _move("inv",sl.idx,"inv",j); return
static func sort_cells(L: Array, from: int, to := 999) -> void:
	var a := []; to = mini(to,L.size())
	for i in range(from,to):
		var s = L[i]; if s == null: continue
		var st: int = DB.I[s.id].st
		if st > 1:
			for q in a: if q.id == s.id and q.n < st and s.n > 0: var k := mini(s.n,st-q.n); q.n += k; s.n -= k
		if s.n > 0: a.append(s)
	var O := ["weapon","bow","throw","ammo","shield","light","hammer","armor","trinket","kit","potion","food","offer","mat"]; var ids := DB.I.keys()
	a.sort_custom(func(x,y): var p: int = O.find(DB.I[x.id].t); var q: int = O.find(DB.I[y.id].t); return p < q or p == q and (ids.find(x.id) < ids.find(y.id) or x.id == y.id and x.n > y.n))
	for i in range(from,to): L[i] = a[i-from] if i-from < a.size() else null
# ---------- снаряжение ----------
func open_station(st: String) -> void: stf = st; tab = 0; rsel = ""; cat = "all"; _open_inv("craft",{"bench":"Верстак","forge":"Горн","cauldron":"Котёл","lab":"Лабораторный стол"}[st])
func open_inv() -> void: stf = ""; _open_inv("inv","Снаряжение")
func _open_inv(kind: String, title: String) -> void:
	var v := _win(kind,title,Vector2(1290,640)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",22); v.add_child(h); invs.clear(); eqs.clear(); boxs.clear(); h.add_child(_invcol()); h.add_child(_dollcol()); var r := VBoxContainer.new(); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.custom_minimum_size = Vector2(500,530); h.add_child(r); var tb := HBoxContainer.new(); r.add_child(tb)
	for i in 3: var b := Th.btn(["Рецепты","Опыт","Персонаж"][i],func(): tab = i; _fill_tab()); b.name = "t%d" % i; b.toggle_mode = true; tb.add_child(b)
	body_ = VBoxContainer.new(); body_.size_flags_vertical = Control.SIZE_EXPAND_FILL; r.add_child(body_); body_.set_meta("tb",tb); _fill(); _fill_tab()
func _dollcol() -> Control:
	var me: Player = game.me; var v := VBoxContainer.new(); v.add_theme_constant_override("separation",8); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",6); v.add_child(h); var L := VBoxContainer.new(); var M := SubViewportContainer.new(); var Q := VBoxContainer.new(); for c in [L,M,Q]: h.add_child(c)
	for q in [["ah","h_2",L],["ab","b_2",L],["al","l_2",L],["t","t_amul",Q]]:
		var s := Slot.new(58); s.tip = tip; s.kind = "inv"; s.idx = Player.ESLOT[q[0]]; s.hint = q[1]; s.set_meta("sl",q[0]); s.cb = _slot_ev; q[2].add_child(s); eqs.append(s)
	for q in [["r","w_sword_iron"],["l","w_shield_iron"]]: var s := Slot.new(58); s.tip = tip; s.hint = q[1]; s.set_meta("hand",q[0]); s.kind = "hand"; Q.add_child(s); eqs.append(s); s.cb = func(sl,e): if e.pressed and sl.s: me.use_slot(me.inv.find(sl.s)); dirty = true
	M.stretch = true; M.custom_minimum_size = Vector2(190,340); var sv := SubViewport.new(); sv.own_world_3d = true; sv.transparent_bg = true; sv.msaa_3d = Viewport.MSAA_4X; M.add_child(sv); var cm := Camera3D.new(); cm.fov = 26; sv.add_child(cm); cm.look_at_from_position(Vector3(0,1.25,4.9),Vector3(0,.98,0)); var en := WorldEnvironment.new(); var E := Environment.new(); E.background_mode = Environment.BG_CLEAR_COLOR; E.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.ambient_light_color = Color("8a9cb8"); E.ambient_light_energy = .7; E.tonemap_mode = Environment.TONE_MAPPER_FILMIC; en.environment = E; sv.add_child(en)
	for q in [[Vector3(-35,35,0),1.6,Color(1,.92,.8)],[Vector3(-15,-150,0),1.3,Color(.6,.78,1)]]: var l := DirectionalLight3D.new(); l.rotation_degrees = q[0]; l.light_energy = q[1]; l.light_color = q[2]; sv.add_child(l)
	prev = Player.new(); sv.add_child(prev); prev.setup(game,-1,me.info); prev.set_process(false); prev.label.visible = false; prev.set_eq(me.eqv.duplicate()); prev.mdl.rotation.y = .35; prev.lamp.visible = false
	M.gui_input.connect(func(e): if e is InputEventMouseMotion and e.button_mask & 1 and is_instance_valid(prev): prev.mdl.rotation.y += e.relative.x*.012)
	var t := Th.lab("",16,Th.TXT); t.name = "st"; t.custom_minimum_size.x = 318; t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(t); v.set_meta("st",t); win.set_meta("doll",v); return v
func _invcol() -> VBoxContainer:
	var l := VBoxContainer.new(); l.add_theme_constant_override("separation",7); l.add_child(Th.lab("Быстрый доступ  1 – 8",15,Th.DIM)); _grid(l,8,8,invs,"inv",50); for i in 8: invs[i].key = str(i+1)
	var h := HBoxContainer.new(); l.add_child(h); var t := Th.lab("Сумка",15,Th.DIM); t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(t); h.add_child(Th.btn("Разложить",func(): sort_cells(game.me.inv,8,32); dirty = true,15)); _grid(l,24,8,invs,"inv",50)
	t = Th.lab("Тащи мышью или кликни: вещи меняются местами\nПКМ надеть, съесть · Shift+ЛКМ переложить · Ctrl+ЛКМ половину\n1–8 над вещью: в быстрый доступ · X: выбросить",14,Th.DIM); l.add_child(t); return l
func _fill() -> void:
	var me: Player = game.me
	for i in invs.size(): if is_instance_valid(invs[i]): invs[i].put(me.inv[i])
	for q in eqs: if is_instance_valid(q): q.put(me.inv[q.idx] if q.kind == "inv" else (me.eq(q.get_meta("hand")) if me.eq(q.get_meta("hand")) else null))
	if is_instance_valid(prev) and prev.eqv != me.eqv: prev.set_eq(me.eqv.duplicate())
	if win and win.has_meta("doll"): win.get_meta("doll").get_meta("st").text = "Броня %d%s\nХолод %d%%  ·  Гул %d%%" % [roundi(me.armor()),"  (комплект +12%)" if me.set_n() > 0 else "",minf(1,me.res("cold"))*100,minf(1,me.res("hum"))*100]
	if wkind == "box": var b: Array = game.S.boxes.get(bkey,[]); for i in boxs.size(): boxs[i].put(b[i] if i < b.size() else null)
	_marks(); if wkind in ["inv","craft"] and is_instance_valid(body_) and tab == 0: _fill_tab()
func open_box(k: String) -> void:
	bkey = k; var D: String = "Сундук" if not k.begins_with("s") else {"chest_old":"Старый сундук","s_crate":"Ящик экспедиции","bag":"Мешок"}.get(game.world.statics[int(k.substr(1))][0],"Тайник"); var v := _win("box",D,Vector2(940,430)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",26); v.add_child(h); invs.clear(); eqs.clear(); boxs.clear(); h.add_child(_invcol()); var r := VBoxContainer.new(); r.add_theme_constant_override("separation",7); h.add_child(r); var own := not k.begins_with("s"); r.add_child(Th.lab(D,15,Th.DIM)); _grid(r,24 if own else maxi(12,game.S.boxes.get(k,[]).size()),6,boxs,"box",58); var bh := HBoxContainer.new(); r.add_child(bh)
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
	if D.get("axe",0) > 0 or D.get("pick",0) > 0 or D.t in ["hammer","light","kit"]: return "tool"
	return "arms" if D.t in ["weapon","bow","ammo","throw"] else "mat"
func _tab_rec(keep: int) -> void:
	var st: Dictionary = game.stations(); var n := []; for k in st: n.append(game.STN[k])
	var ch := HBoxContainer.new(); ch.add_theme_constant_override("separation",4); body_.add_child(ch)
	for c in CATS: var b := Th.btn(c[1],func(): cat = c[0]; _fill_tab(),14); b.toggle_mode = true; b.set_pressed_no_signal(cat == c[0]); ch.add_child(b)
	var fh := HBoxContainer.new(); body_.add_child(fh); var le := LineEdit.new(); le.placeholder_text = "Найти…"; le.text = find; le.size_flags_horizontal = Control.SIZE_EXPAND_FILL; le.add_theme_font_size_override("font_size",15); fh.add_child(le); le.text_changed.connect(func(t): find = t; _rec_grid.call_deferred(st))
	var ob := Th.btn("Могу сделать",func(): only = not only; _fill_tab(),15); ob.toggle_mode = true; ob.set_pressed_no_signal(only); fh.add_child(ob)
	if n.size(): var rb := Th.btn("Починить всё",game.repair_all,15); fh.add_child(rb)
	body_.add_child(Th.lab("Рядом: "+(", ".join(n) if n.size() else "ничего, но простое можно сделать и в руках"),14,Th.DIM))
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
	for k in r.in: var a := HBoxContainer.new(); var t := TextureRect.new(); t.texture = Lib.icon(k); t.custom_minimum_size = Vector2(28,28); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; a.add_child(t); var hv: int = game.total(k); a.add_child(Th.lab("%s  %d / %d" % [DB.nm(k),hv,r.in[k]],16,Th.TXT if hv >= r.in[k] else Th.RED)); v.add_child(a)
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
	for k in DB.SK: var h := HBoxContainer.new(); var l := Th.lab(DB.SK[k],18); l.custom_minimum_size.x = 170; h.add_child(l); var pb := ProgressBar.new(); pb.custom_minimum_size = Vector2(240,14); pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER; pb.show_percentage = false; var lv := me.skill(k); pb.max_value = pow(lv+1,2)*3-lv*lv*3; pb.value = me.skills[k]-lv*lv*3; pb.add_theme_stylebox_override("background",Th.box(Color(0,0,0,.5),Th.LINE,4,0)); pb.add_theme_stylebox_override("fill",Th.box(Th.GOLD,Color.TRANSPARENT,4,0)); h.add_child(pb); h.add_child(Th.lab("  %d" % lv,18,Th.GOLD)); body_.add_child(h)
	var s1 := Th.lab("Повержено %d  ·  пробуждений %d  ·  пройдено %.1f км  ·  создано %d" % [me.stats.kills,me.stats.deaths,me.stats.dist/1000,me.stats.crafted],15,Th.DIM); body_.add_child(s1); var pw := []; for i in range(1,6): if game.S.flags.has("boss%d" % i): pw.append(i)
	if pw.size(): body_.add_child(Th.lab("Отзвуки [Q]",22,Color("f0dcb8"),true))
	for i in pw: var b := Th.btn(DB.POWERS[i][0]+": "+DB.POWERS[i][1],func(): me.power = i; _fill_tab(),15); b.toggle_mode = true; b.set_pressed_no_signal(me.power == i); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; body_.add_child(b)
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
	v.add_child(Th.lab("WASD ход · Shift бег · Ctrl красться · Пробел кувырок · ЛКМ удар · ПКМ блок\nE действие, верстак, горн · F фляга · G или колёсико: быстрый выбор · R прошлое оружие · Tab вещи и крафт · B молот · M карта · J журнал\nQ отзвук · T чат · V метка · колесо: камера",15,Th.DIM)); v.add_child(Th.btn("Сохранить и выйти в меню",func(): game.save(); game.get_parent().to_menu("")))
static func _gq(g: Control, i: int) -> void:
	Main.gfx(i)
	for c in g.get_children(): if c is Button: c.set_pressed_no_signal(c.get_index()-1 == i)
static func settings(v: Control) -> void:
	for q in [["Master","Общая громкость"],["Music","Музыка"],["Sfx","Звуки"],["Amb","Окружение"],["Voice","Голоса"]]:
		var h := HBoxContainer.new(); var l := Th.lab(q[1],17); l.custom_minimum_size.x = 170; h.add_child(l); var s := HSlider.new(); s.max_value = 1; s.step = .02; s.value = Snd.vol[q[0]]; s.custom_minimum_size = Vector2(240,20); s.focus_mode = Control.FOCUS_NONE; s.value_changed.connect(func(x): Snd.vol[q[0]] = x; Snd.apply(); Main.save_cfg()); h.add_child(s); v.add_child(h)
	var g := HBoxContainer.new(); g.add_child(Th.lab("Графика  ",17)); for i in 4: var b := Th.btn(["Низкая","Средняя","Высокая","Ультра"][i],_gq.bind(g,i)); b.toggle_mode = true; b.set_pressed_no_signal(Main.gq == i); g.add_child(b)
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

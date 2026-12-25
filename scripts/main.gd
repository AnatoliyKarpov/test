class_name Main extends Node
var game: Game
var menu: Control
var stage3: Node3D
var cl: CanvasLayer
var cam: Camera3D
var w: World
var t := 0.0
var msg := ""
var traits := ["wood","cook","eng","scout"]
const COLS := ["c8553d","4f8fc0","7da453","d6a23f","9a6bb5","d8d2c4","3f9a8f","c96a92"]
static var gq := 2
static var me_: Main
static func save_cfg() -> void:
	var c := ConfigFile.new(); c.set_value("p","name",Net.pname); c.set_value("p","col",Net.pcol); c.set_value("p","trait",Net.trait_); c.set_value("p","sex",Net.sex); c.set_value("p","ip",me_.ip if me_ else ""); c.set_value("a","vol",Snd.vol); c.set_value("g","q",gq); c.set_value("g","G",G); c.set_value("g","fs",DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN); c.save("user://cfg.ini")
var ip := ""
func _ready() -> void:
	get_tree().process_frame.connect(_cursor) # каждый кадр, даже когда игра на паузе
	me_ = self; Lib.textures(); var K := {"up":[KEY_W,KEY_UP],"down":[KEY_S,KEY_DOWN],"left":[KEY_A,KEY_LEFT],"right":[KEY_D,KEY_RIGHT],"run":[KEY_SHIFT],"roll":[KEY_SPACE],"use":[KEY_E],"sneak":[KEY_CTRL,KEY_C]}
	for a in K: InputMap.add_action(a); for k in K[a]: var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a,e)
	for q in [["atk",1],["blk",2]]: InputMap.add_action(q[0]); var e := InputEventMouseButton.new(); e.button_index = q[1]; InputMap.action_add_event(q[0],e)
	var c := ConfigFile.new()
	if c.load("user://cfg.ini") == OK:
		Net.pname = c.get_value("p","name","Гость"); Net.pcol = c.get_value("p","col",Color("c8553d")); Net.trait_ = c.get_value("p","trait","wood"); Net.sex = c.get_value("p","sex","m"); ip = c.get_value("p","ip",""); Snd.vol.merge(c.get_value("a","vol",{}),true); Snd.apply(); gq = c.get_value("g","q",2); if c.has_section_key("g","G"): G.merge(c.get_value("g","G",{}),true)
		else: G.merge(PRE[clampi(gq,0,3)],true)
		if c.get_value("g","fs",true) and DisplayServer.get_name() != "headless" and not "--" in "".join(OS.get_cmdline_user_args()): DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	Net.joined.connect(_joined); Net.failed.connect(func(m): Net.close(); to_menu(m)); get_tree().auto_accept_quit = false
	var a := OS.get_cmdline_user_args()
	if a.size() and a[0] == "--test": var n = load("res://tools/test.gd").new(); n.main = self; n.args = a; add_child(n)
	else: to_menu("")
func _notification(n: int) -> void:
	if n == NOTIFICATION_WM_CLOSE_REQUEST:
		if game: game.save()
		get_tree().quit()
# готовые наборы и отдельные ручки
const PRE := [
	{"scale":70,"aa":0,"shadow":1,"soft":0,"lights":0,"ao":0,"gi":0,"refl":0,"fog":0,"glow":1,"grass":35,"part":0},
	{"scale":100,"aa":1,"shadow":2,"soft":0,"lights":1,"ao":1,"gi":0,"refl":0,"fog":0,"glow":1,"grass":70,"part":1},
	{"scale":100,"aa":1,"shadow":2,"soft":1,"lights":2,"ao":1,"gi":0,"refl":0,"fog":1,"glow":1,"grass":100,"part":1},
	{"scale":100,"aa":2,"shadow":3,"soft":1,"lights":4,"ao":2,"gi":0,"refl":1,"fog":2,"glow":1,"grass":100,"part":2}]
static var G := {"scale":100,"aa":2,"shadow":2,"soft":1,"lights":3,"ao":1,"gi":0,"refl":0,"fog":1,"glow":1,"grass":100,"part":1,"vsync":1,"cap":0,"fps":0,"arc":1,"auto":1,"steps":1,"tut":0,"cur":1}
static func gfx(q: int) -> void:
	gq = clampi(q,0,3); G.merge(PRE[gq],true); gfx_apply()
static func gset(k: String, v: int) -> void:
	G[k] = v; gq = -1
	for i in 4: if PRE[i].keys().all(func(x): return PRE[i][x] == G[x]): gq = i
	gfx_apply()
static func gfx_apply() -> void:
	var v := me_.get_viewport(); v.msaa_3d = [Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][G.aa]; v.scaling_3d_scale = G.scale/100.0; v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if G.scale < 100 else Viewport.SCALING_3D_MODE_BILINEAR; v.positional_shadow_atlas_size = [1024,2048,4096,4096][G.shadow]
	RenderingServer.directional_soft_shadow_filter_set_quality([0,1,2,3][G.shadow]); RenderingServer.positional_soft_shadow_filter_set_quality([0,1,2,3][G.shadow]); RenderingServer.directional_shadow_atlas_set_size([1024,2048,4096,6144][G.shadow],true)
	RenderingServer.environment_set_ssao_quality([0,2,3][G.ao],true,.5,2,50,300); RenderingServer.environment_set_ssil_quality(1,true,.5,2,50,300); RenderingServer.environment_set_volumetric_fog_volume_size([64,64,96][G.fog],64)
	if RenderingServer.has_method("environment_set_ssr_half_size"): RenderingServer.call("environment_set_ssr_half_size",G.refl < 2)
	if DisplayServer.get_name() != "headless": DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if G.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = G.cap
	if me_.game and me_.game.env: me_.game.env.quality()
	if me_.game: me_.game.world.grass_q(G.grass/100.0)
	save_cfg()
func to_menu(m: String) -> void:
	for t in TopWin.all.duplicate(): t.shut()
	msg = m; Engine.time_scale = 1.0; get_tree().paused = false
	if game: game.queue_free(); game = null
	Net.close(); Snd.hush_up(); Snd.set_hush(0); Snd.music("menu",2.0)
	for n in Snd.amb: Snd.amb[n][0].queue_free()
	Snd.amb.clear()
	if stage3 == null: _backdrop()
	_page_main()
func _backdrop() -> void:
	stage3 = Node3D.new(); add_child(stage3); w = World.new(); stage3.add_child(w); w.setup_visual(); cam = Camera3D.new(); cam.fov = 36; stage3.add_child(cam); cam.make_current(); var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-24,62,0); s.light_color = Color("ff9a62"); s.light_energy = 2.4; s.shadow_enabled = true; s.directional_shadow_max_distance = 90; stage3.add_child(s)
	var we := WorldEnvironment.new(); var E := Environment.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color("5a74b4"); sm.sky_horizon_color = Color("e0a888"); sm.ground_horizon_color = Color("8a7a68"); sm.ground_bottom_color = Color("4a4630"); var sk := Sky.new(); sk.sky_material = sm; E.sky = sk; E.background_mode = Environment.BG_SKY; E.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; E.ambient_light_energy = .85; E.tonemap_mode = Environment.TONE_MAPPER_ACES; E.tonemap_white = 6.0; E.volumetric_fog_enabled = true; E.volumetric_fog_density = .005; E.volumetric_fog_anisotropy = .5; E.volumetric_fog_ambient_inject = .1; s.light_volumetric_fog_energy = 2.5; s.light_angular_distance = .5; E.fog_enabled = true; E.fog_light_color = Color("8f93a8"); E.fog_density = .0035; E.glow_enabled = true; E.ssao_enabled = true; E.adjustment_enabled = true; E.adjustment_saturation = 1.15; we.environment = E; stage3.add_child(we); RenderingServer.global_shader_parameter_set("gwet",0.0); RenderingServer.global_shader_parameter_set("gwind",.45)
var aut := [0.0,0,0.0]
func _autoq(d: float) -> void: # слабой видеокарте качество убавляется само, один раз на ступень
	if game == null or get_tree().paused or not DisplayServer.window_is_focused() or DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().size(): aut = [0.0,0,0.0]; return
	aut[2] += d; if aut[2] < 7.0: return
	aut[0] += d; aut[1] += 1
	if aut[0] > 9.0:
		var f: float = aut[1]/aut[0]; aut = [0.0,0,4.0]
		if f < 29 and G.auto and (G.cap == 0 or G.cap > 30): _less()
func _less() -> void: # снимаем самое дорогое по одному
	for q in [["gi",0,"отсветы"],["refl",0,"отражения"],["shadow",2,"тени"],["fog",1,"туман"],["lights",1,"тени от огней"],["aa",1,"сглаживание"],["fog",0,"объёмный туман"],["shadow",1,"тени"],["grass",60,"трава"],["scale",80,"чёткость"]]:
		if G[q[0]] > q[1]: gset(q[0],q[1]); game.ui.toast("Кадров мало, убавлено: %s. Вернуть или отключить это можно в Esc." % q[2]); return
var cur: Sprite2D # свой курсор: рисует игра, поэтому он не дёргается, когда видеокарта занята
func _cursor() -> void:
	if cur == null:
		var c := CanvasLayer.new(); c.layer = 120; c.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(c); cur = Sprite2D.new(); cur.texture = _arrow(); cur.centered = false; cur.scale = Vector2(.5,.5); cur.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR; c.add_child(cur)
	if DisplayServer.get_name() == "headless" or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: cur.visible = false; return
	var w := Input.MOUSE_MODE_HIDDEN if G.cur else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != w: Input.mouse_mode = w
	var vp := get_viewport(); var p := vp.get_mouse_position(); cur.visible = G.cur == 1 and DisplayServer.window_is_focused() and vp.get_visible_rect().has_point(p); cur.position = p
static func _arrow() -> ImageTexture:
	var n := 64; var im := Image.create(n,n,false,Image.FORMAT_RGBA8); var P := PackedVector2Array([Vector2(3,3),Vector2(3,47),Vector2(14,37),Vector2(22,55),Vector2(30,51),Vector2(22,34),Vector2(37,33)]); var Q := PackedVector2Array(); for v in P: Q.append(v+Vector2(3,4))
	for y in n: for x in n:
		var a := 0.0; var b := 0.0; var s := 0.0
		for i in 9:
			var q := Vector2(x+(i%3)*.33+.17,y+(i/3)*.33+.17); if Geometry2D.is_point_in_polygon(q,P): a += 1.0/9
			if Geometry2D.is_point_in_polygon(q,Q): s += 1.0/9
			for j in P.size(): if Geometry2D.get_closest_point_to_segment(q,P[j],P[(j+1)%P.size()]).distance_to(q) < 2.6: b += 1.0/9; break
		var c := Color(.96,.90,.76).lerp(Color(.80,.66,.42),y/60.0); var o := maxf(a,b); c = c.lerp(Color(.07,.06,.05),b); if o < .01: c = Color(0,0,0,s*.35); o = c.a
		else: c.a = o
		im.set_pixel(x,y,c)
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)
func _process(d: float) -> void:
	_autoq(d)
	if is_instance_valid(hv): hv.ax.tick(d,0.0)
	if stage3: t += d; var c := Vector3(-70+sin(t*.03)*16,0,604+cos(t*.025)*9); c.y = w.h(c.x,c.z); RenderingServer.global_shader_parameter_set("ppos",c+Vector3(0,0,6)); cam.look_at_from_position(c+Vector3(5,15,21),c+Vector3(5,1,0)); w.update_view(c)
func _unhandled_input(e: InputEvent) -> void: # в главном меню Escape возвращает на шаг назад
	if game != null or menu == null or not (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE): return
	for b in menu.find_children("*","Button",true,false): if b.text == "Назад": b.pressed.emit(); return
func _clear() -> VBoxContainer:
	if hst: hst.on(false)
	if cl: cl.queue_free()
	cl = CanvasLayer.new(); add_child(cl); menu = Control.new(); menu.set_anchors_preset(Control.PRESET_FULL_RECT); menu.theme = Th.make(); cl.add_child(menu); var sh := TextureRect.new(); var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0,Color(.02,.03,.04,.93)); gr.set_color(1,Color(.02,.03,.04,.05)); g.gradient = gr; g.fill_to = Vector2(.75,0); sh.texture = g; sh.set_anchors_preset(Control.PRESET_FULL_RECT); sh.stretch_mode = TextureRect.STRETCH_SCALE; menu.add_child(sh)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); v.offset_left = 110; v.offset_right = 560; v.offset_top = 24; v.offset_bottom = -24; v.add_theme_constant_override("separation",8); v.alignment = BoxContainer.ALIGNMENT_CENTER; menu.add_child(v); v.add_child(Th.lab("ТИШЬ",88,Color("f3e3c3"),true)); v.add_child(Th.lab("Остров слушает. Не молчи.",22,Color("b9ae99"))); v.add_child(HSeparator.new()); return v
func _page_main() -> void:
	var v := _clear()
	if not Snd.ok: var no := Th.lab("Рядом с Tish.exe должны лежать файлы sound.pck и heroes.pck: в них звук, модели и герои. Распакуй их из архива в ту же папку, без них играть нельзя.",18,Color("ff9a7a")); no.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(no)
	if msg != "": var m := Th.lab(msg,19,Color("ff9a7a")); m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(m)
	var h := HBoxContainer.new(); v.add_child(h); var n := LineEdit.new(); n.text = Net.pname; n.max_length = 16; n.custom_minimum_size.x = 210; n.text_changed.connect(func(x): Net.pname = x.strip_edges() if x.strip_edges() != "" else "Гость"; save_cfg()); h.add_child(Th.lab("Имя  ",18)); h.add_child(n)
	var xb := HBoxContainer.new(); v.add_child(xb); xb.add_child(Th.lab("Герой  ",18))
	for q in [["m","Он"],["f","Она"]]: var b := Th.btn(q[1],func(): pass,18); b.pressed.connect(func(): Net.sex = q[0]; save_cfg(); _mark(xb,b,1); _hero_new()); b.toggle_mode = true; b.custom_minimum_size.x = 96; b.set_pressed_no_signal(Net.sex == q[0]); xb.add_child(b)
	_hero_view()
	var cb := HBoxContainer.new(); v.add_child(cb); cb.add_child(Th.lab("Цвет  ",18))
	for c in COLS:
		var b := Button.new(); b.custom_minimum_size = Vector2(34,30); b.focus_mode = Control.FOCUS_NONE; var on := Net.pcol.is_equal_approx(Color(c)); _dot(b,Color(c),on)
		b.pressed.connect(func():
			Net.pcol = Color(c); save_cfg(); if is_instance_valid(hv): hv.recolor(Net.pcol)
			for i in COLS.size(): _dot(cb.get_child(i+1),Color(COLS[i]),COLS[i] == c)); cb.add_child(b)
	var tb := HBoxContainer.new(); v.add_child(tb); var tl := Th.lab(DB.TRAITS[Net.trait_][1],16,Th.DIM)
	for k in traits: var b := Th.btn(DB.TRAITS[k][0],func(): pass,17); b.pressed.connect(func(): Net.trait_ = k; save_cfg(); _mark(tb,b,0); tl.text = DB.TRAITS[k][1]); b.toggle_mode = true; b.set_pressed_no_signal(Net.trait_ == k); tb.add_child(b)
	v.add_child(tl); v.add_child(HSeparator.new()); var sv := saves()
	if sv.size(): v.add_child(Th.btn("Продолжить: "+sv[0][0]+"  ·  день %d" % sv[0][1],func(): load_world(sv[0][0]),22)); v.add_child(Th.btn("Все миры",_page_worlds,20))
	v.add_child(Th.btn("Новый мир",_page_new,20)); v.add_child(Th.btn("Зайти к другу",_page_join,20)); v.add_child(Th.btn("Настройки",func(): var p := _clear(); UI.settings(p); p.add_child(Th.btn("Назад",_page_main)),20)); v.add_child(Th.btn("Выход",func(): get_tree().quit(),20))
static func _dot(b: Button, c: Color, on: bool) -> void:
	for k in ["normal","hover","pressed"]: b.add_theme_stylebox_override(k,Th.box(c,Color.WHITE if on else Color(0,0,0,.5),15,4,3 if on else 1))
static func _mark(box: Node, me_b: Button, from: int) -> void: # выбранная кнопка в ряду, без пересборки меню
	for i in range(from,box.get_child_count()): box.get_child(i).set_pressed_no_signal(box.get_child(i) == me_b)
var hl: CanvasLayer; var hst: Stage
var hv: Player # живой герой справа в меню: крутится мышью
func _hero_view() -> void:
	if not Snd.ok and not ResourceLoader.exists("res://models/hero_m.glb"): return
	if hst: hst.on(true); return
	hl = CanvasLayer.new(); hl.layer = 2; add_child(hl); var bx := Control.new(); bx.set_anchors_preset(Control.PRESET_FULL_RECT); bx.mouse_filter = Control.MOUSE_FILTER_IGNORE; hl.add_child(bx)
	hst = Stage.new(); hst.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); hst.offset_left = -640; hst.offset_right = -40; bx.add_child(hst); var sv := hst.sv
	var en := WorldEnvironment.new(); var E := Environment.new(); E.background_mode = Environment.BG_COLOR; E.background_color = Color(0,0,0,0); E.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.ambient_light_color = Color(.62,.74,1); E.ambient_light_energy = .38; E.tonemap_mode = Environment.TONE_MAPPER_ACES; E.tonemap_white = 6.0; var sk := Sky.new(); sk.sky_material = ProceduralSkyMaterial.new(); E.sky = sk; E.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; en.environment = E; sv.add_child(en)
	for q in [[Vector3(-34,-38,0),1.9,Color(1,.92,.80)],[Vector3(-20,150,0),1.5,Color(.62,.78,1)],[Vector3(-8,60,0),.35,Color(1,.9,.8)]]: var dl := DirectionalLight3D.new(); dl.rotation_degrees = q[0]; dl.light_energy = q[1]; dl.light_color = q[2]; dl.shadow_enabled = q[1] > 1.7; dl.directional_shadow_max_distance = 8; sv.add_child(dl)
	var cm := Camera3D.new(); cm.fov = 24; sv.add_child(cm); cm.look_at_from_position(Vector3(0,1.25,5.6),Vector3(0,.93,0));
	hst.mouse_filter = Control.MOUSE_FILTER_STOP; hst.gui_input.connect(func(e): if e is InputEventMouseMotion and e.button_mask & 1 and is_instance_valid(hv): hv.mdl.rotation.y += e.relative.x*.012)
	_hero_new()
func _hero_new() -> void: # новый герой встаёт на место прежнего, прежний уходит, когда новый уже нарисован
	if hst == null: return
	var old := hv; var r := old.mdl.rotation.y if is_instance_valid(old) else .42; var h := Player.new(); hst.sv.add_child(h); h.setup(null,-1,{"name":"","col":Net.pcol,"trait":Net.trait_,"sex":Net.sex}); h.set_process(false); h.label.visible = false; h.set_eq(["","","","","",""]); h.mdl.rotation.y = r; h.ax.tick(0.0,0.0); hv = h
	if is_instance_valid(old): h.visible = false; await get_tree().process_frame; if is_instance_valid(h): h.visible = true; if is_instance_valid(old): old.queue_free()
func saves() -> Array:
	var o := []
	if not DirAccess.dir_exists_absolute("user://saves"): return o
	for f in DirAccess.get_files_at("user://saves"): if f.ends_with(".json"): var q = JSON.parse_string(FileAccess.get_file_as_string("user://saves/"+f)); if q: o.append([f.get_basename(),int(q.t/1200)+1,FileAccess.get_modified_time("user://saves/"+f)])
	o.sort_custom(func(a,b): return a[2] > b[2]); return o
func _page_worlds() -> void:
	var v := _clear()
	for s in saves():
		var h := HBoxContainer.new(); v.add_child(h); var b := Th.btn("%s  ·  день %d" % [s[0],s[1]],func(): load_world(s[0]),19); b.custom_minimum_size.x = 320; h.add_child(b); var x := Button.new(); x.text = "Удалить"; x.focus_mode = 0; h.add_child(x); x.pressed.connect(func():
			if x.text == "Точно?": DirAccess.remove_absolute("user://saves/%s.json" % s[0]); _page_worlds()
			else: x.text = "Точно?")
	v.add_child(Th.btn("Назад",_page_main))
func _page_new() -> void:
	var v := _clear(); var n := LineEdit.new(); n.text = "Остров %d" % (saves().size()+1); n.max_length = 24; v.add_child(Th.lab("Название мира",18)); v.add_child(n); v.add_child(Th.lab("Сложность",18)); var h := HBoxContainer.new(); v.add_child(h); var d := [1]; var bs := []
	for i in 3: var b := Th.btn(["Прогулка","Обычная","Суровая"][i],func(): d[0] = i; for j in 3: bs[j].set_pressed_no_signal(j == i)); b.toggle_mode = true; b.set_pressed_no_signal(i == 1); bs.append(b); h.add_child(b)
	v.add_child(Th.lab("Друзья могут зайти в любой момент, пока ты играешь.\nАдрес для них будет в паузе [Esc].",16,Th.DIM)); v.add_child(Th.btn("Проснуться на берегу",func():
		var nm := n.text.validate_filename().strip_edges()
		if nm == "": nm = "Остров"
		while FileAccess.file_exists("user://saves/%s.json" % nm): nm += "+"
		var S = Game.fresh(); S.diff = d[0]; S["lob"] = 1; start_host(nm,S),22)); v.add_child(Th.btn("Назад",_page_main))
func _page_join() -> void:
	var v := _clear(); v.add_child(Th.lab("Адрес хоста (IP)",18)); var n := LineEdit.new(); n.text = ip; n.placeholder_text = "например 95.12.34.56"; v.add_child(n); var s := Th.lab("",17,Th.GOLD); v.add_child(Th.btn("Подключиться",func(): ip = n.text.strip_edges(); save_cfg(); s.text = "Ищу остров…" if Net.join(ip) == OK else "Странный адрес.",22)); v.add_child(s); v.add_child(Th.lab("Хост видит свой адрес в паузе. Если роутер упрямится,\nставьте оба Radmin VPN и вводите адрес оттуда.",16,Th.DIM)); v.add_child(Th.btn("Назад",func(): Net.close(); msg = ""; _page_main()))
func load_world(n: String) -> void:
	var q: Dictionary = Game.norm(JSON.parse_string(FileAccess.get_file_as_string("user://saves/%s.json" % n))); var S = Game.fresh(); S.merge(q,true); start_host(n,S)
func start_host(n: String, S: Dictionary) -> void:
	if Net.host() != OK: multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); Net.up = "fail"
	_begin(S,n,{})
func _joined(a: Array) -> void: _begin(a[0],"join",a[1])
func _begin(S: Dictionary, n: String, pl: Dictionary) -> void:
	if cl: cl.queue_free(); cl = null
	if hl: hl.queue_free(); hl = null; hst = null; hv = null
	if stage3: stage3.queue_free(); stage3 = null; w = null
	game = Game.new(); game.slot = n; add_child(game); var ch = null; var p := "user://chars/%s_%s.json" % [S.wid,Net.pname.validate_filename()]
	if FileAccess.file_exists(p): ch = Game.norm(JSON.parse_string(FileAccess.get_file_as_string(p)))
	game.start(S,ch); for k in pl: game.add_player(k,pl[k])
	gfx_apply()

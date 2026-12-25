class_name Main extends Node
var game: Game
var menu: Control
var stage3: MenuScene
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
	stage3 = MenuScene.new(); add_child(stage3); stage3.setup(); w = stage3.w; cam = stage3.cam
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
	if mline: mline.queue_redraw()
func _unhandled_input(e: InputEvent) -> void: # в главном меню Escape возвращает на шаг назад
	if game != null or menu == null or not (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE): return
	if mback.is_valid(): Snd.play("ui_close",null,-8); mback.call()
# ---------- главное меню ----------
var mline: Control; var mback := Callable(); var mhot := 0.0
func _clear(view := "main", title := "") -> VBoxContainer:
	var old := cl; if stage3: stage3.view = view
	cl = CanvasLayer.new(); add_child(cl); menu = Control.new(); menu.set_anchors_preset(Control.PRESET_FULL_RECT); menu.theme = Th.make(); menu.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(menu)
	var sh := TextureRect.new(); var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0,Color(.012,.018,.032,.86)); gr.set_color(1,Color(.012,.018,.032,0)); g.gradient = gr; g.fill_to = Vector2(1,0); sh.texture = g; sh.set_anchors_preset(Control.PRESET_FULL_RECT); sh.anchor_right = .62; sh.stretch_mode = TextureRect.STRETCH_SCALE; sh.mouse_filter = Control.MOUSE_FILTER_IGNORE; menu.add_child(sh)
	var bt := TextureRect.new(); var g2 := GradientTexture2D.new(); var gr2 := Gradient.new(); gr2.set_color(0,Color(0,0,0,0)); gr2.set_color(1,Color(.01,.014,.024,.72)); g2.gradient = gr2; g2.fill_to = Vector2(0,1); bt.texture = g2; bt.set_anchors_preset(Control.PRESET_FULL_RECT); bt.anchor_top = .72; bt.stretch_mode = TextureRect.STRETCH_SCALE; bt.mouse_filter = Control.MOUSE_FILTER_IGNORE; menu.add_child(bt)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); v.offset_left = 118; v.offset_right = 118+(500 if title == "" else 640); v.offset_top = 70; v.offset_bottom = -58; v.add_theme_constant_override("separation",4 if title == "" else 9); v.alignment = BoxContainer.ALIGNMENT_BEGIN if title != "" else BoxContainer.ALIGNMENT_CENTER; menu.add_child(v)
	if title == "": _logo(v)
	else: var hd := Th.lab(title,46,Color("f3e3c3"),true); v.add_child(hd); _rule(v,300)
	var ver := Th.lab("версия "+DB.VER,14,Color(1,1,1,.38)); ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); ver.offset_left = -170; ver.offset_top = -38; ver.offset_right = -26; ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; menu.add_child(ver)
	menu.modulate.a = 0.0; var x0 := v.offset_left; v.offset_left = x0-26; var tw := create_tween().set_parallel(); tw.tween_property(menu,"modulate:a",1.0,.32); tw.tween_property(v,"offset_left",x0,.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if old:
		old.layer = 0; var om := old.get_child(0) as Control
		if om: om.mouse_filter = Control.MOUSE_FILTER_IGNORE; for b in om.find_children("*","BaseButton",true,false): b.disabled = true; b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if om: var t2 := create_tween(); t2.tween_property(om,"modulate:a",0.0,.16); t2.tween_callback(old.queue_free)
		else: old.queue_free()
	mback = Callable(); return v
func _logo(v: VBoxContainer) -> void: # название и живая линия звука под ним: молчит, пока молчишь ты
	var l := Th.lab("ТИШЬ",124,Color("f6e8cb"),true); var f: FontVariation = Th.head.duplicate(); f.spacing_glyph = 22; l.add_theme_font_override("font",f); l.add_theme_color_override("font_shadow_color",Color(1,.55,.2,.16)); l.add_theme_constant_override("shadow_outline_size",26); l.add_theme_constant_override("shadow_offset_x",0); l.add_theme_constant_override("shadow_offset_y",0); v.add_child(l)
	var ml := Control.new(); mline = ml; ml.custom_minimum_size = Vector2(500,34); ml.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(ml); ml.draw.connect(func():
		mhot = move_toward(mhot,0.0,get_process_delta_time()*1.1); var P := PackedVector2Array(); var tt := Time.get_ticks_msec()*.001; var pk := AudioServer.get_bus_peak_volume_left_db(0,0) if AudioServer.bus_count else -60.0; var a := clampf((pk+46)/46,0,1)*3.2+mhot*13.0
		for i in 101: var u := i/100.0; var e := pow(sin(PI*u),1.6); P.append(Vector2(u*430,15+e*a*(sin(u*44-tt*7.0)*.6+sin(u*77+tt*9.3)*.4)))
		ml.draw_polyline(P,Color(.92,.70,.42,.85),1.6,true))
	ml.tree_exiting.connect(func(): if mline == ml: mline = null)
	v.add_child(Th.lab("Остров слушает. Не молчи.",19,Color("b9ae99"))); var sp := Control.new(); sp.custom_minimum_size.y = 26; v.add_child(sp)
func _rule(v: Control, wd: float) -> void: var r := ColorRect.new(); r.color = Color(.92,.70,.42,.55); r.custom_minimum_size = Vector2(wd,1); r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; v.add_child(r); var sp := Control.new(); sp.custom_minimum_size.y = 10; v.add_child(sp)
func _item(v: Control, s: String, f: Callable, sub := "", sz := 27) -> Button: # строка меню: без рамок, при наведении сдвигается и загорается
	var b := Button.new(); b.flat = true; b.focus_mode = Control.FOCUS_ALL; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.text = s; b.add_theme_font_size_override("font_size",sz); b.add_theme_font_override("font",Th.head); b.add_theme_color_override("font_color",Color("dcd2bd")); b.add_theme_color_override("font_hover_color",Color("ffd08a")); b.add_theme_color_override("font_focus_color",Color("ffd08a")); b.add_theme_color_override("font_pressed_color",Color("fff0d2")); b.add_theme_color_override("font_disabled_color",Color(1,1,1,.3)); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.custom_minimum_size = Vector2(430,sz*1.62)
	for k in ["normal","hover","pressed","focus","disabled"]: var e := StyleBoxEmpty.new(); e.content_margin_left = 0; b.add_theme_stylebox_override(k,e)
	var mk := ColorRect.new(); mk.color = Color(.96,.72,.40); mk.size = Vector2(0,2); mk.position = Vector2(-34,sz*.80); mk.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(mk)
	if sub != "": var l := Th.lab(sub,15,Color("a79d8b")); l.position = Vector2(2,sz*1.40); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(l); b.custom_minimum_size.y = sz*1.62+22; for k in ["normal","hover","pressed","focus","disabled"]: (b.get_theme_stylebox(k) as StyleBoxEmpty).content_margin_bottom = 22
	var on := func(x: bool):
		if b.disabled: return
		var tw := b.create_tween().set_parallel(); tw.tween_property(mk,"size:x",24.0 if x else 0.0,.16); tw.tween_property(b.get_theme_stylebox("hover"),"content_margin_left",10.0 if x else 0.0,.16); if x: mhot = maxf(mhot,.55); Snd.play("ui_pick",null,-20,.05)
	b.mouse_entered.connect(func(): if b.has_focus(): on.call(true) \
		else: b.grab_focus()); b.focus_entered.connect(func(): on.call(true)); b.focus_exited.connect(func(): on.call(false))
	b.pressed.connect(func(): mhot = 1.0; Snd.play("ui_click",null,-4); f.call()); v.add_child(b); return b
func _page_main() -> void:
	var v := _clear("main")
	if not Snd.ok: var no := Th.lab("Рядом с Tish.exe должны лежать файлы sound.pck и heroes.pck: в них звук, модели и герои. Распакуй их из архива в ту же папку, без них играть нельзя.",18,Color("ff9a7a")); no.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(no)
	if msg != "": var m := Th.lab(msg,19,Color("ff9a7a")); m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(m); msg = ""
	var sv := saves(); var a: Button
	if sv.size(): a = _item(v,"Продолжить",func(): load_world(sv[0][0]),"%s  ·  день %d" % [sv[0][0],sv[0][1]],34)
	var n := _item(v,"Новый мир",_page_new); if a == null: a = n
	if sv.size() > 1: _item(v,"Загрузить",_page_worlds)
	_item(v,"Играть с другом",_page_join); _item(v,"Герой",_page_hero); _item(v,"Настройки",_page_set); _item(v,"Выход",func(): get_tree().quit())
func _page_set() -> void: var v := _clear("far","Настройки"); UI.settings(v); mback = _page_main; _item(v,"Назад",_page_main,"",23)
func _page_hero() -> void: # имя, облик, цвет и ремесло; героя можно повернуть мышью
	var v := _clear("hero","Герой"); mback = _page_main; var n := LineEdit.new(); n.text = Net.pname; n.max_length = 16; n.custom_minimum_size.x = 300; n.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; n.add_theme_font_size_override("font_size",22); n.text_changed.connect(func(x): Net.pname = x.strip_edges() if x.strip_edges() != "" else "Гость"; save_cfg()); v.add_child(Th.lab("Имя",16,Th.DIM)); v.add_child(n)
	v.add_child(Th.lab("Облик",16,Th.DIM)); var xb := HBoxContainer.new(); xb.add_theme_constant_override("separation",8); v.add_child(xb)
	for q in [["m","Он"],["f","Она"]]: var b := Th.btn(q[1],func(): pass,20); b.pressed.connect(func(): Net.sex = q[0]; save_cfg(); _mark(xb,b,0); stage3.new_hero()); b.toggle_mode = true; b.custom_minimum_size = Vector2(146,44); b.set_pressed_no_signal(Net.sex == q[0]); xb.add_child(b)
	v.add_child(Th.lab("Цвет одежды",16,Th.DIM)); var cb := HBoxContainer.new(); cb.add_theme_constant_override("separation",7); v.add_child(cb)
	for c in COLS:
		var b := Button.new(); b.custom_minimum_size = Vector2(38,38); b.focus_mode = Control.FOCUS_NONE; _dot(b,Color(c),Net.pcol.is_equal_approx(Color(c)))
		b.pressed.connect(func():
			Net.pcol = Color(c); save_cfg(); Snd.play("ui_click",null,-6); if is_instance_valid(stage3.hero): stage3.hero.recolor(Net.pcol)
			for i in COLS.size(): _dot(cb.get_child(i),Color(COLS[i]),COLS[i] == c)); cb.add_child(b)
	v.add_child(Th.lab("Ремесло",16,Th.DIM)); var tb := VBoxContainer.new(); tb.add_theme_constant_override("separation",6); v.add_child(tb)
	for k in traits: var b := Th.btn("%s.  %s" % [DB.TRAITS[k][0],DB.TRAITS[k][1]],func(): pass,17); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(470,40); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.pressed.connect(func(): Net.trait_ = k; save_cfg(); _mark(tb,b,0)); b.toggle_mode = true; b.set_pressed_no_signal(Net.trait_ == k); tb.add_child(b)
	var pad := Control.new(); pad.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); pad.anchor_left = .5; pad.offset_left = 0; pad.mouse_filter = Control.MOUSE_FILTER_STOP; pad.mouse_default_cursor_shape = Control.CURSOR_DRAG; pad.gui_input.connect(func(e): if e is InputEventMouseMotion and e.button_mask & 1 and stage3: stage3.drag(e.relative.x)); menu.add_child(pad); var tip := Th.lab("Крути героя мышью",15,Color(1,1,1,.45)); tip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); tip.offset_top = -44; tip.anchor_left = .72; tip.anchor_right = .72; tip.offset_left = -80; tip.offset_right = 120; menu.add_child(tip)
	_item(v,"Назад",_page_main,"",23)
static func _dot(b: Button, c: Color, on: bool) -> void:
	for k in ["normal","hover","pressed"]: b.add_theme_stylebox_override(k,Th.box(c,Color.WHITE if on else (Color(1,1,1,.45) if k == "hover" else Color(0,0,0,.5)),19,4,3 if on else 1))
static func _mark(box: Node, me_b: Button, from: int) -> void: # выбранная кнопка в ряду, без пересборки меню
	for i in range(from,box.get_child_count()): box.get_child(i).set_pressed_no_signal(box.get_child(i) == me_b)
func saves() -> Array:
	var o := []
	if not DirAccess.dir_exists_absolute("user://saves"): return o
	for f in DirAccess.get_files_at("user://saves"): if f.ends_with(".json"): var q = JSON.parse_string(FileAccess.get_file_as_string("user://saves/"+f)); if q: o.append([f.get_basename(),int(q.t/1200)+1,FileAccess.get_modified_time("user://saves/"+f),int(q.get("diff",1))])
	o.sort_custom(func(a,b): return a[2] > b[2]); return o
func _page_worlds() -> void:
	var v := _clear("far","Твои миры"); mback = _page_main; var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(620,430); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); var q := VBoxContainer.new(); q.add_theme_constant_override("separation",6); sc.add_child(q)
	for s in saves():
		var h := HBoxContainer.new(); q.add_child(h); _item(h,s[0],func(): load_world(s[0]),"день %d  ·  %s  ·  %s" % [s[1],DIFF[clampi(s[3],0,2)][0].to_lower(),Time.get_datetime_string_from_unix_time(s[2]+Time.get_time_zone_from_system().bias*60,true).left(16)],23); var x := Button.new(); x.text = "Удалить"; x.focus_mode = 0; x.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(x); x.pressed.connect(func():
			if x.text == "Точно?": DirAccess.remove_absolute("user://saves/%s.json" % s[0]); _page_worlds()
			else: x.text = "Точно?")
	_item(v,"Назад",_page_main,"",23)
# сложность: название, коротко, на что влияет. Цифры те же, что в DB.DF
const DIFF := [["Прогулка","Для истории и стройки. Остров прощает ошибки.",["Удары по тебе слабее на 35%","У зверей, разбойников и хранителей на четверть меньше здоровья","Хранители отдыхают между атаками на треть дольше","Холод подбирается медленнее, сытость держится в полтора раза дольше","После смерти всё остаётся при тебе","Враги замечают тебя с меньшего расстояния","Набеги реже, разбойников на одного меньше"]],["Обычная","Так игра задумана: опасно, но честно.",["Урон, здоровье врагов и паузы хранителей без поправок","Холод и сытость идут обычным шагом","После смерти материалы из сумки остаются на месте гибели, за ними надо вернуться","Набеги приходят по силе лагеря"]],["Суровая","Для тех, кто уже знает остров.",["Удары по тебе сильнее на 40%","Хранители на 35% крепче и отдыхают на треть меньше","Звери и разбойники на 20% крепче и замечают тебя дальше","Холод подбирается на треть быстрее, сытость проходит на четверть раньше","После смерти материалы остаются на месте гибели, а снаряжение теряет четверть прочности","Набеги чаще, разбойников на одного больше"]]]
func _page_new() -> void:
	var v := _clear("far","Новый мир"); mback = _page_main; var n := LineEdit.new(); n.text = "Остров %d" % (saves().size()+1); n.max_length = 24; n.custom_minimum_size.x = 380; n.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; n.add_theme_font_size_override("font_size",22); v.add_child(Th.lab("Название",16,Th.DIM)); v.add_child(n); v.add_child(Th.lab("Сложность",16,Th.DIM)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation",8); v.add_child(h); var d := [1]; var bs := []; var box := PanelContainer.new(); box.add_theme_stylebox_override("panel",Th.box(Color(.03,.04,.055,.62),Color(.92,.70,.42,.22),6,16)); box.custom_minimum_size = Vector2(620,246); box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; var tx := RichTextLabel.new(); tx.bbcode_enabled = true; tx.fit_content = true; tx.add_theme_font_size_override("normal_font_size",17); tx.add_theme_constant_override("line_separation",4); tx.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(tx)
	var show := func(i: int):
		var s := "[font_size=20][color=#ffd08a]%s[/color][/font_size]\n" % DIFF[i][1]
		for q in DIFF[i][2]: s += "[color=#c9a56b]—[/color]  %s\n" % q
		tx.text = s.strip_edges()
	for i in 3: var b := Th.btn(DIFF[i][0],func(): d[0] = i; show.call(i); for j in 3: bs[j].set_pressed_no_signal(j == i),20); b.toggle_mode = true; b.custom_minimum_size = Vector2(200,46); b.set_pressed_no_signal(i == 1); bs.append(b); h.add_child(b); b.mouse_entered.connect(func(): show.call(i)); b.mouse_exited.connect(func(): show.call(d[0]))
	show.call(1); v.add_child(box); v.add_child(Th.lab("Сложность можно сменить потом в паузе. Друзья заходят в любой момент.",15,Th.DIM))
	_item(v,"Проснуться на берегу",func():
		var nm := n.text.validate_filename().strip_edges()
		if nm == "": nm = "Остров"
		while FileAccess.file_exists("user://saves/%s.json" % nm): nm += "+"
		var S = Game.fresh(); S.diff = d[0]; S["lob"] = 1; start_host(nm,S),"",30); _item(v,"Назад",_page_main,"",23)
const JOIN_TIP := "Хост видит свой адрес в паузе. Если роутер упрямится,\nставьте оба Radmin VPN и вводите адрес оттуда."
func _page_join() -> void:
	var v := _clear("far","Играть с другом"); mback = _page_main; v.add_child(Th.lab("Адрес хозяина мира",16,Th.DIM)); var n := LineEdit.new(); n.text = ip; n.placeholder_text = "например 26.12.34.56"; n.custom_minimum_size.x = 380; n.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; n.add_theme_font_size_override("font_size",22); v.add_child(n); var s := Th.lab("",18,Th.GOLD); var go := func(): ip = n.text.strip_edges(); save_cfg(); s.text = "Ищу остров…" if Net.join(ip) == OK else "Странный адрес."
	n.text_submitted.connect(func(_x): go.call()); _item(v,"Подключиться",go,"",30); v.add_child(s)
	var tip := Th.lab(JOIN_TIP,17,Th.DIM); tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tip.custom_minimum_size.x = 600; v.add_child(tip); _item(v,"Назад",_page_main,"",23)
func load_world(n: String) -> void:
	var q: Dictionary = Game.norm(JSON.parse_string(FileAccess.get_file_as_string("user://saves/%s.json" % n))); var S = Game.fresh(); S.merge(q,true); start_host(n,S)
func start_host(n: String, S: Dictionary) -> void:
	if Net.host() != OK: multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); Net.up = "fail"
	_begin(S,n,{})
func _joined(a: Array) -> void: _begin(a[0],"join",a[1])
func _begin(S: Dictionary, n: String, pl: Dictionary) -> void:
	if cl: cl.queue_free(); cl = null
	if stage3: stage3.queue_free(); stage3 = null; w = null
	game = Game.new(); game.slot = n; add_child(game); var ch = null; var p := "user://chars/%s_%s.json" % [S.wid,Net.pname.validate_filename()]
	if FileAccess.file_exists(p): ch = Game.norm(JSON.parse_string(FileAccess.get_file_as_string(p)))
	game.start(S,ch); for k in pl: game.add_player(k,pl[k])
	gfx_apply()

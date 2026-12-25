class_name Lobby extends Control
# Ожидание перед началом нового мира: все видят, кто пришёл; хозяин жмёт «Начать», и вступление идёт сразу у всех
var game; var ui; var st: Stage; var hs := {}; var names: HBoxContainer; var info: Label; var sig := ""; var t := 0.0
func _init(g, u) -> void:
	game = g; ui = u; set_anchors_preset(Control.PRESET_FULL_RECT); theme = Th.make()
	var bg := ColorRect.new(); bg.color = Color(.035,.042,.05); bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	st = Stage.new(); st.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); st.offset_top = 130; st.offset_bottom = -190; add_child(st); var sv := st.sv
	var en := WorldEnvironment.new(); var E := Environment.new(); E.background_mode = Environment.BG_COLOR; E.background_color = Color(0,0,0,0); E.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.ambient_light_color = Color(.45,.56,.85); E.ambient_light_energy = .8; E.tonemap_mode = Environment.TONE_MAPPER_ACES; E.tonemap_white = 6.0; en.environment = E; sv.add_child(en)
	var dl := DirectionalLight3D.new(); dl.rotation_degrees = Vector3(-30,-35,0); dl.light_color = Color(.70,.80,1); dl.light_energy = 1.7; dl.shadow_enabled = true; dl.directional_shadow_max_distance = 14; sv.add_child(dl)
	var fl := OmniLight3D.new(); fl.position = Vector3(.25,.9,2.15); fl.light_color = Color("ff9a4a"); fl.light_energy = 3.2; fl.omni_range = 8.0; sv.add_child(fl); fl.set_script(load("res://scripts/flick.gd")); var cf := Lib.inst("b_campfire"); cf.position = Vector3(0,0,1.35); cf.scale = Vector3.ONE*.7; sv.add_child(cf); var fr := Lib.inst("fx_fire"); cf.add_child(fr); fr.set_script(load("res://scripts/flick.gd"))
	var cm := Camera3D.new(); cm.fov = 22; sv.add_child(cm); cm.look_at_from_position(Vector3(0,1.6,8.2),Vector3(0,.88,0))
	var tt := Th.lab("Ждём у костра",44,Color("f3e3c3"),true); tt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); tt.grow_horizontal = Control.GROW_DIRECTION_BOTH; tt.offset_top = 34; add_child(tt)
	names = HBoxContainer.new(); names.alignment = BoxContainer.ALIGNMENT_CENTER; names.add_theme_constant_override("separation",26); names.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); names.grow_horizontal = Control.GROW_DIRECTION_BOTH; names.grow_vertical = Control.GROW_DIRECTION_BEGIN; names.offset_bottom = -158; add_child(names)
	var v := VBoxContainer.new(); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.grow_vertical = Control.GROW_DIRECTION_BEGIN; v.offset_bottom = -24; v.add_theme_constant_override("separation",8); add_child(v)
	info = Th.lab("",17,Th.GOLD); info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(info); var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation",12); v.add_child(h)
	if Net.is_host():
		var b := Th.btn("Начать игру",func(): begin(),24); b.custom_minimum_size = Vector2(260,52); h.add_child(b); h.add_child(Th.btn("Скопировать адрес",func(): DisplayServer.clipboard_set(addr()); info.text = "Адрес %s скопирован." % addr(); t = -3.0,18))
	h.add_child(Th.btn("В меню",func(): (game.save() if Net.is_host() else null); Main.me_.to_menu(""),18))
static func radmin() -> String: # у Radmin VPN адреса начинаются с 26
	for a in IP.get_local_addresses(): if a.begins_with("26.") and a.count(".") == 3: return a
	return ""
static func addr() -> String: var r := radmin(); return r if r != "" else Net.ip_ext
func begin() -> void:
	if not Net.is_host(): return
	game.S.erase("lob"); Net.all("begin",[]); game.save()
func _process(d: float) -> void:
	t += d; var k := ""; for p in game.players: var q: Dictionary = game.players[p].info; k += "%d%s%s%s|" % [p,q.name,q.col,q.get("sex","m")]
	for p in hs: if is_instance_valid(hs[p]): hs[p].ax.tick(d,0.0)
	if k != sig: sig = k; _fill()
	if t > .5:
		t = 0.0
		if not Net.is_host(): info.text = "Хозяин начнёт, когда все соберутся."
		else: var r := radmin(); info.text = ("Друзья заходят по адресу Radmin VPN:  %s" % r) if r != "" else {"":"Открываю порт на роутере…","ok":"Друзья заходят по адресу:  %s" % Net.ip_ext,"fail":"Роутер не открыл порт. Включите оба Radmin VPN, адрес появится здесь."}.get(Net.up,"")
func _fill() -> void:
	for p in hs: if is_instance_valid(hs[p]): hs[p].queue_free()
	hs = {}; for c in names.get_children(): c.queue_free()
	var K: Array = game.players.keys(); K.sort(); var n := K.size(); var i := 0
	for p in K:
		var q: Dictionary = game.players[p].info; var a := Player.new(); st.sv.add_child(a); a.setup(null,-1,{"name":"","col":q.col,"trait":q.trait,"sex":q.get("sex","m")}); a.set_process(false); a.label.visible = false; a.set_eq(["","","","","",""]); var x := (i-(n-1)/2.0)*1.55; a.position = Vector3(x,0,-.15+absf(x)*.12); a.mdl.rotation.y = -x*.16; hs[p] = a; i += 1
		var l := Th.lab(str(q.name)+("  · хозяин" if p == 1 else ""),21,(q.col as Color).lightened(.35)); names.add_child(l)

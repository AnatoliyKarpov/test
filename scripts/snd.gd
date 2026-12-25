extends Node
# Звук: шины, эмбиент по биомам и погоде, музыка с переходами, озвучка с субтитрами
var cache := {}
var mus: Array[AudioStreamPlayer] = []
var mi := 0
var cur := ""
var amb := {}
var vo: AudioStreamPlayer
var voq: Array = []
var vo_id := ""
var vol := {"Master":.9,"Music":.55,"Amb":.8,"Sfx":.9,"Voice":1.0}
var lp: Array[AudioEffectLowPassFilter] = []
var hush := 0.0
var ok := true
signal said(id: String)
signal quiet()
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not ResourceLoader.exists("res://audio/music/menu.ogg"): ok = ProjectSettings.load_resource_pack(OS.get_executable_path().get_base_dir().path_join("sound.pck")) # звук лежит рядом с игрой отдельным файлом
	if not ResourceLoader.exists("res://models/hero_m.glb"): ok = ProjectSettings.load_resource_pack(OS.get_executable_path().get_base_dir().path_join("heroes.pck")) and ok
	for b in ["Music","Amb","Sfx","Voice"]:
		var i := AudioServer.bus_count; AudioServer.add_bus(); AudioServer.set_bus_name(i, b); AudioServer.set_bus_send(i, "Master")
		if b != "Voice": var f := AudioEffectLowPassFilter.new(); f.cutoff_hz = 20500; AudioServer.add_bus_effect(i, f); lp.append(f)
	for i in 2: var p := AudioStreamPlayer.new(); p.bus = "Music"; p.volume_db = -60; add_child(p); mus.append(p)
	vo = AudioStreamPlayer.new(); vo.bus = "Voice"; add_child(vo); vo.finished.connect(_vo_next)
	var rv := AudioEffectReverb.new(); rv.room_size = .82; rv.damping = .45; rv.wet = .32; rv.dry = 1.0; rv.spread = 1.0; rv.predelay_msec = 45; rv.hipass = .12; var si := AudioServer.get_bus_index("Sfx"); AudioServer.add_bus_effect(si,rv); rvi = AudioServer.get_bus_effect_count(si)-1; AudioServer.set_bus_effect_enabled(si,rvi,false)
	apply()
var rvi := 0
func cave(on: bool) -> void: AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index("Sfx"),rvi,on) # под землёй всё гулкое
func apply() -> void:
	for b in vol: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), linear_to_db(maxf(.0001, vol[b])))
func st(p: String, loop := false) -> AudioStream:
	if not cache.has(p):
		if not ResourceLoader.exists("res://audio/"+p+".ogg"): push_warning("нет звука "+p); cache[p] = null
		else: cache[p] = load("res://audio/"+p+".ogg"); cache[p].loop = loop
	return cache[p]
func warm() -> void: # частые звуки читаем с диска заранее
	for n in ["pickup","ui_click","craft","equip","block","roll_cloth1","roll_leather1","roll_metal1"]: st("sfx/"+n)
	for k in VAR: for i in VAR[k]: st("sfx/%s%d" % [k,i+1])
const VAR := {"step_v1_":8,"step_v2_":8,"step_v3_":8,"step_v4_":8,"drip":4,"chop":4,"growl":3,"hit_flesh":4,"hit_metal":2,"hurt":4,"f_hurt":4,"mine":4,"step_dirt":5,"step_grass":8,"step_snow":5,"step_stone":5,"step_rock":6,"step_wet":8,"step_mud":6,"step_puddle":6,"dig":4,"roll_cloth":3,"swing_l":3,"swing_m":3,"swing_h":3,"roll_leather":3,"roll_metal":3,"step_water":4,"step_wood":5,"swing":4,"thunder":3,"block_w":4,"wbark":4,"wgrunt":2,"gnaw":3,"cloth":3,"ice":3}
func play(n: String, pos = null, db := 0.0, pv := .08, far := 38.0) -> void:
	if n in ["step_grass","step_dirt"]: n = "step_v%d_" % Main.G.steps # живые записи шагов, набор выбирается в настройках
	if VAR.has(n): n += str(randi_range(1, VAR[n]))
	var s := st("sfx/"+n)
	if s == null: return
	if pos == null:
		var p := AudioStreamPlayer.new(); p.stream = s; p.bus = "Sfx"; p.volume_db = db; p.pitch_scale = randf_range(1-pv, 1+pv); add_child(p); p.play(); p.finished.connect(p.queue_free)
	else:
		if get_viewport().get_audio_listener_3d() and get_viewport().get_audio_listener_3d().global_position.distance_to(pos) > far: return
		var p := AudioStreamPlayer3D.new(); p.stream = s; p.bus = "Sfx"; p.volume_db = db+3; p.max_distance = far; p.unit_size = far*.22; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE; p.pitch_scale = randf_range(1-pv, 1+pv); p.panning_strength = .7; add_child(p); p.global_position = pos; p.play(); p.finished.connect(p.queue_free)
func hum(pl, on: bool) -> void: # резонатор копит звук, пока держат кнопку
	var h: AudioStreamPlayer = get_node_or_null("hum")
	if h == null: if not on: return
	if h == null: h = AudioStreamPlayer.new(); h.name = "hum"; h.bus = "Sfx"; h.stream = st("sfx/reson_ch"); add_child(h)
	var tw := create_tween()
	if on: h.volume_db = -14; h.play(); tw.tween_property(h,"volume_db",-5.0,.7)
	else: tw.tween_property(h,"volume_db",-50.0,.12); tw.tween_callback(h.stop)
func music(n: String, t := 3.0) -> void:
	if n == cur: return
	cur = n; var a := mus[mi]; mi = 1-mi; var b := mus[mi]; var tw := create_tween().set_parallel()
	tw.tween_property(a, "volume_db", -60.0, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if n != "": b.stream = st("music/"+n, n != "ending"); b.volume_db = -34; b.play(); tw.tween_property(b, "volume_db", 0.0, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(func(): if a != mus[mi]: a.stop())
func sting(n: String) -> void:
	var p := AudioStreamPlayer.new(); p.stream = st("music/"+n); p.bus = "Music"; p.volume_db = 5; add_child(p); p.play(); p.finished.connect(p.queue_free)
func ambient(want: Dictionary, d: float) -> void:
	for n in want:
		if not amb.has(n) and want[n] > .02: var p := AudioStreamPlayer.new(); p.stream = st("sfx/"+n, true); p.bus = "Amb"; p.volume_db = -60; add_child(p); p.play(randf()*8); amb[n] = [p, 0.0]
	for n in amb.keys():
		var a: Array = amb[n]; a[1] = move_toward(a[1], want.get(n, 0.0), d*.4); a[0].volume_db = linear_to_db(maxf(.0008, a[1]))
		if a[1] <= 0.0 and want.get(n, 0.0) <= .02: a[0].queue_free(); amb.erase(n)
func set_hush(v: float) -> void:
	if absf(v-hush) < .002: return
	hush = v
	for f in lp: f.cutoff_hz = lerpf(20500, 260, pow(v, .35))
func say(id: String) -> void:
	if not DB.story.lines.has(id) or id == vo_id or id in voq: return
	voq.append(id)
	if vo_id == "": _vo_next()
func _vo_next() -> void:
	if voq.is_empty(): vo_id = ""; quiet.emit(); return
	vo_id = voq.pop_front(); vo.stream = st("vo/"+vo_id); vo.play(); said.emit(vo_id)
	if vo.stream == null: get_tree().create_timer(4).timeout.connect(_vo_next)
func hush_up() -> void: voq.clear(); vo.stop(); vo_id = ""; quiet.emit()

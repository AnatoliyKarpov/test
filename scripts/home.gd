class_name Home extends Node3D
# Руна возврата: своя ячейка, клавиша H, раз в десять минут. Четыре секунды сосредоточения, и ты в лагере
const CD := 600.0
const T := 4.0
var game; var ch := -1.0; var hp0 := 0.0; var at := Vector3.ZERO; var fxs := {}
func setup(g) -> void: game = g
func left() -> float: return maxf(0.0,game.me.port_t-Time.get_unix_time_from_system()) # считается настоящее время, выход из игры не помогает и не мешает
func camp() -> Vector3: # своя кровать, иначе самый большой двор, иначе берег
	var me: Player = game.me
	for id in game._bnear(me.spawn,4.0): if DB.B[game.S.builds[id].t].has("bed"): return me.spawn
	var b := Vector3.INF; var bn := 0; for q in game.raid.bases(): if q[1] > bn: bn = q[1]; b = q[0]
	if b != Vector3.INF: return b+Vector3(1.6,0,1.6)
	for id in game.S.builds: if game.S.builds[id].t == "b_campfire": var c: Dictionary = game.S.builds[id]; return Vector3(c.x+1.8,0,c.z+1.0)
	return me.spawn
func use() -> void:
	var me: Player = game.me
	if ch >= 0: _stop("Возврат прерван."); return
	if me.eq("rn").is_empty(): game.ui.toast("Руна возврата не надета. Её делают на верстаке: камень, медь, олово и кость." if me.count("i_rune") == 0 else "Надень руну в её ячейку: Shift+клик в сумке."); Snd.play("ui_fail",null,-8); return
	if left() > 0: game.ui.toast("Руна остывает: %d:%02d" % [int(left())/60,int(left())%60]); Snd.play("ui_fail",null,-8); return
	if me.dead_t > 0 or me.boat != 0 or me.sleeping or me.air or me.roll_t > 0: return
	if camp().distance_to(me.position*Vector3(1,0,1)) < 12: game.ui.toast("Ты уже дома."); return
	if me.seat != 0: me._unseat()
	me.sit = false; me.block = false; me.vel = Vector3.ZERO; ch = 0.0; hp0 = me.hp; at = me.position; me.ax.play("port",T+.35,true); me.send(Player.ANIMS.find("port"),T+.35); me.lock = T+.2; Net.ask("port",[0,at.x,at.y,at.z,0,0,0])
func _stop(t := "") -> void:
	ch = -1.0; game.me.lock = 0.0; game.me.ax.stop(); Net.ask("port",[9,at.x,at.y,at.z,0,0,0]); if t != "": game.ui.toast(t)
func _process(d: float) -> void:
	for k in fxs.keys(): _fx(k,d)
	if ch < 0 or game.me == null: return
	var me: Player = game.me; ch += d; me.vel = Vector3.ZERO
	if me.hp < hp0-.5 or me.dead_t > 0: _stop("Удар сбил сосредоточение."); return
	if ch > .5 and (Input.is_action_just_pressed("roll") or Input.get_vector("left","right","up","down").length() > .5) and not game.ui.modal(): _stop("Возврат прерван."); return
	if ch >= T:
		ch = -1.0; var c := camp(); var q: Vector3 = c; for i in 14: var e: Vector3 = game.push_builds(game.world.push(c+Vector3(cos(i*2.4),0,sin(i*2.4))*i*.32,.34),.34); if game.gy(e.x,e.z) > -.1 and absf(game.gy(e.x,e.z)-game.gy(c.x,c.z)) < 1.3: q = e; break
		q.y = game.gy(q.x,q.z); me.port_t = Time.get_unix_time_from_system()+CD; Net.ask("port",[1,at.x,at.y,at.z,q.x,q.y,q.z]); me.position = q; me.vel = Vector3.ZERO; game.cam_snap(); for i in 10: game.world.update_view(me.position)
		game.ui.over.color = Color(.75,.95,1,.38); create_tween().tween_property(game.ui.over,"color",Color(.75,.95,1,0),.9); me.lock = .5; game.save_char()
func on(from: int, a: Array) -> void: # у всех на экране: 0 начал, 1 перенёсся, 9 прервал
	var p := Vector3(a[1],a[2],a[3])
	match int(a[0]):
		0: _add(from,p,0); Snd.play("reson",p,-5,.02,46); Snd.play("hush_in",p,-9,.02,46)
		1: _flash(from,p); _add(str(from)+"b",Vector3(a[4],a[5],a[6]),1); Snd.play("teleport",p,1,.02,60); Snd.play("teleport",Vector3(a[4],a[5],a[6]),2,.02,60); if game.players.has(from) and from != multiplayer.get_unique_id(): game.players[from].position = Vector3(a[4],a[5],a[6]); game.players[from].tpos = game.players[from].position
		9: if fxs.has(from): fxs[from].end = true
func _add(k, p: Vector3, st: int) -> void:
	if fxs.has(k): fxs[k].n.queue_free()
	var n := Node3D.new(); add_child(n); n.position = p+Vector3(0,.05,0); var M := []
	for i in 2:
		var m := MeshInstance3D.new(); var s := ShaderMaterial.new(); s.shader = load("res://shaders/port.gdshader"); s.set_shader_parameter("beam",i == 1); m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == 0: var q := PlaneMesh.new(); q.size = Vector2(3.6,3.6); m.mesh = q
		else: var c := CylinderMesh.new(); c.top_radius = 1.05; c.bottom_radius = 1.2; c.height = 6.0; c.cap_top = false; c.cap_bottom = false; m.mesh = c; m.position.y = 3.0
		n.add_child(m); M.append(s)
	var l := OmniLight3D.new(); l.light_color = Color("7fdcff"); l.omni_range = 7.0; l.position.y = 1.2; l.light_energy = 0.0; n.add_child(l)
	var g := GPUParticles3D.new(); g.amount = 70; g.lifetime = 1.6; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING; pm.emission_ring_axis = Vector3.UP; pm.emission_ring_radius = 1.45; pm.emission_ring_inner_radius = 1.0; pm.emission_ring_height = .1; pm.direction = Vector3.UP; pm.spread = 6; pm.initial_velocity_min = 1.0; pm.initial_velocity_max = 2.6; pm.gravity = Vector3.ZERO; pm.orbit_velocity_min = .25; pm.orbit_velocity_max = .45; pm.radial_accel_min = -1.2; pm.radial_accel_max = -.4; pm.scale_min = .5; pm.scale_max = 1.4; pm.color = Color(.5,.95,1.0,.95)
	var qm := QuadMesh.new(); var mk := ShaderMaterial.new(); mk.shader = load("res://shaders/mote.gdshader"); mk.set_shader_parameter("kind",0); mk.set_shader_parameter("sz",Vector2(.13,.13)); mk.set_shader_parameter("gain",1.9); qm.material = mk; g.draw_pass_1 = qm; g.process_material = pm; n.add_child(g)
	fxs[k] = {"n":n,"m":M,"l":l,"g":g,"t":0.0,"st":st,"end":false,"k":0.0 if st == 0 else 1.0,"fl":0.0 if st == 0 else 1.0}
func _flash(k, p: Vector3) -> void:
	if not fxs.has(k): _add(k,p,0)
	fxs[k].fl = 1.0; fxs[k].st = 1; fxs[k].t = 0.0
func _fx(k, d: float) -> void:
	var f: Dictionary = fxs[k]; f.t += d
	if f.st == 0 and not f.end:
		f.k = move_toward(f.k,1.0,d/T)
		if f.t > T+2.5: f.end = true
	else: f.k = move_toward(f.k,0.0,d/1.3); f.g.emitting = false
	f.fl = move_toward(f.fl,0.0,d/.7)
	for m in f.m: m.set_shader_parameter("k",f.k); m.set_shader_parameter("fl",f.fl)
	f.l.light_energy = 3.2*f.k*(.85+.15*sin(f.t*17.0))+5.0*f.fl
	if f.k <= 0 and f.t > 1.6 and f.fl <= 0: f.n.queue_free(); fxs.erase(k)

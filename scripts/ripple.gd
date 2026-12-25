class_name Ripple extends Node
# Живая вода вокруг героя: 24 на 24 метра, 256 на 256 точек. Два холста по очереди считают волну один из другого
const W := 24.0
const N := 256
var game; var vp: Array[SubViewport] = []; var mt: Array[ShaderMaterial] = []; var k := 0; var org := Vector2.ZERO; var q: Array[Vector4] = []; var acc := 0.0; var born := 0
func _init(g) -> void:
	game = g; process_mode = Node.PROCESS_MODE_INHERIT
	for i in 2:
		var v := SubViewport.new(); v.size = Vector2i(N,N); v.disable_3d = true; v.use_hdr_2d = true; v.transparent_bg = false; v.render_target_update_mode = SubViewport.UPDATE_DISABLED; v.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
		var r := ColorRect.new(); r.size = Vector2(N,N); var m := ShaderMaterial.new(); m.shader = load("res://shaders/ripple.gdshader"); r.material = m; v.add_child(r); add_child(v); vp.append(v); mt.append(m)
	for i in 2: mt[i].set_shader_parameter("prev",vp[1-i].get_texture()); mt[i].set_shader_parameter("W",W)
func push(p: Vector3, r: float, a: float) -> void: # толчок: где, радиус в метрах, сила (минус вдавливает)
	if absf(p.x-org.x-W/2) < W*.48 and absf(p.z-org.y-W/2) < W*.48 and q.size() < 30: q.append(Vector4(p.x,p.z,maxf(r,.13),a))
func _process(d: float) -> void:
	if game.me == null or DisplayServer.get_name() == "headless": q.clear(); return
	var env = game.env; var rain: float = env.rain if env.pudl > .02 or game.gy(game.me.position.x,game.me.position.z) < 1.2 else 0.0
	acc = minf(acc+d,.05)
	if acc < 1.0/62: return
	acc -= 1.0/60
	if rain > .03: # каждая капля оставляет свой круг
		for i in int(rain*1.6+randf()): push(Vector3(org.x+randf()*W,0,org.y+randf()*W),.13,-.007-.010*randf())
	var tx := W/N; var no := ((Vector2(game.me.position.x,game.me.position.z-2.0)-Vector2(W,W)/2)/tx).round()*tx; var sh := ((no-org)/tx).round(); org = no
	k = 1-k; var m := mt[k]; m.set_shader_parameter("shift",sh); m.set_shader_parameter("org",org); m.set_shader_parameter("cnt",q.size()); var a := PackedVector4Array(q); a.resize(32); m.set_shader_parameter("sp",a); q.clear()
	vp[k].render_target_update_mode = SubViewport.UPDATE_ONCE; born += 1
	RenderingServer.global_shader_parameter_set("rtex",vp[k].get_texture()); RenderingServer.global_shader_parameter_set("rorg",Vector4(org.x,org.y,W,1.0 if born > 3 else 0.0))

class_name Rite extends Node3D
# Зов: ударь камертоном по алтарю, и камни круга сыграют напев. Повтори его теми же камнями — тот, кто спит, ответит.
var game
var pl := ""; var seq: Array = []; var step := 0; var show_t := 0.0; var playing := false; var left := 0.0; var L: Array = []; var glow := {}
const N := 9; const TONE := [.75,.84375,.9375,1.125,1.25,1.5,1.6875,1.875,2.25]; const GAP := .78
func setup(g) -> void:
	game = g; for i in N: var o := OmniLight3D.new(); o.light_color = Color("ffc46a"); o.omni_range = 5.0; o.light_energy = 0.0; o.visible = false; add_child(o); L.append(o)
func on() -> bool: return pl != ""
func stone(i: int) -> Vector3: # где стоит камень этого круга
	for q in game.world.statics:
		if q[0] == "r_circle" and Vector2(q[1]-game.world.info.poi[pl].x,q[2]-game.world.info.poi[pl].z).length() < 8:
			var sc: float = q[6] if q.size() > 6 and q[6] is float else 1.0; var a := i/float(N)*TAU; var v := Vector2(7*cos(a),-7*sin(a))*sc; v = v.rotated(-q[3]); return Vector3(q[1]+v.x,game.gy(q[1]+v.x,q[2]+v.y),q[2]+v.y)
	var o: Dictionary = game.world.info.poi[pl]; var b := i/float(N)*TAU; return Vector3(o.x+7*cos(b),game.gy(o.x+7*cos(b),o.z-7*sin(b)),o.z-7*sin(b))
func near(p: Vector3) -> int:
	if not on() or playing: return -1
	for i in N: var s := stone(i); if Vector2(s.x-p.x,s.z-p.z).length() < 1.75: return i
	return -1
func ring(i: int, ok := true) -> void:
	var p := stone(i); var a := AudioStreamPlayer3D.new(); a.stream = Snd.st("sfx/chime"); a.bus = "Sfx"; a.volume_db = 5; a.max_distance = 60; a.unit_size = 14; a.pitch_scale = TONE[i] if ok else .42; a.position = p; add_child(a); a.play(); a.finished.connect(a.queue_free)
	glow[i] = 1.0; L[i].position = p+Vector3(0,1.6,0); L[i].visible = true; L[i].light_color = Color("ffc46a") if ok else Color("ff5a3a"); game.fx.ring(p,2.2,Color(1,.78,.42,.8) if ok else Color(1,.3,.2,.8),.5); game.fx.burst(p+Vector3(0,1.4,0),L[i].light_color,12,.05,2.6,.7,-1.5,true)
# хозяин
func begin(k: String) -> void:
	var n := int(k.right(1)); var s := []; while s.size() < [3,4,4,5,5,6][n-1]: var i := randi()%N; if s.is_empty() or s[-1] != i: s.append(i)
	Net.all("rite",[k,s])
func hit(i: int) -> void:
	if not on() or playing: return
	var ok: bool = seq[step] == i; Net.all("rnote",[i,ok])
func on_rite(a: Array) -> void:
	pl = a[0]; seq = a[1]; step = 0; left = 75.0; show_t = 0.0; playing = true; if game.me.position.distance_to(stone(0)) < 40: game.ui.toast("Камни запели. Запомни напев и повтори его: подходи к камням и жми [E].")
func on_note(a: Array) -> void:
	if not on(): return
	ring(int(a[0]),a[1])
	if a[1]:
		step += 1; left = 45.0
		if step >= seq.size():
			var k := pl; pl = ""
			if Net.is_host(): game.call_boss(k)
	else: step = 0; show_t = -1.7; playing = true # сбился: круг повторит
func _process(d: float) -> void:
	for i in glow.keys():
		glow[i] -= d*1.5; L[i].light_energy = 5.0*maxf(0,glow[i]); if glow[i] <= 0: L[i].visible = false; glow.erase(i)
	if not on(): return
	if playing:
		var b := int(floorf(show_t/GAP)); show_t += d; var n := int(floorf(show_t/GAP))
		if n != b and n >= 1 and n <= seq.size(): ring(seq[n-1])
		if show_t > (seq.size()+1.1)*GAP: playing = false
	else:
		left -= d
		if left <= 0:
			if game.me.position.distance_to(stone(0)) < 40: game.ui.toast("Напев стих. Ударь камертоном ещё раз.")
			pl = ""

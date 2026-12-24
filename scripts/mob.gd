class_name Mob extends Node3D
var game
var id := 0
var type := ""
var def := {}
var mdl: Node3D
var ap: AnimationPlayer
var mat: ShaderMaterial
var hp := 1.0
var mhp := 1.0
var dead := false
var stun := 0.0
var yaw := 0.0
var tpos := Vector3.ZERO
var tyaw := 0.0
var frac := 1.0
var seen := 0.0
var anim := ""
var bar: Node3D
var vt := 0.0
# --- ИИ хоста ---
var home := Vector3.ZERO
var st := "idle"
var stt := 0.0
var goal := Vector3.ZERO
var tgt := 0
var cd := 1.0
var vel := Vector3.ZERO
var zone := -1
var phase := 0
var pi := 0
var charge := 0.0
var cdir := Vector3.ZERO
var stuck := 0.0
var enr := 0.0
var born := 0.0
var fly := 0.0
var anim_code := 0
var aware := 0.0          # 0 не видит, 1 заметил
var lastp := Vector3.ZERO
var panic := 0.0
var prey: Mob
var hunger := 0.0
var eye: Label3D
var nat := {}
static var NAT := {}
const AN := ["idle","walk","run","graze"]

func setup(g, i: int, t: String, p: Vector3) -> void:
	game = g; id = i; type = t; def = DB.M[t]; mdl = Lib.actor(def.get("mdl",t)); add_child(mdl); hunger = randf_range(8,60); ap = mdl.get_meta("ap"); mat = mdl.get_meta("mat"); position = p; tpos = p; home = p; goal = p; mhp = def.hp; hp = mhp; fly = .5 if def.has("fly") and not def.has("boss") else 0.0; yaw = randf()*TAU; tyaw = yaw
	if def.has("glow"): var l := OmniLight3D.new(); l.light_color = Color(def.glow); l.omni_range = 5.0; l.light_energy = 1.6; l.position.y = 1.3; add_child(l)
	if type == "boss6" or type == "boss4": var l := OmniLight3D.new(); l.light_color = Color(def.col); l.omni_range = 12.0; l.light_energy = 2.5; l.position.y = 4; add_child(l)
	mdl.scale = Vector3.ONE*(.94+.12*fposmod(i*.37,1.0))*def.get("scl",1.0) if not def.has("boss") else Vector3.ONE
	if NAT.is_empty(): NAT = JSON.parse_string(FileAccess.get_file_as_string("res://data/anims.json"))
	nat = NAT.get(def.get("mdl",t),{})
	if def.has("elite"): mat.set_shader_parameter("tint",Color(.72,.70,.74)); var l := Label3D.new(); l.text = DB.mob_name(t); l.position.y = 1.9+def.r*2.0; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.font_size = 40; l.pixel_size = .008; l.outline_size = 12; l.modulate = Color("ffcf8a"); l.no_depth_test = true; add_child(l)
	if not def.has("boss"): eye = Label3D.new(); eye.position.y = 1.7+def.r*1.7+fly; eye.billboard = BaseMaterial3D.BILLBOARD_ENABLED; eye.font_size = 64; eye.pixel_size = .009; eye.outline_size = 14; eye.no_depth_test = true; eye.visible = false; add_child(eye)
	if type == "echo": pass
	_play("idle"); vt = randf()*6
	mat.set_shader_parameter("rim_amt", .5 if type in ["echo","brute2","boss6"] else .25)
func _play(a: String, sp := 1.0, bl := .15) -> void:
	if ap.has_animation(a): anim = a; ap.play(a, bl, sp)
func do_anim(a: String, dur: float) -> void:
	if ap.has_animation(a): anim = a; ap.play(a, .08, ap.get_animation(a).length/dur); set_meta("al", dur)
func flash() -> void: var tw := create_tween(); tw.tween_method(func(v): mat.set_shader_parameter("flash", v), .9, 0.0, .18)
func hurt(d: float, crit: bool, f: float) -> void:
	frac = f; flash(); game.fx.num(position+Vector3(0,1.6 if def.r < 1 else 3.4,0), str(int(ceil(d))), Color("ffd27a") if crit else Color.WHITE, 1.25 if crit else 1.0)
	aware = 1.0; var c := {"wood":"6b4f33","boss2":"6b4f33","probe":"ffb45a","boss4":"6ff0e0","shard":"6ff0e0","echo":"9fd8ff","boss6":"9fd8ff","husk":"b9bdb9","brute2":"9fd8ff","wisp":"d8ffb0","drowned":"4f7a5a","toad":"8fae3a"}; game.fx.burst(position+Vector3(0,1,0), Color(c.get(def.get("mdl",type),"7a1712")), 18, .042, 3.8, .5, 11); _bar()
	if not def.has("boss") and get_meta("al",0.0) <= 0 and def.r < .85: do_anim("hurt", .3)
func _bar() -> void:
	if def.has("boss"): return
	if bar == null:
		bar = Node3D.new(); add_child(bar); bar.position.y = 1.35+def.r*1.6+fly
		for k in 2: var s := Sprite3D.new(); var im := Image.create(2,2,false,Image.FORMAT_RGBA8); im.fill(Color.WHITE); s.texture = ImageTexture.create_from_image(im); s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.no_depth_test = true; s.shaded = false; s.modulate = Color(0,0,0,.65) if k == 0 else Color("d8493a"); s.scale = Vector3(52,5,1) if k == 0 else Vector3(50,3.4,1); s.render_priority = k; s.name = "b%d" % k; bar.add_child(s)
	bar.visible = frac < 1 and not dead; bar.get_node("b1").scale.x = 50*maxf(.01,frac); set_meta("bt", 6.0)
func kill() -> void:
	dead = true; frac = 0; if bar: bar.visible = false
	if eye: eye.visible = false
	set_meta("al", 99.0); do_anim("death", 1.0 if not def.has("boss") else 2.6)
	if type in Life.CORP: get_tree().create_timer(1.3).timeout.connect(queue_free); return
	var L := 3.0 if not def.has("boss") else 7.0; var tw := create_tween(); tw.tween_interval(L); tw.tween_property(self, "position:y", position.y-1.2-def.r, 1.6); tw.tween_callback(queue_free)
	if type in ["husk","echo","brute2","boss6"]: game.fx.smoke(position+Vector3(0,1,0), Color(.75,.8,.85), 1.2+def.r, 14)
func _process(d: float) -> void:
	if dead: return
	stun = maxf(0, stun-d)
	if has_meta("al") and get_meta("al") > 0: set_meta("al", get_meta("al")-d)
	if has_meta("bt") and get_meta("bt") > 0: set_meta("bt", get_meta("bt")-d); if get_meta("bt") <= 0 and bar: bar.visible = false
	var o := position
	if Net.is_host(): ai(d)
	else: position = position.lerp(tpos, minf(1,d*9)) if position.distance_to(tpos) < 12 else tpos; yaw = lerp_angle(yaw, tyaw, minf(1,d*10)); seen += d
	position.y = lerpf(position.y, maxf(game.gy(position.x,position.z), -.7)+fly, minf(1,d*12)); mdl.rotation.y = yaw
	var sp := Vector2(position.x-o.x, position.z-o.z).length()/maxf(d,.001); vel = vel.lerp((position-o)/maxf(d,.001), minf(1,d*8))
	if get_meta("al",0.0) <= 0:
		var hs := Vector2(vel.x,vel.z).length(); var w := "idle"; var tr: bool = ap.has_animation("trot"); var wl: float = maxf(def.walk*1.35,1.5); var md: float = lerpf(def.walk,def.run,.62)
		if hs > .22: w = "walk" if hs < wl else ("trot" if tr and hs < md else "run")
		elif st == "sleep" and ap.has_animation("sleep"): w = "sleep"
		elif st in ["graze","eat"] and ap.has_animation("graze"): w = "graze"
		if anim != w and (w in ["idle","sleep","graze"] or anim in ["idle","sleep","graze"] or get_meta("aw",0.0) <= 0): _play(w, 1.0, .22 if w != "sleep" else .7); set_meta("aw",.25)
		set_meta("aw",get_meta("aw",0.0)-d)
		if anim in ["walk","trot","run"]: var nt: float = nat.get(anim,hs)*mdl.scale.x; ap.speed_scale = clampf(hs/maxf(.2,nt), .45, 1.9)
		else: ap.speed_scale = 1.0
	else: ap.speed_scale = 1.0
	if sp > .3 and not def.has("fly"): # следы зверя
		set_meta("fs",get_meta("fs",0.0)+sp*d)
		if get_meta("fs") > (.42+def.r*.9):
			set_meta("fs",0.0); set_meta("fr",not get_meta("fr",false)); var bi: int = game.world.biome(position.x,position.z)
			if bi in [3,4,5] and position.distance_to(game.me.position) < 34 and position.y > .1: var side: float = .5*def.r*(1 if get_meta("fr") else -1); game.fx.print_(position+Vector3(cos(yaw),0,-sin(yaw))*side,yaw,.5 if bi == 5 else .28)
	_eye(d); vt -= d
	if vt < 0 and st == "sleep": vt = 8
	if vt < 0:
		vt = randf_range(6,16)
		if def.snd != "" and not def.has("boss"): Snd.play(def.snd, position, -7, .15, 30)
	if def.has("boss") and sp > .5: set_meta("ft", get_meta("ft",0.0)+sp*d); if get_meta("ft") > 3.4: set_meta("ft",0.0); Snd.play("slam", position, -12, .2, 45); game.cam_shake(position, .1)

# ================= ИИ =================
func _near() -> Array:
	var b := 0; var bd := 1e9
	for k in game.players:
		var p = game.players[k]
		if p.has_meta("dead") and p.get_meta("dead"): continue
		var q := Vector2(p.position.x-position.x, p.position.z-position.z).length()
		if q < bd: bd = q; b = k
	return [b, bd]
func ai(d: float) -> void:
	born += d; cd -= d; stt -= d; enr = maxf(0, enr-d)
	if stun > 0: return
	if st == "wind":
		if stt <= 0: st = "chase"; stt = .0
		return
	if st == "charge":
		charge -= d; var np = position+cdir*def.run*1.9*d; if game.world.climb(position,np).distance_to(np) > .02: charge = 0
		var q: Vector3 = game.push_builds(game.world.push(np, def.r), def.r)
		if charge <= 0 or q.distance_to(np) > .12 or game.gy(q.x,q.z) < -.9: st = "chase"; cd = def.cd; if q.distance_to(np) > .12: game.hit_build(position+cdir*1.2, def.dmg*1.5)
		position.x = q.x; position.z = q.z; return
	panic = maxf(0,panic-d); var n := _near(); var t: int = n[0]; var dist: float = n[1]; var P = game.players.get(t)
	if P == null or dist > 95: aware = 0; _calm(d); return
	var bs: bool = def.has("boss"); _look(P, dist, d)
	if def.ai == "flee":
		if aware >= 1 or enr > 0 or panic > 0:
			if st != "flee": st = "flee"; for k in game.mobs: var m = game.mobs[k]; if m.type == type and not m.dead and m.position.distance_to(position) < 15: m.panic = maxf(m.panic,3.5)
			var fr: Vector3 = P.position; if prey and is_instance_valid(prey) and not prey.dead: fr = prey.position
			var a: Vector3 = position-fr; if panic > 5 and aware < .9: a = goal-position
			a.y = 0; _move(a.normalized().rotated(Vector3.UP, sin(born*1.3+id)*.5), def.run*(1.0 if born < 9 or panic < 6 else .84), d); return
		if aware > .4: st = "look"; yaw = lerp_angle(yaw, atan2(lastp.x-position.x,lastp.z-position.z), d*4); return
		_calm(d); return
	if not bs and enr <= 0:
		if st == "chase" and aware < .3: st = "idle"; aware = 0; goal = home; stt = 5
		elif st != "chase" and aware < 1:
			if aware > .4: # насторожился: смотрит, потом идёт проверить
				if st != "look": st = "look"; stt = 0
				stt += d*2; yaw = lerp_angle(yaw, atan2(lastp.x-position.x,lastp.z-position.z), d*4.5)
				if aware > .62 and stt > .8 and position.distance_to(lastp) > 1.5: _move((lastp-position).normalized()*Vector3(1,0,1), def.walk*1.15, d)
				return
			_calm(d); return
	if not (bs and st != "chase" and dist > def.sense) and position.distance_to(home) > (55 if not bs else 48) and enr <= 0 or bs and dist > def.sense and enr <= 0:
		if bs and st == "chase" and dist > 60: hp = minf(mhp, hp+mhp*.01*d*10)
		aware = 0; _wander(d); return
	if st != "chase":
		st = "chase"; cd = maxf(cd, .55)
		for k in game.mobs: var m = game.mobs[k]; if m != self and m.type == type and not m.dead and m.position.distance_to(position) < 10: m.aware = maxf(m.aware,.95); m.lastp = lastp
		if def.has("call") and randf() < .5: Net.all("snd", [def.call, position.x, position.z, 2, 70])
		elif def.has("elite"): Net.all("snd", ["roar4", position.x, position.z, 0, 80])
	var v: Vector3 = P.position-position; v.y = 0; var u := v.normalized(); var face := atan2(u.x,u.z); var ad := absf(angle_difference(face, yaw))
	# огонь отпугивает Тихих
	if type == "husk" and game.near_fire(P.position, 4.5) and dist < 9 and enr <= 0: _move(-u.rotated(Vector3.UP,.7), def.walk*1.6, d); return
	if def.has("boss"): _boss(d, P, u, dist, face, ad); return
	var want: float = def.reach*.75+def.r*.4
	if def.ai == "range":
		var rg: float = def.rng
		if cd <= 0 and dist < rg*1.15 and dist > 3 and ad < .5: _ranged(face, dist); return
		if dist < rg*.45: _move(-u, def.run*.7, d); yaw = lerp_angle(yaw, face, d*8); return
		if dist < rg*.9: _move(u.rotated(Vector3.UP, PI/2*(1 if id%2 else -1)), def.walk, d); yaw = lerp_angle(yaw, face, d*8); return
	if def.ai == "charge" and cd <= 0 and dist > 3.5 and dist < 9 and ad < .4: _tele(2, position, face, 8.0, def.r+.35, .65, def.dmg*1.2, "", 1); _wind("attack1", .65); stt = .72; cdir = Vector3(sin(face),0,cos(face)); get_tree().create_timer(.65).timeout.connect(func(): if not dead and stun <= 0: st = "charge"; charge = .8); cd = 3.2; return
	if dist < want+.3:
		yaw = lerp_angle(yaw, face, minf(1,d*9))
		if cd <= 0 and ad < .6:
			if def.has("alt") and randf() < .35: var w: float = def.wind*1.7; _wind("slam", w/.5); stt = w+.35; _tele(1, position+Vector3(sin(yaw),0,cos(yaw))*def.r, yaw, def.reach*1.15, 0, w, def.dmg*1.25, def.get("st",""), 1)
			else: _wind("attack1", def.wind/.5); stt = def.wind+.25; _tele(0, position, yaw, def.reach+def.r*.4, .85, def.wind, def.dmg, def.get("st",""), .001 if def.r < .85 else 1)
			cd = def.cd*randf_range(.85,1.3)
		return
	# не толпиться
	var side := Vector3.ZERO
	for k in game.mobs: var m = game.mobs[k]; if m != self and not m.dead: var q: Vector3 = position-m.position; q.y = 0; if q.length() < def.r+m.def.r+.4 and q.length() > .01: side += q.normalized()*.8
	_move((u+side).normalized(), def.run*(1.0 if dist > 4 else .85), d)
func _wind(a: String, dur: float) -> void: st = "wind"; stt = dur*.62; do_anim(a, dur); Net.all("manim", [id, a, dur]) if multiplayer.get_peers().size() else null
func _tele(sh: int, p: Vector3, y: float, r: float, arc: float, delay: float, dmg: float, s: String, vis) -> void: Net.all("tele", [[id, sh, p.x, p.z, y, r, arc, delay, dmg, s, vis]]); if sh in [0,1]: get_tree().create_timer(delay).timeout.connect(func(): if not dead: game.hit_build(p+Vector3(sin(y),0,cos(y))*(r*.5 if sh == 0 else 0.0), dmg, r*.6))
func _ranged(face: float, dist: float) -> void:
	_wind("cast", 1.0); stt = .75; cd = def.cd*randf_range(.9,1.4); yaw = face; var n: int = def.get("n",1); var dm: float = def.dmg/(1.0 if n == 1 else 1.6)
	get_tree().create_timer(.55).timeout.connect(func():
		if dead or stun > 0: return
		var a := []
		for i in n: a.append([id, position.x+sin(face)*.6, position.y+1.1, position.z+cos(face)*.6, face+(i-(n-1)/2.0)*.24, 10.5, dm, def.col, def.get("st",""), 1.6, "orb", 0, ""])
		Net.all("proj", a); Net.all("snd", ["cast", position.x, position.z, -8, 30]))
# взгляд и слух
func _look(P, dist: float, d: float) -> void:
	if def.has("boss"): aware = 1.0 if dist < def.sense else 0.0; return
	var sn: bool = P.pstate & 32; var qt: float = DB.I[P.eqv[5]].get("quiet",1.0) if P.eqv[5] != "" else 1.0; var ng: float = game.night(); var lit: bool = P.eqv[1] in ["w_torch","w_lantern"]
	var rg: float = def.sense*1.45*(1.0-(.32*ng if not lit else -.15*ng))*(.55 if sn else 1.0)*qt*({"fog":.62,"rain":.85,"storm":.75}.get(game.weather,1.0)); if sn and game.world.grass_at(P.position.x,P.position.z) > .45: rg *= .68
	if st in ["sleep","eat"]: rg *= .3 if st == "sleep" else .7
	if P.boat != 0: rg *= .7
	var an := absf(angle_difference(atan2(P.position.x-position.x,P.position.z-position.z), yaw)); var g := 0.0
	if dist < rg and an < 1.0: g = (1.0-.75*dist/rg)*2.1
	elif dist < rg*.55 and an < 1.85: g = .7*(1.0-dist/(rg*.55))
	if g > 0 and dist > 2.5 and not _los(P.position): g = 0
	var nr: float = (1.2 if sn else {"run":10.5,"jog":6.0,"walk":4.0}.get(P.anim,1.6))*qt; if P.ax.act != "" and P.ax.act.substr(0,2) in ["sw","ax","mi","sp"]: nr = maxf(nr,12)
	if P.anim == "sneak" and P.vel.length() < .4: nr = .5
	if dist < nr: g += .45+1.0*(1.0-dist/nr)
	if g > 0: aware = minf(1.0,aware+g*d); lastp = P.position
	else: aware = maxf(0,aware-d*(.13 if st == "chase" else .2))
	if panic > 0 and def.ai != "flee": aware = 1
func _los(q: Vector3) -> bool:
	var a := position+Vector3(0,1.2,0); var b := q+Vector3(0,1.1,0)
	for i in range(1,6): var p := a.lerp(b,i/6.0); if game.world.h(p.x,p.z) > p.y or game.wall_at(p): return false
	return true
func _eye(d: float) -> void:
	if eye == null: return
	var ch = st == "chase" or (aware >= 1.0 and def.ai != "flee"); if ch and not get_meta("ch",false): set_meta("sp",.9); if position.distance_to(game.me.position) < 25 and def.ai != "flee": Snd.play("ui_fail",position,-10,.1,30)
	set_meta("ch",ch); var sp: float = get_meta("sp",0.0); set_meta("sp",maxf(0,sp-d)); eye.visible = not dead and (sp > 0 or not ch and aware > .12)
	if not eye.visible: return
	if sp > 0: eye.text = "!"; eye.modulate = Color("ff6a4a"); eye.scale = Vector3.ONE*(1.0+.8*maxf(0,sp-.65)*3)
	else: eye.text = "?"; eye.modulate = Color(1,.95-.35*aware,.75-.55*aware,clampf(aware*1.8,.25,1)); eye.scale = Vector3.ONE*(.7+.4*aware)
# обычная жизнь: сон, стадо, охота
func _calm(d: float) -> void:
	if st == "eat": stt -= 0.0; if stt <= 0: st = "idle"; stt = 3; hunger = randf_range(120,260)
	if st == "eat": return
	if st == "hunt": _hunt(d); return
	if type in ["deer","hare","boar","bear","wolf","wolf2"] and (game.night() > .6) == (not type in ["wolf","wolf2"]) and not game.hush_on and enr <= 0 and not (type in ["wolf","wolf2"] and game.night() > .2) and ap.has_animation("sleep"):
		if position.distance_to(home) > 9: _wander(d); return
		if st != "sleep": stt = randf_range(1,6) if get_meta("sl",0) == 0 else stt; set_meta("sl",1); if stt <= .1: st = "sleep"
		if st == "sleep": return
	else: if st == "sleep": st = "idle"; stt = 1
	if has_meta("sl"): remove_meta("sl")
	if type in ["wolf","wolf2"]:
		hunger -= d
		if hunger < 0:
			hunger = 9; var bd := 30.0
			for k in game.mobs: var m = game.mobs[k]; if m.type in ["deer","hare"] and not m.dead and m.position.distance_to(position) < bd: bd = m.position.distance_to(position); prey = m; st = "hunt"; stt = 16
			if st == "hunt": Net.all("snd",["howl",position.x,position.z,-4,70])
	_wander(d)
func _hunt(d: float) -> void:
	if prey == null or not is_instance_valid(prey) or prey.dead or stt <= 0: st = "idle"; hunger = 40; prey = null; goal = home; return
	var v: Vector3 = prey.position-position; v.y = 0; var l := v.length(); prey.panic = maxf(prey.panic,2.0); prey.prey = self
	if l < 1.5:
		yaw = atan2(v.x,v.z)
		if cd <= 0: cd = .9; do_anim("attack1",.6); Net.all("manim",[id,"attack1",.6]); prey.hp -= def.dmg*.9; Net.all("mhurt",[prey.id,def.dmg*.9,false,clampf(prey.hp/prey.mhp,0,1)]); if prey.hp <= 0: game.prey_die(prey); for k in game.mobs: var m = game.mobs[k]; if m.type == type and m.prey == prey: m.st = "eat"; m.stt = randf_range(14,24); m.yaw = atan2(prey.position.x-m.position.x,prey.position.z-m.position.z)
		return
	_move(v.normalized(), def.run*(1.32 if stt > 6 else 1.12), d)
func _wander(d: float) -> void:
	if st == "chase": goal = home; stt = 6
	if stt <= 0:
		st = ["walk","idle","graze"].pick_random(); stt = randf_range(2.5,8)
		if st == "walk": goal = home+Vector3(randf_range(-9,9),0,randf_range(-9,9))
	elif st != "walk" and position.distance_to(home) < 14: return
	else: st = "walk"
	var v := goal-position; v.y = 0
	if v.length() < .6: st = "idle"; return
	_move(v.normalized(), def.walk if position.distance_to(home) < 20 else def.run*.7, d)
func _move(u: Vector3, sp: float, d: float) -> void:
	var np: Vector3 = game.world.climb(position,position+u*sp*d) if not def.has("fly") else position+u*sp*d; if st in ["walk"] and np.distance_to(position) < sp*d*.3: st = "idle"
	var h0: float = game.gy(position.x,position.z); var q: Vector3 = game.world.push(np, def.r*.8); var b: Vector3 = game.push_builds(q, def.r*.8)
	if b.distance_to(q) > .02 and st == "chase":
		stuck += d
		if stuck > .5: stuck = 0; do_anim("attack1", .8); Net.all("manim", [id,"attack1",.8]); game.hit_build(position+u*(def.r+.7), def.dmg*1.2); st = "wind"; stt = .8
	else: stuck = maxf(0, stuck-d*.5)
	var h1: float = game.gy(b.x,b.z)
	if h1 < -.95 and h1 < h0 and not def.has("fly"): b = position; goal = home
	position.x = b.x; position.z = b.z
	yaw = lerp_angle(yaw, atan2(u.x,u.z), minf(1,d*7))

func _boss(d: float, P, u: Vector3, dist: float, face: float, ad: float) -> void:
	var f := hp/mhp; var np: int = def.pat.size(); var ph := mini(np-1, int((1-f)*np))
	if ph > phase: phase = ph; Net.all("snd", [def.snd, position.x, position.z, 6, 120]); Net.all("bphase", [id, phase]); _wind("cast", 1.6); stt = 1.4; cd = .6; Net.all("tele", [[id,3,position.x,position.z,0,16.0,0,1.5,def.dmg*.6,"",1]]); return
	var want: float = def.reach*.8
	if cd > 0 or (ad > .7 and dist < 12):
		if dist > want: _move(u, def.run*(.75 if cd > 0 else 1.0)*(1+.12*phase), d)
		else: yaw = lerp_angle(yaw, face, minf(1,d*4))
		return
	var L: Array = def.pat[phase]; var k: String = L[pi%L.size()]; var fast := 1.0-.13*phase
	if k == "melee" and dist > def.reach+1.0:
		if dist < 16:
			_move(u, def.run*(1.1+.12*phase), d)
			if born-get_meta("cs",born) > 3.0: pi += 1; set_meta("cs", born)
		else: pi += 1
		if not has_meta("cs"): set_meta("cs", born)
		return
	pi += 1; remove_meta("cs"); cd = def.cd*fast*randf_range(.8,1.2); var D: float = def.dmg; var s: String = def.get("st",""); yaw = face; var p := position
	match k:
		"melee": var w: float = def.wind*fast; _wind("attack1", w/.5); stt = w+.35; _tele(0, p, face, def.reach+def.r*.6, 1.05, w, D, s, 1); if phase > 0: get_tree().create_timer(w+.45).timeout.connect(func(): if not dead and stun <= 0: do_anim("attack1", .9); Net.all("manim",[id,"attack1",.9]); _tele(0, position, yaw, def.reach+def.r*.6, 1.05, .45, D*.9, s, 1)); stt = w+1.0
		"slam": var w := 1.15*fast; _wind("slam", w/.52); stt = w+.5; _tele(1, p, face, def.reach*1.35, 0, w, D*1.35, s, 1); if phase > 0: get_tree().create_timer(w).timeout.connect(func(): if not dead: Net.all("tele", [[id,3,p.x,p.z,0,17.0,0,1.5,D*.7,"",1]]))
		"charge": var w := .9*fast; _wind("attack1", w/.5); _tele(2, p, face, 15.0, def.r+.5, w, D*1.2, s, 1); cdir = Vector3(sin(face),0,cos(face)); st = "wind"; stt = w+.05; get_tree().create_timer(w).timeout.connect(func(): if not dead and stun <= 0: st = "charge"; charge = 1.0; Net.all("snd",[def.snd,position.x,position.z,0,60]))
		"volley": _wind("cast", 1.3); stt = 1.1; for w2 in 1+phase: get_tree().create_timer(.65+.45*w2).timeout.connect(func():
				if dead: return
				var a := []; var n := 12+4*phase if def.boss in [4,6] and w2%2 == 0 else 5+2*phase; var full := n >= 12; var fc := atan2(P.position.x-position.x, P.position.z-position.z) if is_instance_valid(P) else yaw
				for i in n: a.append([id, position.x, position.y+1.3, position.z, (TAU*i/n+w2*.2) if full else fc+(i-(n-1)/2.0)*.2, 9.0+phase, D*.55, def.col, s, 2.6, "orb", 0, ""])
				Net.all("proj", a); Net.all("snd", ["cast",position.x,position.z,0,60]))
		"rain": _wind("cast", 1.6); stt = 1.2; for w2 in 3+phase*2: get_tree().create_timer(.4+.42*w2).timeout.connect(func():
				if dead: return
				var a := []
				for k2 in game.players: var q = game.players[k2]; if q.position.distance_to(position) < 45: a.append([id,1,q.position.x+q.vel.x*.35,q.position.z+q.vel.z*.35,0,2.3+.25*phase,0,.95,D*.8,s,1])
				for i in 2+phase: a.append([id,1,position.x+randf_range(-13,13),position.z+randf_range(-13,13),0,2.3,0,1.1,D*.8,s,1])
				Net.all("tele", a))
		"ring": _wind("slam", 1.7); stt = 1.6; for w2 in 1+phase: get_tree().create_timer(.85+.75*w2).timeout.connect(func(): if not dead: Net.all("tele", [[id,3,position.x,position.z,0,20.0,0,1.9,D*.75,"",1]]); Net.all("snd", ["bell_mid",position.x,position.z,2,90]))
		"summon":
			var c := 0
			for k2 in game.mobs: if game.mobs[k2].type == def.add and not game.mobs[k2].dead and game.mobs[k2].position.distance_to(position) < 40: c += 1
			if c >= 4+game.players.size(): cd = .1; return
			_wind("cast", 1.5); stt = 1.3; for i in 1+phase+game.players.size()/2: var a := randf()*TAU; var m = game.spawn(def.add, position+Vector3(cos(a),0,sin(a))*7); m.enr = 40; m.set_meta("add", id)

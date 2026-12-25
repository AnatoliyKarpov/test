class_name Life extends Node3D
# Живой мир: птицы, бабочки, рыбы, туши и кости, путник на дороге, лодки, рыбалка, редкие чудеса
var game
var flies := []
var fish := []
var ft := 0.0
var skyt := 90.0
var npcs := {}
var cnodes := {}          # туша -> узел
var wh: Node3D
var wt := -1.0
var wyaw := 0.0
var dript := 3.0
var bob: MeshInstance3D   # поплавок
var fst := 0              # 0 нет, 1 ждём, 2 клюёт, 3 тянем
var ftm := 0.0
var fpos := Vector3.ZERO
var line: MeshInstance3D
var wlen := []
var wtot := 0.0
var fires := {}
var huntt := 70.0

func setup(g) -> void:
	game = g
	var qm := QuadMesh.new(); qm.size = Vector2.ONE
	for i in 11:
		var b := MeshInstance3D.new(); b.mesh = qm; var k := ShaderMaterial.new(); k.shader = load("res://shaders/mote.gdshader"); k.set_shader_parameter("kind",3); k.set_shader_parameter("sz",Vector2(.24,.21)*randf_range(.8,1.15)); k.set_shader_parameter("ph0",i*1.7); k.set_shader_parameter("tint",[Color(.95,.50,.14),Color(.96,.90,.62),Color(.42,.62,.95),Color(.93,.93,.90),Color(.86,.32,.20)][i%5]); b.material_override = k; b.custom_aabb = AABB(Vector3(-.3,-.3,-.3),Vector3(.6,.6,.6)); b.visible = false; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(b); flies.append({"n":b,"c":Vector3(9999,0,0),"a":randf()*9})
	for i in 7: var f := Lib.inst("fish","low"); f.visible = false; f.scale = Vector3.ONE*randf_range(.8,1.5); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f); fish.append({"n":f,"p":Vector3(9999,0,0),"y":randf()*TAU,"t":0.0,"j":randf_range(6,30)})
	var W: Array = game.world.info.get("walk",[]); wlen = [0.0]
	for i in range(1,W.size()): wtot += Vector2(W[i][0]-W[i-1][0],W[i][1]-W[i-1][1]).length(); wlen.append(wtot)
	for s in game.world.info.st: if s[4] == "npc": _npc(s[5],{"name":DB.story.npc[s[5]].n,"col":Color("4f7f8f"),"trait":"cook"},["","","h_1","","l_1",""]); npcs[s[5]].home = Vector3(s[1],0,s[2])
	if wtot > 0: _npc("trader",{"name":DB.story.npc.trader.n,"col":Color("8a6a2f"),"trait":"scout"},["","w_lantern","h_1","b_1","l_1","t_cape"])
func _npc(k: String, inf: Dictionary, e: Array) -> void:
	var p := Player.new(); add_child(p); p.setup(game,-10-npcs.size(),inf); p.set_process(false); p.set_eq(e); p.label.text = inf.name; p.label.font_size = 30; p.label.modulate = Color("e8d9b0"); npcs[k] = {"n":p,"home":Vector3.ZERO,"say":0.0}

# ---------- путник: где он сейчас, решает только время ----------
func trader_at(t: float) -> Array: # [позиция, угол, идёт ли]
	var D := Game.DAY; var day := floorf(t/D); var f := t/D-day; var on := f > .28 and f < .76; var s := (day*.48+clampf(f-.28,0,.48))*D*1.25; s = fposmod(s,wtot*2); var back := s > wtot; if back: s = wtot*2-s
	var W: Array = game.world.info.walk; var i := 1
	while i < wlen.size()-1 and wlen[i] < s: i += 1
	var k: float = (s-wlen[i-1])/maxf(.01,wlen[i]-wlen[i-1]); var a := Vector2(W[i-1][0],W[i-1][1]); var b := Vector2(W[i][0],W[i][1]); var p := a.lerp(b,k); var u := (b-a).normalized()*(-1 if back else 1); p += Vector2(-u.y,u.x)*sin(s*.05)*1.2
	return [Vector3(p.x,0,p.y),atan2(u.x,u.y),on]
func _npc_tick(d: float) -> void:
	var me: Player = game.me
	for k in npcs:
		var q: Dictionary = npcs[k]; var n: Player = q.n; var tp: Vector3; var yw := 0.0; var go := false
		if k == "trader": var r := trader_at(game.S.t-q.get("lag",0.0)); tp = r[0]; yw = r[1]; go = r[2]; tp = game.world.push(game.push_builds(tp,.4),.45)
		else: tp = q.home; yw = .4; go = false
		var dist := tp.distance_to(Vector3(me.position.x,0,me.position.z)); n.visible = dist < 60
		if not n.visible: n.position = tp; _campfire(k,false,tp); continue
		var o := n.position; var near := false; for pk in game.players: if Vector2(game.players[pk].position.x-o.x,game.players[pk].position.z-o.z).length() < (6.0 if q.get("nr",false) else 4.2): near = true
		q["nr"] = near; tp.y = game.gy(tp.x,tp.z)
		if k == "trader": q["lag"] = clampf(q.get("lag",0.0)+(d if near and go else (-d*.35 if q.get("lag",0.0) > 0 else 0.0)),0.0,Game.DAY*.3) # пока говорят, его дорога ждёт, потом он понемногу нагоняет
		if o.distance_to(tp) > 12 and not near: o = tp; n.position = tp
		if near and go: yw = atan2(me.position.x-o.x,me.position.z-o.z); tp = o
		elif go: tp = o.move_toward(tp,d*(2.4 if o.distance_to(tp) > 1 else 1.3))
		tp.y = game.gy(tp.x,tp.z); n.vel = n.vel.lerp((tp-o)/maxf(d,.001),minf(1,d*8)); n.position = tp
		n.yaw = lerp_angle(n.yaw,yw if not near else atan2(me.position.x-o.x,me.position.z-o.z),minf(1,d*5)); n.pstate = 0 if go or near else 4; n._animate(d); _campfire(k,k == "trader" and not go,tp)
func _campfire(k: String, on: bool, p: Vector3) -> void:
	if game.env.rain > .5: on = false
	if fires.has(k) == on: return
	if not on: fires[k].queue_free(); fires.erase(k); return
	var f := Lib.inst("b_campfire"); add_child(f); f.position = Vector3(p.x+1.5,game.gy(p.x+1.5,p.z+.8),p.z+.8); var fr := Lib.inst("fx_fire"); fr.set_script(load("res://scripts/flick.gd")); f.add_child(fr); game._light(f,"ff9440",3.2,11,1.1); game._loopsnd(f,"fire"); game._sparks(f); fires[k] = f
func npc_near(p: Vector3) -> String:
	for k in npcs: if npcs[k].n.visible and npcs[k].n.position.distance_to(p) < 3.0: return k
	return ""
func warm_at(p: Vector3, r: float) -> bool:
	for k in fires: if fires[k].position.distance_to(p) < r: return true
	return false

# ---------- туши ----------
const CORP := ["boar","deer","hare","wolf","wolf2","wolf_c","wolf_b","bear","e_boar","e_bear","e_wolf","e_mother"]
func _place(n: Node3D, c: Array, a: float, d: float) -> void:
	var t := Vector3(c[1],0,c[2]); var q := Vector3(n.position.x,0,n.position.z)
	if q.distance_to(t) > .004 or n.position.y == 0.0: q = q.lerp(t,minf(1,d*14)); n.quaternion = n.quaternion.slerp(Mob.slope_q(game,q,c[3],DB.M[c[0]].r),minf(1,d*12))
	n.position = Vector3(q.x,game.gy(q.x,q.z)-.16*clampf((a-.3)/.6,0,1),q.z)
func _rot(n: Node3D, v: float) -> void:
	if n.has_meta("pelt"): var p: Pelt = n.get_meta("pelt"); p.all("rot",snappedf(v,.02)); p.upd(game.cam.global_position,0.0)
	else: n.get_meta("mat").set_shader_parameter("rot",v)
func corpse_age(c: Array) -> float: return (game.S.t-c[4])/Game.DAY
var dirt := {}; var dsh := 0.0
func _shove(d: float) -> void: # тело можно сдвинуть ногами; с крутого склона оно сползает само
	var C: Dictionary = game.S.get("corpses",{}); dsh -= d
	for id in C:
		var c: Array = C[id]; if not DB.M.has(c[0]): continue
		var r: float = DB.M[c[0]].r*float(DB.M[c[0]].get("scl",1.0)); var w := clampf(.42/maxf(r,.2),.12,.85); var mv := Vector2.ZERO
		for pid in game.players:
			var p = game.players[pid]; var o := Vector2(c[1]-p.position.x,c[2]-p.position.z); var R := .42+r*.95; var L := o.length(); if L > R or L < .01 or absf(p.position.y-game.gy(c[1],c[2])) > 1.2: continue
			var v := Vector2(p.vel.x,p.vel.z); if v.length() < .3 or v.dot(o) <= 0: continue
			mv += o/L*minf(R-L,v.length()*d)*w; c[3] = float(c[3])+clampf(v.cross(o/L)*.9,-2.0,2.0)*d*w
		var g := Vector2(game.gy(c[1]-.5,c[2])-game.gy(c[1]+.5,c[2]),game.gy(c[1],c[2]-.5)-game.gy(c[1],c[2]+.5)); if g.length() > .62: mv += g*d*1.4
		if mv.length() > .0004: c[1] = float(c[1])+mv.x; c[2] = float(c[2])+mv.y; dirt[id] = 1
	if dsh <= 0 and dirt.size(): dsh = .1; for id in dirt: if C.has(id): Net.all("corpse~",[id,C[id][1],C[id][2],C[id][3]])
	if dsh >= .1: dirt.clear()
func _corpses(d: float) -> void:
	if Net.is_host(): _shove(d)
	var me: Player = game.me; var C: Dictionary = game.S.get("corpses",{})
	for id in C.keys():
		var c: Array = C[id]; var a := corpse_age(c); var st := 0 if a < .3 else (1 if a < .9 else 2); var dist := Vector2(c[1]-me.position.x,c[2]-me.position.z).length()
		if Net.is_host() and a > 2.1: Net.all("corpse-",[id]); continue
		var n: Node3D = cnodes.get(id); if n and (dist > 75 or n.get_meta("st") != st): n.queue_free(); cnodes.erase(id); n = null
		if n == null and dist < 65 and game.S.t-c[4] > (1.15 if not c[0] in Pack.W else 2.0): n = _cnode(c,st,int(c[6]) if c.size() > 6 else int(id)); cnodes[id] = n
		if n and st < 2 and n.has_meta("mat"): _rot(n,clampf(a/.9,0,1)); _place(n,c,a,d)
	for id in cnodes.keys(): if not C.has(id): cnodes[id].queue_free(); cnodes.erase(id)
func _cnode(c: Array, st: int, cid := 0) -> Node3D:
	var D: Dictionary = DB.M[c[0]]; var s: float = D.get("scl",1.0); var n: Node3D; var hold := Node3D.new(); add_child(hold)
	if st == 2: n = Lib.inst("ribs","low"); n.scale = Vector3.ONE*maxf(.35,D.r*1.45); n.rotation.x = 0
	else:
		n = Lib.actor(D.get("mdl",c[0])); var ap: AnimationPlayer = n.get_meta("ap"); ap.play(Lib.death_of(n,cid)); ap.seek(ap.current_animation_length-.01,true); ap.pause(); Lib.wings(n,false); n.scale = Vector3.ONE*s
		if st == 1:
			var g := GPUParticles3D.new(); g.amount = 14; g.lifetime = 2.2; var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .5; m.gravity = Vector3.ZERO; m.initial_velocity_min = .4; m.initial_velocity_max = 1.1; m.spread = 180; m.turbulence_enabled = true; m.turbulence_noise_strength = 3.0; m.turbulence_noise_scale = 1.4; m.color = Color(.05,.05,.05); g.process_material = m; var b := BoxMesh.new(); b.size = Vector3(.025,.02,.03); var k := StandardMaterial3D.new(); k.albedo_color = Color(.06,.06,.05); b.material = k; g.draw_pass_1 = b; g.position.y = .6; hold.add_child(g); game._loopsnd(hold,"flies"); hold.get_child(hold.get_child_count()-1).volume_db = -12
	hold.add_child(n); if n.has_meta("mat"): hold.set_meta("mat",n.get_meta("mat"))
	if n.has_meta("pelt"): n.get_meta("pelt").set_coat(c[0]); hold.set_meta("pelt",n.get_meta("pelt"))
	n = hold; n.position = Vector3(c[1],game.gy(c[1],c[2]),c[2]); n.quaternion = Mob.slope_q(game,n.position,c[3],D.r); n.set_meta("st",st); return n
func corpse_near(p: Vector3, r: float) -> int:
	var C: Dictionary = game.S.get("corpses",{}); var b := 0; var bd := r
	for id in C: var c: Array = C[id]; var dd := Vector2(c[1]-p.x,c[2]-p.z).length(); if dd < bd and c[5] > 0 and game.S.t-c[4] > 1.3: bd = dd; b = id
	return b

# ---------- птицы и мелкий зверь: мало, разные, пугливые ----------
var wt_ := {}              # игрок -> когда искать следующую стаю
func _area(p: Vector3) -> String: return "%d,%d" % [floori(p.x/140),floori(p.z/140)]
func shy(p: Vector3) -> float: # где часто стреляют, там подпускают хуже
	var h: Array = game.S.hunt.get(_area(p),[0,0.0]); return 1.0+minf(.9,h[0]*.12)
func killed(m) -> void:
	var k := _area(m.position); var h: Array = game.S.hunt.get(k,[0,0.0]); game.S.hunt[k] = [int(h[0])+1,game.S.t]
func _wild(d: float) -> void:
	if not Net.is_host(): return
	for pid in game.players:
		wt_[pid] = wt_.get(pid,4.0)-d; if wt_[pid] > 0: continue
		wt_[pid] = randf_range(11,24); var p: Vector3 = game.players[pid].position; var bio: int = game.world.biome(p.x,p.z)
		if game.hush_on or game.boss or bio in [4,6,7] or game.env.storm > .5: continue
		var near := 0; var kinds := {}
		for id in game.mobs: var m = game.mobs[id]; if m.has_meta("amb") and m.position.distance_to(p) < 60: near += 1; kinds[m.type] = 1
		if near > 9 or kinds.size() >= 3: continue
		var key := _area(p); var h: Array = game.S.hunt.get(key,[0,0.0]); if h[0] > 0 and game.S.t-h[1] > Game.DAY*2.5: game.S.hunt.erase(key); h = [0,0.0]
		if randf() < minf(.92,h[0]*.11): continue # выбили: ждут пару дней
		var ng: bool = game.night() > .5; var sea := false; var riv := Vector3.INF
		for i in 10: var a := i*TAU/10+randf(); var q := p+Vector3(cos(a),0,sin(a))*randf_range(16,27); if game.world.h(q.x,q.z) < -.35: riv = q; sea = game.world.h(q.x,q.z) < -2.5 or sea
		for id in game.S.corpses: # вороны слетаются на тушу
			var c: Array = game.S.corpses[id]; if not kinds.has("b_raven") and not ng and corpse_age(c) < 1.1 and Vector2(c[1]-p.x,c[2]-p.z).length() < 55 and Vector2(c[1]-p.x,c[2]-p.z).length() > 12: _flock_at("b_raven",Vector3(c[1],0,c[2]),1.8); Net.all("snd",["raven",c[1],c[2],-4,60]); return
		var L := []
		if not ng:
			if bio == 1: L += ["b_part","b_part","b_part","fox","b_raven"]
			if bio == 2: L += ["b_grouse","b_grouse","fox","b_raven","b_raven"]
			if bio == 3: L += ["b_raven","frog","frog"]
			if bio == 5: L += ["b_ptar","b_ptar","b_ptar","fox"]
			if riv != Vector3.INF and not sea and bio in [1,2,3]: L += ["b_duck","b_duck","b_duck","frog"]
			if sea or bio == 0: L += ["b_gull","b_gull","b_gull"]
			if sea and bio == 5: L += ["seal"] # только у холодных берегов
			if p.y > 9 and bio in [1,2,5] and randf() < .35: L = ["b_eagle"]
		else: L = {1:["fox"],2:["b_owl","b_owl","fox"],3:["frog","frog"],5:["fox"]}.get(bio,[])
		L = L.filter(func(t): return not kinds.has(t)); if L.is_empty(): continue
		var t: String = L.pick_random()
		for tr in 8:
			var a := randf()*TAU; var q := p+Vector3(cos(a),0,sin(a))*randf_range(18,27); if t == "b_duck" and riv != Vector3.INF: q = riv
			var y: float = game.world.h(q.x,q.z)
			if t != "b_duck" and (y < .25 or game.world.slope(q.x,q.z) > .8 or t == "seal" and y > 2.2) or not game._bnear(q,14).is_empty() or q.distance_to(p) < 13: continue
			_flock_at(t,q,2.4); break
func _flock_at(t: String, c: Vector3, r: float) -> void:
	var D: Dictionary = DB.M[t]; var n := 1 if not D.has("flk") else randi_range(D.flk[0],D.flk[1]); if t == "frog": n = randi_range(1,3)
	if t == "seal": n = randi_range(2,4)
	for i in n:
		var q := c+Vector3(randf_range(-r,r),0,randf_range(-r,r)); if t == "b_duck" and game.world.h(q.x,q.z) > -.15: q = c
		if t != "b_duck" and game.gy(q.x,q.z) < .1 or game.in_base(q): continue
		var m = game.spawn(t,game.world.push(q,.3)); m.set_meta("amb",1); m.home = m.position; m.stt = randf()*3
		if D.has("soar"): m.st = "fly"; m.alt = D.alt_h; m.fly = D.alt_h; m.circ = c; m.flyt = randf_range(45,90); Net.all("snd",["raven",c.x,c.z,-8,60])

func _small(d: float) -> void:
	var me: Player = game.me; var bio: int = game.world.biome(me.position.x,me.position.z); var t := Time.get_ticks_msec()*.001; var day: bool = game.night() < .3 and game.env.rain < .05 and bio in [1,2] and not game.hush_on
	for q in flies:
		q.n.visible = day
		if not day: continue
		if q.c.distance_to(me.position) > 18: q.c = me.position+Vector3(randf_range(-12,12),0,randf_range(-10,10)); q.c.y = game.gy(q.c.x,q.c.z); q.a = randf()*9
		var p: Vector3 = q.c+Vector3(sin(t*.7+q.a)*1.3+sin(t*2.1+q.a*2)*.4,.7+.35*sin(t*1.7+q.a),cos(t*.6+q.a*1.3)*1.3); if me.position.distance_to(p) < 1.6: q.c += (p-me.position).normalized()*d*4
		q.n.position = p
	for q in fish:
		if q.p.distance_to(me.position) > 22:
			q.n.visible = false; q.t -= d
			if q.t < 0:
				q.t = 1.0; var a := randf()*TAU; var p := me.position+Vector3(cos(a),0,sin(a))*randf_range(5,17); var h: float = game.world.h(p.x,p.z); if h < -.75 and h > -7.5: q.p = p; q.n.visible = true
			continue
		var h2: float = game.world.h(q.p.x+sin(q.y)*1.4,q.p.z+cos(q.y)*1.4); var sc: float = q.p.distance_to(Vector3(me.position.x,q.p.y,me.position.z)); var sp := .5
		if h2 > -.65: q.y += d*4.5
		elif sc < 3.0: q.y = lerp_angle(q.y,atan2(q.p.x-me.position.x,q.p.z-me.position.z),d*7); sp = 3.4
		else: q.y += sin(t*.5+q.j)*d*.9
		if fst == 1 and fpos.distance_to(q.p) < 7 and sc > 2: q.y = lerp_angle(q.y,atan2(fpos.x-q.p.x,fpos.z-q.p.z),d*1.5)
		q.p += Vector3(sin(q.y),0,cos(q.y))*sp*d; q.p.y = -.32; q.n.position = q.p; q.n.rotation = Vector3(0,q.y+PI+sin(t*(7+sp*3)+q.j)*.18,0); q.j -= d
		if q.j < 0: q.j = randf_range(14,50); game.rip.push(q.p,.30,-.12); game.fx.burst(Vector3(q.p.x,.1,q.p.z),Color(.7,.85,.92),7,.05,2.6,.5,9); Snd.play("splash",q.p,-9,.2,26); var n: Node3D = q.n; var tw := create_tween(); tw.tween_method(func(k: float): if is_instance_valid(n): n.position.y = -.2+sin(k*PI)*.75; n.rotation.x = cos(k*PI)*1.1,0.0,1.0,.5)
# ---------- одиночные голоса округи ----------
var ot := 6.0
func _voices(d: float) -> void:
	ot -= d; if ot > 0: return
	var me: Player = game.me; var bio: int = game.world.biome(me.position.x,me.position.z); var n: float = game.night(); ot = randf_range(6,18)
	if game.hush_on: return
	var L := []
	if bio == 7: L = ["drip","drip","drip","drip","creak"]; ot = randf_range(.8,4)
	elif n > .5: L = {1:["owl","twig","howl"],2:["owl","owl","twig","creak","howl"],3:["gurgle","twig"],5:["howl"]}.get(bio,[])
	elif game.env.rain < .4: L = {1:["raven","flutter"],2:["woodpecker","raven","twig","woodpecker","creak"],3:["gurgle","raven"],4:["creak","raven"],5:["raven"],0:["gulls"]}.get(bio,[])
	if bio in [0,1] and n < .5 and game.world.h(me.position.x,me.position.z+22) < -.8: L = ["gulls","gulls","splash"]
	if L.size(): var s: String = L.pick_random(); var a := randf()*TAU; Snd.play(s,me.position+Vector3(cos(a),.2,sin(a))*randf_range(12,26),-6 if s != "howl" else -10,.12,70)
# ---------- тень в небе и песня в море ----------
func _wonders(d: float) -> void:
	var me: Player = game.me; skyt -= d; var bio: int = game.world.biome(me.position.x,me.position.z)
	if skyt < 0:
		skyt = randf_range(420,900)
		if game.night() < .4 and bio in [1,2,3,4,5] and not game.boss: sky_shadow()
	if game.S.flags.has("beac0") and game.S.flags.has("beac1") and game.S.flags.has("beac2") and wh == null and wt < 0 and bio == 0 and (not game.S.flags.has("whale") or randf() < d/900.0): whale()
	if wh:
		wt += d; var f := Vector3(sin(wyaw),0,cos(wyaw)); wh.position += f*d*2.2; wh.position.y = lerpf(-6.5,-.75,smoothstep(0,7,wt))*(1-smoothstep(21,29,wt))-9*smoothstep(21,29,wt)+sin(wt*.5)*.18; wh.rotation = Vector3(.10*sin(wt*.5)+.35*smoothstep(20,26,wt),wyaw,.04*sin(wt*.3))
		if fmod(wt,6.0) < d and wt > 6 and wt < 20: var hp_ := wh.position+f*3.2+Vector3(0,2.0,0); game.fx.smoke(hp_,Color(.85,.93,1),2.2,16); game.fx.burst(hp_,Color(.8,.9,1),26,.05,6,1.0,7); Snd.play("splash",hp_,2,.1,70); game.cam_shake(me.position,.15)
		if wt > 30: wh.queue_free(); wh = null; wt = -1; if Net.is_host(): Net.all("flag",["whale",1]); game.S.flags["whale"] = 1
		if wt > 13 and not get_meta("wg",false): set_meta("wg",true); if not game.S.flags.has("whale"): me.add("t_ring",1); me.hp = me.max_hp(); me.fx["rested"] = 1200.0; Net.ask("ev",["note","m4"]); game.ui.banner("ОНА ВЕРНУЛАСЬ","Кто-то всё-таки зажёг огни")
func sky_shadow() -> void:
	var me: Player = game.me; var b := Lib.inst("bird","low"); add_child(b); b.scale = Vector3(17,14,17); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; var a := randf()*TAU; var u := Vector3(cos(a),0,sin(a)); var o := me.position-u*46+Vector3(0,19,0); Snd.play("roar4",o,-9,.05,140); game.cam_shake(me.position,.08)
	var tw := create_tween(); tw.tween_method(func(k: float): b.position = o+u*92*k; b.rotation = Vector3(0,atan2(u.x,u.z),sin(k*7)*.12); b.scale.x = 17*(.78+.22*cos(k*19)),0.0,1.0,7.5); tw.tween_callback(b.queue_free)
	for id in game.mobs:
		var m = game.mobs[id]
		if m.def.ai == "flee": m.panic = 5.0
		elif m.def.ai == "bird" and Net.is_host(): m.flush(me.position)
func whale() -> void:
	var me: Player = game.me; wyaw = me.yaw; var s := Vector3(cos(wyaw),0,-sin(wyaw))
	for k in [1,-1]:
		var p = me.position+s*k*8.5-Vector3(sin(wyaw),0,cos(wyaw))*20
		if game.world.h(p.x,p.z) < -3 and game.world.h(p.x+sin(wyaw)*40,p.z+cos(wyaw)*40) < -3: wh = Lib.inst("whale","low"); add_child(wh); wh.position = Vector3(p.x,-7,p.z); wt = 0; set_meta("wg",false); Snd.play("whale",null,4,0); Snd.music("",3); return

# ---------- удочка ----------
func cast_rod() -> void:
	var me: Player = game.me
	if fst == 2: fst = 3; ftm = 0; me._act("fish_cast",.7); Snd.play("splash",fpos,-2); return
	if fst > 0: reel(false); return
	var v: Vector3 = game.aim-me.position; v.y = 0; v = v.limit_length(9.5); fpos = me.position+v; me.yaw = atan2(v.x,v.z)
	if game.world.h(fpos.x,fpos.z) > -.45: game.ui.toast("Нужна вода поглубже."); return
	fpos.y = 0; fst = 1; ftm = randf_range(3.5,11)*(.7 if game.env.rain > .1 or game.weather == "fog" else 1.0)*(1-.01*me.skill("gather")); me._act("fish_cast",.9); Snd.play("swing",me.position,-6); get_tree().create_timer(.45).timeout.connect(func(): if fst == 1: Snd.play("splash",fpos,-10,.2); game.rip.push(fpos,.16,-.10))
	if bob == null: bob = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .07; s.height = .16; bob.mesh = s; var k := StandardMaterial3D.new(); k.albedo_color = Color("d8493a"); bob.material_override = k; add_child(bob); line = MeshInstance3D.new(); var im := ImmediateMesh.new(); line.mesh = im; var lm := StandardMaterial3D.new(); lm.shading_mode = 0; lm.albedo_color = Color(.92,.9,.82,.8); lm.transparency = 1; line.material_override = lm; add_child(line)
func reel(ok: bool) -> void:
	fst = 0; if bob: bob.visible = false; line.visible = false
	if not ok: return
	var me: Player = game.me; var r := randf(); var h: float = -game.world.h(fpos.x,fpos.z); var id := "i_fish"
	if r < .035+.012*minf(h,4): id = "i_pearl"
	elif r < .13: id = ["i_kelp","i_bone","i_chain" if h > 2 else "i_kelp"].pick_random()
	elif game.night() > .5 and r < .55 or game.world.biome(me.position.x,me.position.z) == 7: id = "i_fish_glow"
	elif h > 2.2 and r < .6: id = "i_fish_red"
	me.add(id,1); me.xp("gather",3); me.hurt_item(me.eq("r"),2); Snd.play("pickup"); game.fx.burst(fpos,Color(.8,.9,1),12,.05,3.4,.6,9)
func _rod(d: float) -> void:
	if fst == 0: return
	var me: Player = game.me; var t := Time.get_ticks_msec()*.001
	if me.eqv[0] != "w_rod" or me.vel.length() > .8 and me.boat == 0 or me.dead_t > 0 or me.position.distance_to(fpos) > 17: reel(false); return
	ftm -= d; bob.visible = true; line.visible = true; bob.position = fpos+Vector3(0,.03+sin(t*2)*.02,0)
	if fst == 1 and ftm < 0: fst = 2; ftm = 1.15; Snd.play("splash",fpos,-2,.1); Snd.play("think",null,-6); game.rip.push(fpos,.22,-.14); game.fx.num(fpos+Vector3(0,.6,0),"!",Color("ffe2a0"),1.3)
	elif fst == 1 and ftm < 1.4 and fmod(ftm,.5) < d: game.fx.ring(fpos,.5,Color(.8,.9,1,.5),.35)
	elif fst == 2:
		bob.position.y = -.12+sin(t*30)*.05
		if ftm < 0: game.ui.toast("Сорвалась."); reel(false); return
	elif fst == 3: ftm += d*2; bob.position = fpos.lerp(me.position,ftm*.55); if ftm > .9: reel(true); return
	var im: ImmediateMesh = line.mesh; im.clear_surfaces(); im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP); var a: Vector3 = me.hand["hand.R"].global_position+Vector3(sin(me.yaw)*1.0,1.0,cos(me.yaw)*1.0)
	for i in 11: var k := i/10.0; im.surface_add_vertex(a.lerp(bob.position,k)-Vector3(0,sin(k*PI)*.45,0))
	im.surface_end()

# молния бьёт в дерево
var st_t := 40.0
func _storm(d: float) -> void:
	if not Net.is_host() or game.weather != "storm" or game.env.storm < .6: return
	st_t -= d; if st_t > 0: return
	st_t = randf_range(35,90); var pl: Player = game.players[game.players.keys().pick_random()]; var L := []
	for i in game.world.near_props(pl.position,26): if game.world.ptype(i).begins_with("tree") and game.world.ppos(i).distance_to(pl.position) > 9 and game._bnear(game.world.ppos(i),9).is_empty(): L.append(i)
	# мизерный шанс, что ударит в дерево, под которым стоят: раз за грозу, и есть секунда отскочить
	if game.S.t-game.fire.risk_t > Game.DAY*.6 and not game.world.biome(pl.position.x,pl.position.z) in [5,6,7]:
		for i in game.world.near_props(pl.position,3.0):
			if not game.world.ptype(i).begins_with("tree"): continue
			var metal: bool = "iron" in pl.eqv[0] or "bronze" in pl.eqv[0] or "star" in pl.eqv[0]; if randf() < (.02 if metal and game.env.rain > .3 else .01): game.fire.risk_t = game.S.t; Net.all("swarn",[i,pl.pid]); return
			break
	if L.size(): Net.all("strike",[L.pick_random()])
func strike(i: int) -> void:
	var p: Vector3 = game.world.ppos(i); game.env.flash = 1.3; Snd.play("thunder",p,6,.05,200); Snd.play("break_wood",p,2); game.cam_shake(p,.5); game.fx.burst(p+Vector3(0,3,0),Color("ffd9a0"),40,.05,9,.9,9,true); game.fx.smoke(p+Vector3(0,2,0),Color(.25,.24,.24),2.4,18)
	var b := MeshInstance3D.new(); var im := ImmediateMesh.new(); b.mesh = im; var m := StandardMaterial3D.new(); m.shading_mode = 0; m.albedo_color = Color(5,6,9); b.material_override = m; add_child(b); im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP); var q := p+Vector3(randf_range(-3,3),16,randf_range(-3,3))
	for k in 13: var t := k/12.0; var c := q.lerp(p,t)+Vector3(randf_range(-.6,.6),0,randf_range(-.6,.6))*(1-t); im.surface_add_vertex(c+Vector3(.07*(1.2-t),0,0)); im.surface_add_vertex(c-Vector3(.07*(1.2-t),0,0))
	im.surface_end(); var tw := create_tween(); tw.tween_interval(.09); tw.tween_property(b,"visible",false,0); tw.tween_interval(.05); tw.tween_property(b,"visible",true,0); tw.tween_interval(.08); tw.tween_callback(b.queue_free)
	game.fire.burn_tree(i)
	if Net.is_host():
		get_tree().create_timer(1.2).timeout.connect(func(): if game.fire.dry() > .25: game.fire.ignite(p,2))
		get_tree().create_timer(9).timeout.connect(func(): if not game.S.dead.has(i): game.S.dead[i] = game.S.t+Game.DAY*4; Net.all("pdie",[i,p.x-1,p.z]); game._drop("i_coal",3,p))
# те, кто жил в деревне: ночью у огня, пока не подойдёшь
var gh := []
var gha := 0.0
func _ghosts(d: float) -> void:
	var c := Vector3(-72,0,599); var me: Player = game.me; var dist := Vector2(me.position.x-c.x,me.position.z-c.z).length(); var on: bool = game.night() > .75 and dist < 45 and dist > 8.5 and not game.hush_on and game.S.stage >= 5
	gha = move_toward(gha,1.0 if on else 0.0,d*(.25 if on else .8))
	if gha <= 0.0:
		for q in gh: q.queue_free()
		gh.clear(); return
	if gh.is_empty():
		for i in 4: var p := Player.new(); add_child(p); p.setup(game,-30-i,{"name":"","col":Color(.5,.6,.7),"trait":"cook"}); p.set_process(false); p.label.visible = false; p.set_eq(["","","","","",""]); var a := i*1.35+.4; p.position = c+Vector3(cos(a)*2.3,0,sin(a)*2.3); p.position.y = game.gy(p.position.x,p.position.z); p.yaw = atan2(-cos(a),-sin(a)); p.mdl.rotation.y = p.yaw; p.pstate = 4; gh.append(p)
	for q in gh: q._animate(d); for mi in q.mdl.find_children("*","GeometryInstance3D",true,false): mi.transparency = 1.0-.45*gha
# ---------- охота на глазах у игрока ----------
func _hunts(d: float) -> void:
	if not Net.is_host(): return
	huntt -= d; if huntt > 0: return
	huntt = randf_range(520,1100); if game.calm() or game.boss or game.hush_on or game.mobs.size() > 34: return
	for pid in game.players:
		var p: Vector3 = game.players[pid].position; var bio: int = game.world.biome(p.x,p.z); if not bio in [1,2,5]: continue
		var a := randf()*TAU; var o := p+Vector3(cos(a),0,sin(a))*44; if Vector2(p.x-2,p.z-806).length() < 90 or game.in_base(p) or game.gy(o.x,o.z) < .6 or game._bnear(o,30).size() > 1 or game.world.slope(o.x,o.z) > .7: huntt = 12; return
		var pr = game.spawn("deer",o); var u: Vector3 = (p-o).normalized().rotated(Vector3.UP,.85*(1 if randf() < .5 else -1)); pr.panic = 12.0; pr.goal = o+u*60; pr.home = pr.goal; pr.yaw = atan2(u.x,u.z)
		for i in randi_range(2,3): var w = game.spawn("wolf" if bio != 5 else "wolf2",o-u*(7+i*2.4)+Vector3(u.z,0,-u.x)*(i-1)*2.6); w.prey = pr; w.st = "hunt"; w.stt = 16.0; w.set_meta("hp",1); w.set_meta("hl",randf_range(10,18)); w.home = pr.goal; w.yaw = pr.yaw; if i == 0: Net.all("snd",["howl",w.position.x,w.position.z,-4,80])
		return
func _process(d: float) -> void:
	if game == null or game.me == null: return
	_npc_tick(d); _corpses(d); _wild(d); _small(d); _voices(d); _wonders(d); _rod(d); _hunts(d); _storm(d); _ghosts(d)

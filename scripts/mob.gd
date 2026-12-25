class_name Mob extends Node3D
var game
var id := 0
var type := ""
var def := {}
var mdl: Node3D; var pelt: Pelt = null; var fid := 8.0; var gnw := .5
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
var seq: Array = []          # расписание приёма хранителя
var drive := Callable()
var last := ""
var nextm := ""
var mcd := {}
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
var tr := 1                # ступень: чьё оружие его берёт
var pl: Player             # человек: тело и оружие как у игрока
var alt := 0.0             # птица: на какой высоте держится
var flyt := 0.0
var circ := Vector3.INF
var bleed := [0.0,0.0]
var held_t := 0.0          # сидит в капкане
var job := ""              # набег: loot, break, guard, run
var loot := []
const HUM := [{},{"r":["w_club","w_axe_flint","w_sword_bone","w_mace_stone"],"l":"w_shield_wood","b":"w_bow_wood","g":"w_gax_stone","a":1},{"r":["w_axe_bronze","w_sword_bronze","w_mace_bronze","w_spear_bronze"],"l":"w_shield_wood","b":"w_bow_wood","g":"w_gax_bronze","a":1},{"r":["w_axe_iron","w_sword_iron","w_mace_iron","w_spear_iron"],"l":"w_shield_bronze","b":"w_bow_core","g":"w_gax_iron","a":2},{"r":["w_axe_iron","w_sword_iron","w_mace_iron","w_dual_iron"],"l":"w_shield_iron","b":"w_bow_core","g":"w_gsw_iron","a":3}]
const HUNT := {"wolf":["deer","hare"],"wolf2":["deer","hare"],"wolf_c":["hare","deer"],"wolf_b":["deer","hare"],"fox":["hare","b_part","b_ptar"]}
func air() -> float: return absf(fly) if def.ai == "bird" or def.has("bai") else 0.0
static func hum_tier(stage: int) -> int: return 1 if stage < 7 else (2 if stage < 9 else (3 if stage < 12 else 4))
var hum_ := false
func _human() -> void:
	tr = hum_tier(game.S.stage); var rn := RandomNumberGenerator.new(); rn.seed = id*7919+3; var G: Dictionary = HUM[tr]
	pl = Player.new(); add_child(pl); pl.setup(game,-1000-id,{"name":"","col":Color(["6a3a30","4a4a42","6a5a3a","3f4a55","5a4a60"][rn.randi()%5]),"trait":"wood","sex":"f" if type == "bandit" and rn.randf() < .3 else "m"}); pl.set_process(false); pl.label.visible = false; pl.ax.foot.disconnect(pl._foot); var a: int = G.a
	var e := ["","","h_%d" % a if rn.randf() < .55 else "","b_%d" % a if rn.randf() < .8 else "","l_%d" % a if rn.randf() < .7 else "",""]
	if type == "bandit_l": e = [G.g,"","h_%d" % mini(5,a+1),"b_%d" % a,"l_%d" % a,"t_cape"]
	elif type == "bandit_b": e[0] = G.b
	else: e[0] = G.r[rn.randi()%4]; e[1] = G.l if rn.randf() < .45 and not DB.I[e[0]].has("two") else ("w_torch" if game.night() > .5 and not DB.I[e[0]].has("two") else "")
	pl.set_eq(e); mdl = pl.mdl; mat = mdl.get_meta("mat"); pl.lamp.shadow_enabled = false
var spd := 0.0
const AN := ["idle","walk","run","graze"]

func setup(g, i: int, t: String, p: Vector3) -> void:
	game = g; id = i; type = t; def = DB.M[t]; tr = DB.mtier(t)
	if def.has("hum"): _human()
	else: mdl = Lib.actor(def.get("mdl",t)); add_child(mdl); pelt = mdl.get_meta("pelt") if mdl.has_meta("pelt") else null; if pelt: pelt.set_coat(t)
	hum_ = def.has("hum");  hunger = randf_range(8,60); ap = mdl.get_meta("ap") if not hum_ else null; mat = mdl.get_meta("mat"); position = p; tpos = p; home = p; goal = p; mhp = def.hp; hp = mhp; fly = .5 if def.has("fly") and not def.has("boss") else 0.0; yaw = randf()*TAU; tyaw = yaw
	if def.has("glow"): var l := OmniLight3D.new(); l.light_color = Color(def.glow); l.omni_range = 5.0; l.light_energy = 1.6; l.position.y = 1.3; add_child(l)
	if type == "boss6" or type == "boss4": var l := OmniLight3D.new(); l.light_color = Color(def.col); l.omni_range = 12.0; l.light_energy = 2.5; l.position.y = 4; add_child(l)
	if not hum_: mdl.scale = Vector3.ONE*(.94+.12*fposmod(i*.37,1.0))*def.get("scl",1.0) if not def.has("boss") else Vector3.ONE
	if NAT.is_empty(): NAT = JSON.parse_string(FileAccess.get_file_as_string("res://data/anims.json"))
	nat = NAT.get(def.get("mdl",t),{}); if def.has("bai"): BossAnim.add(mdl,def.get("mdl",t)) # сначала: опирается на прямую стойку
	if not hum_: MobMo.add(mdl,def.get("mdl",t))
	if t == "boss1": mdl.scale = Vector3.ONE*1.18
	if def.has("elite"): _mp("tint",Color(.72,.70,.74)); var l := Label3D.new(); l.text = DB.mob_name(t); l.position.y = 1.9+def.r*2.0; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.font_size = 40; l.pixel_size = .008; l.outline_size = 12; l.modulate = Color("ffcf8a"); l.no_depth_test = true; add_child(l)
	if not def.has("boss") and def.ai != "bird": eye = Label3D.new(); eye.position.y = 1.7+def.r*1.7+fly; eye.billboard = BaseMaterial3D.BILLBOARD_ENABLED; eye.font_size = 64; eye.pixel_size = .009; eye.outline_size = 14; eye.no_depth_test = true; eye.visible = false; add_child(eye)
	if type == "echo": pass
	_play("idle"); vt = randf()*6
	_mp("rim_amt", .5 if type in ["echo","brute2","boss6"] else .25)
func _play(a: String, sp := 1.0, bl := .15) -> void:
	if hum_: anim = a; return
	if ap.has_animation(a): anim = a; ap.play(a, bl, sp); if def.ai == "bird": Lib.wings(mdl,a in ["fly","glide"])
	_bw(a)
func _bw(a: String) -> void: # крылья хранителей видны только раскрытыми
	if type == "boss2": Lib.wings(mdl,a in ["fly","glide","attack1","cast","gust","slam","dive","spawn"])
	elif type == "boss1": var w := mdl.find_child("wings",true,false); if w: w.visible = a in ["leap","hover","land"]
func do_anim(a: String, dur: float) -> void:
	if hum_:
		var c: String = pl.wc if pl.wc in ["sw","ax","mc","dg","du","sp","ss","gs","ga"] else "sw"; var k: String = {"attack1":c+str(1+randi()%2),"slam":c+"3","cast":"bow","hurt":"hurt","drink":"drink"}.get(a,"")
		if a == "death": pl.pstate = 16; pl.ax.stop()
		elif k != "": pl.ax.play(k,dur,true); if a in ["attack1","slam"]: pl.trail.start(dur*.22,dur*.7,Color(1,.9,.8))
		anim = a; set_meta("al",dur); return
	if a == "attack1" and pelt and ap.has_animation("attack3"): a = ["attack1","attack2","attack1","attack3"][randi()%4]
	if pelt and is_inside_tree(): match a:
		"attack1","attack2","attack3": get_tree().create_timer(dur*.5).timeout.connect(func(): if not dead: Snd.play("jaws",position,-3,.12,26))
		"roar": Snd.play("wbark",position,0,.08,50); get_tree().create_timer(dur*.17).timeout.connect(func(): if not dead: Snd.play("wbark",position,1,.08,50))
		"hurt": Snd.play("wgrunt",position,-2,.12,28)
	if a == "hurt" and randf() < .5 and ap.has_animation("hurt2"): a = "hurt2"
	if a == "death": a = Lib.death_of(mdl,id); if def.ai == "bird": Lib.wings(mdl,false)
	if ap.has_animation(a): anim = a; ap.play(a, .08 if not def.has("bai") else .16, ap.get_animation(a).length/dur); set_meta("al", dur); _bw(a)
func _mp(k: String, v) -> void: # мех рисуется слоями: параметр нужен каждому
	if pelt: pelt.all(k,v)
	else: mat.set_shader_parameter(k,v)
func flash() -> void: var tw := create_tween(); tw.tween_method(func(v): _mp("flash", v), .9, 0.0, .18)
func hurt(d: float, crit: bool, f: float, df := 0) -> void:
	frac = f; flash(); game.fx.num(position+Vector3(0,1.6 if def.r < 1 else 3.4,0), str(int(ceil(d))), Color("ffd27a") if crit and df >= 0 else (Color.WHITE if df >= 0 else Color(.62,.62,.64)), (1.25 if crit else 1.0)*(1.0 if df == 0 else (1.12 if df > 0 else .72)))
	if df < 0: Snd.play("block",position,-9,.15); game.fx.burst(position+Vector3(0,1.1,0),Color("ffd9a0"),6,.035,4.5,.25,6,true)
	aware = 1.0; var c := {"wood":"6b4f33","boss2":"6b4f33","probe":"ffb45a","boss4":"6ff0e0","shard":"6ff0e0","echo":"9fd8ff","boss6":"9fd8ff","husk":"b9bdb9","brute2":"9fd8ff","wisp":"d8ffb0","drowned":"4f7a5a","toad":"8fae3a"}; if def.ai == "bird": game.fx.burst(position+Vector3(0,.3,0),Color(.85,.82,.76),16,.07,2.4,1.1,2.0)
	game.fx.burst(position+Vector3(0,1,0), Color(c.get(def.get("mdl",type),"7a1712")), 18, .042, 3.8, .5, 11); _bar()
	if not def.has("boss") and get_meta("al",0.0) <= 0 and def.r < .85: do_anim("hurt", .3)
func _wild_idle(d: float) -> void: # между делом: принюхаться, отряхнуться; в кольце вокруг человека скалится
	if dead: return
	pelt.all("wetb",move_toward(float(pelt.last.get("wetb",0.0)),1.0 if game.env.rain > .3 or position.y < .05 else 0.0,d*(.12 if game.env.rain > .3 or position.y < .05 else .02)))
	pelt.all("hack",move_toward(float(pelt.last.get("hack",0.0)),1.0 if st in ["chase","wind"] else 0.0,d*2.5))
	var hs := Vector2(vel.x,vel.z).length(); if anim in ["sniff","shake"] and (hs > .35 or st in ["chase","wind"]): set_meta("al",0.0)
	if anim == "graze" and get_meta("al",0.0) <= 0: gnw -= d; if gnw < 0: gnw = randf_range(3.0,5.5); Snd.play("gnaw",position,-6,.1,20)
	fid -= d
	if fid < 0:
		fid = randf_range(8,22); if anim == "idle" and st in ["idle","walk","wait"] and get_meta("al",0.0) <= 0: var wt: bool = float(pelt.last.get("wetb",0.0)) > .5; var a := "shake" if wt or randf() < .22 else "sniff"; do_anim(a,1.7 if a == "shake" else 4.0); if a == "shake" and wt: pelt.all("wetb",.25); game.fx.burst(position+Vector3(0,.8,0),Color(.75,.82,.88,.7),26,.03,3.2,.6,7)
func _bar() -> void:
	if def.has("boss"): return
	if bar == null:
		bar = Node3D.new(); add_child(bar); bar.position.y = 1.35+def.r*1.6+fly
		for k in 2: var s := Sprite3D.new(); var im := Image.create(2,2,false,Image.FORMAT_RGBA8); im.fill(Color.WHITE); s.texture = ImageTexture.create_from_image(im); s.billboard = BaseMaterial3D.BILLBOARD_ENABLED; s.no_depth_test = true; s.shaded = false; s.modulate = Color(0,0,0,.65) if k == 0 else Color("d8493a"); s.scale = Vector3(52,5,1) if k == 0 else Vector3(50,3.4,1); s.render_priority = k; s.name = "b%d" % k; bar.add_child(s)
	bar.visible = frac < 1 and not dead; bar.get_node("b1").scale.x = 50*maxf(.01,frac); set_meta("bt", 6.0)
func kill() -> void:
	dead = true; frac = 0; if bar: bar.visible = false
	if eye: eye.visible = false
	if not hum_ and def.ai != "bird" and not def.has("fly") and not def.has("boss"): var gs := create_tween(); gs.tween_property(mdl,"quaternion",slope_q(game,position,yaw,def.r),.55)
	set_meta("al", 99.0); do_anim("death", (1.0 if not pelt else ap.get_animation(Lib.death_of(mdl,id)).length*.92) if pelt else (1.0 if not MobMo.H.has(def.get("mdl",type)) else 1.9) if not def.has("boss") else 2.8)
	if def.ai == "bird": var tb := create_tween(); tb.tween_property(self,"position:y",game.gy(position.x,position.z)+.05,maxf(.1,fly*.16)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tb.tween_interval(1.4); tb.tween_callback(queue_free); return
	if type in Life.CORP: get_tree().create_timer(1.3 if not pelt else 2.15).timeout.connect(queue_free); return
	var L := 3.0 if not def.has("boss") else 7.0; var tw := create_tween(); tw.tween_interval(45.0 if hum_ else L) # тело лежит на земле, потом тает на месте, а не проваливается
	var GI := find_children("*","GeometryInstance3D",true,false); tw.tween_method(func(v): for q in GI: if is_instance_valid(q): q.transparency = v,0.0,1.0,2.2); tw.tween_callback(queue_free)
	if type in ["husk","echo","brute2","boss6"]: game.fx.smoke(position+Vector3(0,1,0), Color(.75,.8,.85), 1.2+def.r, 14)
func _process(d: float) -> void:
	if pelt: pelt.upd(game.cam.global_position,d); _wild_idle(d)
	if dead:
		var dv: Vector3 = get_meta("dv",Vector3.ZERO); if dv.length() > .05: position += dv*d; position.y = lerpf(position.y,game.gy(position.x,position.z),minf(1,d*10)); set_meta("dv",dv*exp(-4.0*d)) # падает с разбега и проезжает
		if hum_: pl.vel = Vector3.ZERO; pl.yaw = yaw; pl.pstate = 16; pl._animate(d); position.y = lerpf(position.y,game.gy(position.x,position.z),minf(1,d*10))
		return
	stun = maxf(0, stun-d)
	if has_meta("al") and get_meta("al") > 0: set_meta("al", get_meta("al")-d)
	if has_meta("bt") and get_meta("bt") > 0: set_meta("bt", get_meta("bt")-d); if get_meta("bt") <= 0 and bar: bar.visible = false
	var o := position
	if held_t > 0: held_t -= d
	if bleed[0] > 0 and Net.is_host():
		bleed[0] -= d; set_meta("bl",get_meta("bl",0.0)+d); if get_meta("bl") > .5: set_meta("bl",0.0); hp -= bleed[1]*.5; Net.all("mhurt",[id,bleed[1]*.5,false,clampf(hp/mhp,0,1),0]); if hp <= 0: game._kill(self,1); return
	if Net.is_host(): ai(d)
	else: position = position.lerp(tpos, minf(1,d*9)) if position.distance_to(tpos) < 12 else tpos; yaw = lerp_angle(yaw, tyaw, minf(1,d*10)); seen += d
	if def.ai == "bird": fly = move_toward(fly,alt if st == "fly" else 0.0,d*(3.6 if st == "fly" else 2.6))
	position.y = lerpf(position.y, maxf(game.gy(position.x,position.z), -.7 if not def.has("water") and def.ai != "bird" else .0)+fly, minf(1,d*12)); if not hum_: mdl.rotation.y = yaw; if def.ai != "bird" and not def.has("fly"): _lean(d)
	var sp := Vector2(position.x-o.x, position.z-o.z).length()/maxf(d,.001); vel = vel.lerp((position-o)/maxf(d,.001), minf(1,d*8))
	if hum_:
		pl.vel = vel; pl.yaw = yaw; pl.strafe = st == "chase" and Vector2(vel.x,vel.z).length() > .4 and absf(angle_difference(atan2(vel.x,vel.z),yaw)) > .75; pl.fight_t = 1.0 if st in ["chase","wind"] else 0.0; pl.pstate = 4 if st == "graze" else (8 if st == "sleep" else 0); pl._animate(d); if get_meta("al",0.0) <= 0: anim = pl.anim
	elif def.ai == "bird" and get_meta("al",0.0) <= 0:
		var fs := Vector2(vel.x,vel.z).length(); var bw := ("glide" if fly > alt*.85 and def.has("soar") or fly > alt*.9 and fmod(born+id,3.2) > 2.3 else "fly") if st == "fly" or fly > .15 else ("walk" if fs > .15 else ("graze" if st == "graze" else ("sleep" if st == "sleep" else "idle")))
		if anim != bw: _play(bw,1.0,.18)
		ap.speed_scale = clampf(fs/maxf(.2,nat.get("walk",.5)),.5,2.2) if bw == "walk" else 1.0; mdl.rotation.z = lerpf(mdl.rotation.z,clampf(-angle_difference(get_meta("py",yaw),yaw)/maxf(d,.001)*.22,-.6,.6) if st == "fly" else 0.0,minf(1,d*4)); set_meta("py",yaw)
	elif get_meta("al",0.0) <= 0:
		var hs := Vector2(vel.x,vel.z).length(); var w := "idle"; var tr: bool = ap.has_animation("trot"); var wl: float = maxf(def.walk*1.35,1.5); var md: float = lerpf(def.walk,def.run,.62)
		if st == "stalk" and hs > .15 and hs < 3.0 and ap.has_animation("stalk"): w = "stalk"
		elif hs > .22: w = "walk" if hs < wl or not ap.has_animation("run") else ("trot" if tr and hs < md else ("lope" if pelt and hs < def.run*.80 and ap.has_animation("lope") else "run"))
		elif st == "sleep" and ap.has_animation("sleep"): w = "sleep"
		elif st in ["graze","eat"] and ap.has_animation("graze"): w = "graze"
		if w == "idle" and pelt: if st in ["chase","wind"] and ap.has_animation("snarl"): w = "snarl"
		if w == "idle" and pelt and get_meta("lz",0) == 1 and ap.has_animation("lie"): w = "lie"
		if anim != w and (w in ["idle","sleep","graze","snarl","lie"] or anim in ["idle","sleep","graze","snarl","lie"] or get_meta("aw",0.0) <= 0): _play(w, 1.0, .22 if w != "sleep" else .7); set_meta("aw",.25)
		set_meta("aw",get_meta("aw",0.0)-d)
		if anim in ["walk","trot","lope","run","stalk"]: var nt: float = nat.get(anim,hs)*mdl.scale.x; ap.speed_scale = clampf(hs/maxf(.2,nt), .45, 1.9)
		else: ap.speed_scale = 1.0
	else: ap.speed_scale = 1.0
	if sp > .3 and not def.has("fly") and def.ai != "bird": # следы зверя
		set_meta("fs",get_meta("fs",0.0)+sp*d)
		if get_meta("fs") > (.42+def.r*.9):
			set_meta("fs",0.0); set_meta("fr",not get_meta("fr",false)); var bi: int = game.world.biome(position.x,position.z)
			if bi in [3,4,5] and position.distance_to(game.me.position) < 34 and position.y > .1: var side: float = .5*def.r*(1 if get_meta("fr") else -1); game.fx.print_(position+Vector3(cos(yaw),0,-sin(yaw))*side,yaw,.5 if bi == 5 else .30,PK.get(type,0 if def.r > .3 else 4),Vector2(.16,.34) if hum_ else {1:Vector2(.13,.16),2:Vector2(.17,.18),3:Vector2(.30,.30),4:Vector2(.07,.09)}.get(PK.get(type,4),Vector2(.17,.34))*clampf(.65+def.r*.75,.6,2.2))
	_eye(d); vt -= d
	if vt < 0 and st == "sleep": vt = 8
	if vt < 0:
		vt = randf_range(6,16)
		if def.snd != "" and not def.has("boss"): Snd.play(def.snd, position, -7, .15, 30)
	if def.has("boss") and sp > .5: set_meta("ft", get_meta("ft",0.0)+sp*d); if get_meta("ft") > 3.4: set_meta("ft",0.0); Snd.play("slam", position, -12, .2, 45); game.cam_shake(position, .1)

# ================= ИИ =================
func _lean(d: float) -> void: # тело ложится по склону и кренится в повороте
	var L: float = clampf(def.r*.8,.3,1.4); var f := Vector3(sin(yaw),0,cos(yaw)); var dy: float = game.gy(position.x+f.x*L,position.z+f.z*L)-game.gy(position.x-f.x*L,position.z-f.z*L)
	var w := angle_difference(get_meta("ly",yaw),yaw)/maxf(d,.001); set_meta("ly",yaw); var k := clampf(Vector2(vel.x,vel.z).length()/7.0,0,1)
	mdl.rotation.x = lerp_angle(mdl.rotation.x,clampf(-atan2(dy,L*2),-.55,.55),minf(1,d*7)); mdl.rotation.z = lerpf(mdl.rotation.z,clampf(-w*.09*k,-.24,.24),minf(1,d*6))
func _near() -> Array:
	var b := 0; var bd := 1e9
	for k in game.players:
		var p = game.players[k]
		if p.has_meta("dead") and p.get_meta("dead"): continue
		if game.ui.dev.gh.has(k) or game.S.get("lob",0): continue
		var q := Vector2(p.position.x-position.x, p.position.z-position.z).length()
		if q < bd: bd = q; b = k
	return [b, bd]
func ai(d: float) -> void:
	born += d; cd -= d; stt -= d; enr = maxf(0, enr-d)
	if def.has("bai"):
		if stun > 0:
			BossAI.stop(self); if st == "wind": stt = 0.0
		else: BossAI.tick(self,d)
	if stun > 0: return
	if held_t > 0 and st != "wind": return
	if def.ai == "bird": _bird(d); return
	if job != "" and game.raid.think(self,d): return
	if st == "wind":
		if stt <= 0: st = "chase"; stt = .0
		return
	if st == "charge":
		charge -= d; var np = position+cdir*def.run*1.9*d; if game.world.climb(position,np).distance_to(np) > .02: charge = 0
		var q: Vector3 = game.step(position,game.push_builds(game.world.push(np, def.r), def.r))
		if charge <= 0 or q.distance_to(np) > .12 or game.gy(q.x,q.z) < -.9: st = "chase"; cd = def.cd; if q.distance_to(np) > .12: game.hit_build(position+cdir*1.2, def.dmg*1.5)
		position.x = q.x; position.z = q.z; return
	panic = maxf(0,panic-d); var n := _near(); var t: int = n[0]; var dist: float = n[1]; var P = game.players.get(t); tgt = t
	if P == null or dist > 95: aware = 0; _calm(d); return
	if game.fire.near(position,3.2) and st != "chase": var fv: Vector3 = position-game.fire.near_pos(position); fv.y = 0; _move(fv.normalized(),def.run,d); return
	var bs: bool = def.has("boss"); var wf: bool = type in Pack.W
	if wf and Pack.retreat(self,d,P): return
	_look(P, dist, d)
	if def.ai == "flee":
		if aware >= 1 or enr > 0 or panic > 0:
			if st != "flee": st = "flee"; for k in game.mobs: var m = game.mobs[k]; if m.type == type and not m.dead and m.position.distance_to(position) < 15: m.panic = maxf(m.panic,3.5)
			var fr: Vector3 = P.position; if prey and is_instance_valid(prey) and not prey.dead: fr = prey.position
			if def.has("zig") and born > 1 and dist > 15 and enr <= 0 and aware < 1.01 and get_meta("run",0.0) > 3.5: game.fx.smoke(position,Color(.5,.44,.36),.5,6); game.gone(self); return # нырнул в нору
			set_meta("run",get_meta("run",0.0)+d)
			var a: Vector3 = position-fr; if panic > 5 and aware < .9: a = goal-position
			a.y = 0; _move(a.normalized().rotated(Vector3.UP, sin(born*1.3+id)*.5 if not def.has("zig") else (.95 if fmod(born+id*.3,.9) < .45 else -.95)), def.run*(1.0 if born < 9 or panic < 6 else .84), d); return
		if aware > .4: st = "look"; yaw = lerp_angle(yaw, atan2(lastp.x-position.x,lastp.z-position.z), d*4); return
		_calm(d); return
	if not bs and enr <= 0:
		if st == "chase" and aware < .3:
			st = "idle"; aware = 0; goal = home; stt = 5
			if wf:
				set_meta("ct",0.0); if randf() < .4 and Pack.mates(self)[0] == self: Pack.howl(self,-5)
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
		st = "chase"; cd = maxf(cd, .55); lost = 0.0; lastp = P.position; lastv = Vector3.ZERO
		for k in game.mobs: var m = game.mobs[k]; if m != self and m.type == type and not m.dead and m.position.distance_to(position) < 10: m.aware = maxf(m.aware,.95); m.lastp = lastp; m.lost = 0.0
		if def.has("call") and randf() < .5: Net.all("snd", [def.call, position.x, position.z, 2, 70])
		elif def.has("elite"): Net.all("snd", ["roar4", position.x, position.z, 0, 80])
	var v: Vector3 = P.position-position; v.y = 0; var u := v.normalized(); var face := atan2(u.x,u.z); var ad := absf(angle_difference(face, yaw))
	# огонь отпугивает Тихих
	if type == "husk" and game.near_fire(P.position, 4.5) and dist < 9 and enr <= 0: _move(-u.rotated(Vector3.UP,.7), def.walk*1.6, d); return
	if def.has("bai"): BossAI.think(self,d,P,u,dist,face,ad); return
	if lost > .55 and not (type in ["husk","echo"] and enr > 0): _seek(d); return
	sgoal = Vector3.INF
	if wf: Pack.fight(self,d,P,u,dist,face,ad); return
	if hum_: Hum.fight(self,d,P,u,dist,face,ad); return
	var want: float = def.reach*.75+def.r*.4
	if def.ai == "range":
		var rg: float = def.rng
		if cd <= 0 and dist < rg*1.15 and dist > 3 and ad < .5: _ranged(face, dist); return
		if def.has("arrow") and dist < 3.2: # лучник отбивается вблизи
			if cd <= 0 and ad < .7: _wind("attack1",.9); stt = .7; _tele(0,position,yaw,2.0,.8,.45,def.dmg*.7,"",.001); cd = 1.8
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
		if def.has("arrow"):
			var pt = game.players.get(tgt); var ty: float = dist; var fc := face
			if pt and is_instance_valid(pt): var q: Vector3 = pt.position+pt.vel*Vector3(1,0,1)*clampf(dist/19.0,0,.7); fc = atan2(q.x-position.x,q.z-position.z); ty = Vector2(q.x-position.x,q.z-position.z).length()
			var vy := .5*15.0*ty/18.0-.2; Net.all("proj",[[id, position.x+sin(fc)*.6, position.y+1.3, position.z+cos(fc)*.6, fc+randf_range(-.07,.07), 18.0, dm, "ffffff", "", 4.0, "i_arrow_fly", 0, "", vy, "w_arrow_flint", 0, ""]]); Net.all("snd",["bow_shoot",position.x,position.z,-2,40]); return
		for i in n: a.append([id, position.x+sin(face)*.6, position.y+1.1, position.z+cos(face)*.6, face+(i-(n-1)/2.0)*.24, 10.5, dm, def.col, def.get("st",""), 1.6, "orb", 0, ""])
		Net.all("proj", a); Net.all("snd", ["cast", position.x, position.z, -8, 30]))
func lob(at: Vector3) -> void: # навесной выстрел в точку: стрела летит по дуге через стену
	_wind("cast",1.0); stt = .75
	get_tree().create_timer(.55).timeout.connect(func():
		if dead or stun > 0: return
		var q := at-position; var l := Vector2(q.x,q.z).length(); var fc := atan2(q.x,q.z); var hs := 13.0; var T := l/hs; var vy: float = (game.gy(at.x,at.z)-position.y-1.3)/T+.5*15.0*T
		Net.all("proj",[[id,position.x+sin(fc)*.6,position.y+1.3,position.z+cos(fc)*.6,fc+randf_range(-.03,.03),hs,def.dmg,"ffffff","",4.0,"i_arrow_fly",0,"",vy,"w_arrow_flint",0,""]]); Net.all("snd",["bow_shoot",position.x,position.z,-2,40]))
# взгляд и слух
var lost := 0.0 # сколько секунд никого не видит и не слышит
var lastv := Vector3.ZERO
var sgoal := Vector3.INF
func _seek(d: float) -> void: # потерял след: бежит туда, где видел в последний раз, обнюхивает всё вокруг и только потом уходит
	var e := lastp+lastv*minf(lost,1.1)*.8; e.y = position.y; var v := e-position; v.y = 0
	if lost < 5.0 and v.length() > 1.8 and sgoal == Vector3.INF: _move(v.normalized(),def.run*(.95 if lost < 1.5 else .72),d); return
	if sgoal == Vector3.INF or Vector2(sgoal.x-position.x,sgoal.z-position.z).length() < 1.2:
		if get_meta("sn",0.0) <= 0: set_meta("sn",randf_range(1.0,2.2)); sgoal = lastp+Vector3(randf_range(-1,1),0,randf_range(-1,1))*(3.0+lost*.7)
	if get_meta("sn",0.0) > 0: set_meta("sn",get_meta("sn")-d); yaw += sin(born*2.1+id)*d*1.3; return
	_move((Vector3(sgoal.x,position.y,sgoal.z)-position).normalized(),def.walk*1.7,d)
	if lost > 13.0+fmod(id*1.7,6.0): aware = 0; enr = 0; st = "idle"; goal = home; stt = 4; sgoal = Vector3.INF; lost = 0.0
func _look(P, dist: float, d: float) -> void:
	if def.has("boss"): aware = 1.0 if dist < def.sense else 0.0; return
	var sn: bool = P.pstate & 32; var qt: float = DB.I[P.eqv[5]].get("quiet",1.0) if P.eqv[5] != "" else 1.0; var ng: float = game.night(); var lit: bool = P.eqv[1] in ["w_torch","w_lantern"]
	var rg: float = def.sense*game.df("sense")*1.45*(1.0-(.32*ng if not lit else -.15*ng))*(.55 if sn else 1.0)*qt*((1.0-.3*game.env.rain)*(.62 if game.weather == "fog" else 1.0)); if sn and game.world.grass_at(P.position.x,P.position.z) > .45: rg *= .68
	if st in ["sleep","eat"]: rg *= .3 if st == "sleep" else .7
	if P.boat != 0: rg *= .7
	if P.pstate & 32768: rg *= .4; qt *= .2 # отзвук Неясыти
	var an := absf(angle_difference(atan2(P.position.x-position.x,P.position.z-position.z), yaw)); var g := 0.0
	if dist < rg and an < 1.0: g = (1.0-.75*dist/rg)*2.1
	elif dist < rg*.55 and an < 1.85: g = .7*(1.0-dist/(rg*.55))
	if g > 0 and dist > 2.5 and not _los(P.position): g = 0
	var nr: float = (1.2 if sn else {"run":10.5,"jog":6.0,"walk":4.0}.get(P.anim,1.6))*qt; if P.ax.act != "" and P.ax.act.substr(0,2) in ["sw","ax","mi","sp","ss"]: nr = maxf(nr,12)
	if P.anim == "sneak" and P.vel.length() < .4: nr = .5
	if dist < nr: g += .45+1.0*(1.0-dist/nr)
	if type in Pack.W and g <= 0 and dist < 15 and aware < .62: # чует по ветру: настораживается, но не знает, где именно
		var wd := Vector2(position.x-P.position.x,position.z-P.position.z).normalized(); if wd.dot(Vector2(.987,.161)) > .55: aware = minf(.62,aware+d*.34); lastp = P.position+Vector3(randf_range(-5,5),0,randf_range(-5,5)) if fmod(born,1.4) < d else lastp
	if g > 0: aware = minf(1.0,aware+g*d); lastp = P.position; lastv = P.vel; lost = 0.0
	else: aware = maxf(0,aware-d*(.09 if st == "chase" else .2)); lost += d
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
	if type in Pack.W and Pack.rest(self,d): return
	if st == "eat": stt -= 0.0; if stt <= 0: st = "idle"; stt = 3; hunger = randf_range(120,260)
	if st == "eat": return
	if st in ["hunt","stalk"]: _hunt(d); return
	if type in Pack.W and prey != null: _hunt(d); return
	if (type in ["deer","hare","boar","bear"] or type in Pack.W) and (game.night() > .6) == (not type in Pack.W) and not game.hush_on and enr <= 0 and not (type in Pack.W and game.night() > .2) and ap.has_animation("sleep"):
		if position.distance_to(home) > 9: _wander(d); return
		if st != "sleep": stt = randf_range(1,6) if get_meta("sl",0) == 0 else stt; set_meta("sl",1); if stt <= .1: st = "sleep"
		if st == "sleep": return
	else: if st == "sleep": st = "idle"; stt = 1
	if has_meta("sl"): remove_meta("sl")
	if HUNT.has(type):
		hunger -= d
		if hunger < 0:
			hunger = 9; var bd := 30.0
			for k in game.mobs: var m = game.mobs[k]; if m.type in HUNT[type] and m.fly < .3 and not m.dead and m.position.distance_to(position) < bd: bd = m.position.distance_to(position); prey = m; st = "hunt"; stt = 16
			if st == "hunt" and type in Pack.W: set_meta("hp",0); set_meta("ht",0.0); set_meta("food",null); for q in Pack.mates(self): q.prey = prey; q.st = "stalk"; q.set_meta("hp",0); q.set_meta("ht",0.0); q.set_meta("food",null)
	if type in Pack.W and Pack.roam(self,d): return
	_wander(d)
func _hunt(d: float) -> void:
	if type in Pack.W: Pack.hunt(self,d); return
	if prey == null or not is_instance_valid(prey) or prey.dead or prey.fly > .4 or stt <= 0: st = "idle"; hunger = 40; prey = null; goal = home; return
	var v: Vector3 = prey.position-position; v.y = 0; var l := v.length(); prey.panic = maxf(prey.panic,2.0); prey.prey = self
	if l < 1.5:
		yaw = atan2(v.x,v.z)
		if cd <= 0: cd = .9; do_anim("attack1",.6); Net.all("manim",[id,"attack1",.6]); var bd2 := maxf(9.0,def.dmg*.9); prey.hp -= bd2; Net.all("mhurt",[prey.id,bd2,false,clampf(prey.hp/prey.mhp,0,1)]); if prey.hp <= 0: game.prey_die(prey); for k in game.mobs: var m = game.mobs[k]; if m.type == type and m.prey == prey: m.st = "eat"; m.stt = randf_range(14,24); m.yaw = atan2(prey.position.x-m.position.x,prey.position.z-m.position.z)
		return
	_move(v.normalized(), def.run*(1.32 if stt > 6 else 1.12), d)
func _wander(d: float) -> void:
	if st == "chase": goal = home; stt = 6
	if stt <= 0:
		st = ["walk","idle","graze"].pick_random(); stt = randf_range(2.5,8)
		if st == "walk":
			goal = home+Vector3(randf_range(-9,9),0,randf_range(-9,9)); if def.ai != "bird" and game.in_base(goal): goal = position+(position-goal).normalized()*5; if game.in_base(home): home = goal # лагерь обходят стороной
	elif st != "walk" and position.distance_to(home) < 14: return
	else: st = "walk"
	var v := goal-position; v.y = 0
	if v.length() < .6: st = "idle"; return
	_move(v.normalized(), def.walk if position.distance_to(home) < 20 else def.run*.7, d)
var look_y := INF         # куда смотреть на ходу: иначе туда же, куда идёт
func _move(u: Vector3, sp: float, d: float) -> void:
	if held_t > 0: return
	if hum_ and look_y == INF: sp *= clampf(cos(angle_difference(yaw,atan2(u.x,u.z)))*1.25,.18,1.0) # сначала разворот, потом бег: боком не бегает
	if not hum_ and not def.has("boss") and not def.has("fly") and def.ai != "bird": # живое тело: разгон, инерция, поворот по дуге
		spd = move_toward(minf(spd,Vector2(vel.x,vel.z).length()+3.0),sp*(1.0-get_meta("lame",0.0)),d*(9.0+sp)); sp = spd; yaw = lerp_angle(yaw,atan2(u.x,u.z),minf(1,d*(5.5 if sp > 3 else 7.0))); if sp > 2.4: u = (u*.35+Vector3(sin(yaw),0,cos(yaw))*.65).normalized() if absf(angle_difference(yaw,atan2(u.x,u.z))) < 1.9 else Vector3(sin(yaw),0,cos(yaw))
	if hum_ and game.world.gy_deep(position+u*1.2): u = u.rotated(Vector3.UP,1.2 if id%2 else -1.2)
	var np: Vector3 = game.world.climb(position,position+u*sp*d) if not def.has("fly") else position+u*sp*d; if st in ["walk"] and np.distance_to(position) < sp*d*.3: st = "idle"
	var h0: float = game.gy(position.x,position.z); var q: Vector3 = game.world.push(np, def.r*.8); var b: Vector3 = game.step(position,game.push_builds(q, def.r*.8)) if not def.has("fly") else game.push_builds(q, def.r*.8)
	if b.distance_to(q) > .02 and st == "chase":
		stuck += d
		if stuck > .5: stuck = 0; do_anim("attack1", .8); Net.all("manim", [id,"attack1",.8]); game.hit_build(position+u*(def.r+.7), def.dmg*1.2); st = "wind"; stt = .8
	else: stuck = maxf(0, stuck-d*.5)
	var h1: float = game.gy(b.x,b.z)
	if h1 < -.95 and h1 < h0 and not def.has("fly"): b = position; goal = home
	b = game.world.cave_clip(position,b); position.x = b.x; position.z = b.z
	if hum_ or def.has("boss") or def.has("fly") or def.ai == "bird": yaw = lerp_angle(yaw, atan2(u.x,u.z) if look_y == INF else look_y, minf(1,d*(9 if hum_ else 7)))

# ---------- птицы: клюют, пугаются, улетают ----------
func flush(from: Vector3) -> void: # взлёт от опасности
	if st == "fly" and flyt > 0 and circ == Vector3.INF: return
	var u := position-from; u.y = 0; u = u.normalized() if u.length() > .1 else Vector3.RIGHT; u = u.rotated(Vector3.UP,randf_range(-.55,.55)); st = "fly"; alt = def.alt_h*randf_range(.85,1.25); circ = Vector3.INF; goal = position+u*randf_range(48,70); flyt = 9.0; aware = 1.0
	if not has_meta("fl"): set_meta("fl",1); Net.all("snd",["flutter",position.x,position.z,-2,40])
	for k in game.mobs: var m = game.mobs[k]; if m != self and m.type == type and not m.dead and m.position.distance_to(position) < 13 and (m.st != "fly" or m.circ != Vector3.INF): m.flush(from)
func _bird(d: float) -> void:
	var n := _near(); var P = game.players.get(n[0]); var dist: float = n[1]
	if dist > 78: game.gone(self); return
	if P and st != "fly" or circ != Vector3.INF:
		var sn: bool = P.pstate & 32; var sh: float = def.sense*(.42 if sn else (1.5 if P.anim in ["run","sprint"] else 1.0))*game.life.shy(position); var arm: bool = P.pstate & 2
		if arm: sh *= 1.15
		if circ != Vector3.INF: sh = 0.0
		if dist < sh or panic > 0 or enr > 0: flush(P.position); return
		for k in game.mobs: var m = game.mobs[k]; if not m.dead and m.def.ai != "bird" and m.position.distance_to(position) < 4 and m.vel.length() > 2.2: flush(m.position); return
		if game.fire.near(position,6): flush(game.fire.near_pos(position)); return
	if st == "fly":
		flyt -= d
		if circ != Vector3.INF: # парит кругами
			var c := position-circ; c.y = 0; var a := atan2(c.x,c.z)+(.5 if id%2 else -.5); goal = circ+Vector3(sin(a),0,cos(a))*(9+id%6)
			if panic > 0 or enr > 0: flush(P.position if P else circ)
			elif flyt < 0: circ = Vector3.INF; goal = position+Vector3(randf()-.5,0,randf()-.5).normalized()*70; flyt = 9
		var v := goal-position; v.y = 0; var sp: float = def.run*(1.0 if circ == Vector3.INF else .62); var wy := atan2(v.x,v.z); yaw += clampf(angle_difference(yaw,wy),-1,1)*minf(1,d*(3.2 if circ == Vector3.INF else 1.4)); position += Vector3(sin(yaw),0,cos(yaw))*sp*d
		if v.length() < 3 and circ == Vector3.INF or flyt < -4:
			if dist > 40 or flyt < -6: game.gone(self)
			elif game.gy(position.x,position.z) > .1 or def.has("water"):
				st = "idle"; stt = 3; aware = 0; home = position; panic = 0; if has_meta("fl"): remove_meta("fl")
			else: goal += v.normalized()*20; flyt = 3
		return
	stt -= d
	if type == "b_owl" and game.night() < .4: st = "sleep"; return
	if stt <= 0:
		st = ["graze","graze","walk","idle"].pick_random(); stt = randf_range(1.0,3.5); if st == "walk": goal = home+Vector3(randf_range(-3,3),0,randf_range(-3,3))
		if randf() < .012 and dist > 14: flush(position+Vector3(randf()-.5,0,randf()-.5))
	if st == "walk":
		var v := goal-position; v.y = 0
		if v.length() < .2 or (def.has("water") != (game.world.h(goal.x,goal.z) < -.05) and not type in ["b_gull"]): st = "idle"; return
		position += v.normalized()*def.walk*d; yaw = lerp_angle(yaw,atan2(v.x,v.z),minf(1,d*8))

const PK := {"boar":1,"deer":1,"e_boar":1,"boss1":1,"wolf":2,"wolf2":2,"wolf_c":2,"wolf_b":2,"e_wolf":2,"fox":2,"hare":2,"bear":2,"e_bear":2,"boss5":2,"toad":3,"e_toad":3,"frog":3,"spider":4,"e_weaver":4,"e_mother":2,"seal":4} # вид следа
static func slope_q(g, p: Vector3, y: float, r: float) -> Quaternion: # тело лежит на склоне, а не висит над ним
	var L := clampf(r*.8,.3,1.4); var n := Vector3(g.gy(p.x-L,p.z)-g.gy(p.x+L,p.z),L*2,g.gy(p.x,p.z-L)-g.gy(p.x,p.z+L)).normalized(); return Quaternion(Vector3.UP,n)*Quaternion(Vector3.UP,y)

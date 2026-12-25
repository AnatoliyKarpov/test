class_name Animx extends Node
# Слои анимации игрока: ноги идут своим шагом, руки бьют, всё перетекает друг в друга
var ap: AnimationPlayer
var tree: AnimationTree
var base := ""
var act := ""
var act_t := 0.0         # сколько осталось действию
var act_len := 0.0
var amt := 0.0           # вес действия
var leg := 0.0           # вес «ноги идут сами»
var hold := false        # удерживаемая поза (щит, лук)
var phase := 0.0
var bsp := 1.0
var full := false
var rate := 1.0        # темп гребли
var nat := {}
signal foot(right: bool)
const BASE := ["idle","idle2","idle3","idle_c","walk","jog","run","sprint","walk_b","walk_l","walk_r","sneak","sit","sitc","row","sleep","stun","death","death2","death3"]
const ACT := ["sw1","gs4","ga3","dg1","dg2","dg3","dg4","sw2","sw3","ax1","ax2","ax3","mine","sp1","sp2","sp3","ss1","ss2","ss3","pu1","pu2","block","block_hit","parry","bow","bow_hold","bow_rel","cast","throw","roll","gather","build","eat","drink","hurt","cheer","gs1","gs2","gs3","ga1","ga2","du1","du2","du3","chg","xb_hold","xb_rel","xb_load","em_wave","em_point","em_bow","em_nod","em_no","em_laugh","em_call","em_dance","em_clap","block_w","block_w_hit","block_2h","hurt2","fish","fish_cast","car_g","car_s","car_x","grd_s","port","grd_sw","chg_sw","sw4","grd_ax","chg_ax","ax4","grd_mc","mc1","mc2","mc3","chg_mc","mc4","grd_sp","chg_sp","sp4","grd_ss","chg_ss","ss4","grd_gs","chg_gs","grd_ga","chg_ga","ga4","grd_du","chg_du","du4","dig","fill","mow","grd_jv","grd_rs","rs1","chg_rs","rs4","blk_sw","blk_ax","blk_mc","blk_dg","blk_du","blk_sp","blk_gs","blk_ga","grd_dg","chg_dg","car_r"]
const WHOLE := ["roll","gather","cheer","em_bow","em_dance","em_laugh","port"]
const HOLD := ["block","bow_hold","xb_hold","block_w","fish","car_x","grd_sw","chg_sw","grd_ax","chg_ax","grd_mc","chg_mc","grd_sp","chg_sp","grd_ss","chg_ss","grd_gs","chg_gs","grd_ga","chg_ga","grd_du","chg_du","grd_jv","grd_rs","chg_rs","blk_sw","blk_ax","blk_mc","blk_dg","blk_du","blk_sp","blk_gs","blk_ga","grd_dg","chg_dg","car_r"]
const LOW := ["hips","legU.L","legU.R","legL.L","legL.R","foot.L","foot.R","toe.L","toe.R","root"]
static var _nat := {}
const LOCO := ["walk","jog","run","sprint"]
const SIDE := ["sneak","walk_b","walk_l","walk_r"]
var pos := 0.0           # точка на шкале шага
var since := 1.0
var ak := 0             # две дорожки действий: новое вырастает из старого
var axb := 0.0
# шаг приведён к единому циклу: все походки идут в одной фазе и плавно переливаются
func _norm(n: String) -> String:
	var k := "n_"+n; if ap.has_animation(k): return k
	var a: Animation = ap.get_animation(n).duplicate(true); var L := a.length
	for t in a.get_track_count():
		var K := []; for q in a.track_get_key_count(t): K.append([a.track_get_key_time(t,q)/L,a.track_get_key_value(t,q),a.track_get_key_transition(t,q)])
		while a.track_get_key_count(t) > 0: a.track_remove_key(t,0)
		for q in K: a.track_insert_key(t,minf(q[0],1.0),q[1],q[2])
	a.length = 1.0; a.loop_mode = Animation.LOOP_LINEAR; ap.get_animation_library("").add_animation(k,a); return k
# дорожка «куда смотрит корпус»: копия поворота таза, которую ноги не перебивают
func _aim(sk: Skeleton3D) -> void:
	if sk.find_bone("aimh") < 0: var i := sk.get_bone_count(); sk.add_bone("aimh"); sk.set_bone_rest(i,Transform3D(sk.get_bone_rest(sk.find_bone("hips")).basis,Vector3.ZERO)); sk.reset_bone_pose(i)
	for n in ap.get_animation_list():
		var a: Animation = ap.get_animation(n); var src := -1; var has := false
		for t in a.get_track_count():
			if a.track_get_type(t) != Animation.TYPE_ROTATION_3D: continue
			var sp := String(a.track_get_path(t)); if sp.ends_with(":hips"): src = t
			elif sp.ends_with(":aimh"): has = true
		if has or src < 0: continue
		a.copy_track(src,a); var q := a.get_track_count()-1; a.track_set_path(q,NodePath(String(a.track_get_path(src)).replace(":hips",":aimh")))
func setup(p: AnimationPlayer, mdl: Node3D) -> void:
	ap = p; ap.stop(); if String(mdl.get_meta("nm","")).begins_with("hero_"): _aim(mdl.find_children("*","Skeleton3D",true,false)[0])
	if _nat.is_empty(): _nat = JSON.parse_string(FileAccess.get_file_as_string("res://data/anims.json"))
	nat = _nat.get(mdl.get_meta("nm","hero_m"),_nat.player); var t := AnimationNodeBlendTree.new()
	for q in [["B0",BASE],["B1",BASE],["A0",ACT],["A1",ACT]]:
		var lc: bool = q[0][0] == "B"; var tr := AnimationNodeTransition.new(); tr.xfade_time = .18 if lc else 0.0; tr.allow_transition_to_self = not lc; var names: Array = q[1].filter(func(n): return ap.has_animation(n) and not (lc and (n in LOCO or n in SIDE)))
		if lc: names.append("loco"); names.append_array(SIDE)
		tr.input_count = 0
		for i in names.size():
			tr.add_input(names[i]); tr.set_input_reset(i, not lc)
			if lc and names[i] == "loco":
				var bs := AnimationNodeBlendSpace1D.new(); bs.min_space = 0; bs.max_space = 11; bs.sync = true; for n in LOCO: var an := AnimationNodeAnimation.new(); an.animation = _norm(n); bs.add_blend_point(an,nat[n])
				t.add_node(q[0]+"_loco_",bs); var ts := AnimationNodeTimeScale.new(); t.add_node(q[0]+"_loco",ts); t.connect_node(q[0]+"_loco",0,q[0]+"_loco_"); continue
			if lc and names[i] == "row": var a3 := AnimationNodeAnimation.new(); a3.animation = "row"; ap.get_animation("row").loop_mode = Animation.LOOP_LINEAR; t.add_node(q[0]+"_row_",a3); var t3 := AnimationNodeTimeScale.new(); t.add_node(q[0]+"_row",t3); t.connect_node(q[0]+"_row",0,q[0]+"_row_"); continue
			if lc and names[i] in SIDE: var a2 := AnimationNodeAnimation.new(); a2.animation = _norm(names[i]); t.add_node(q[0]+"_"+names[i]+"_",a2); var t2 := AnimationNodeTimeScale.new(); t.add_node(q[0]+"_"+names[i],t2); t.connect_node(q[0]+"_"+names[i],0,q[0]+"_"+names[i]+"_"); continue
			var a := AnimationNodeAnimation.new(); a.animation = names[i]; t.add_node(q[0]+"_"+names[i], a)
			ap.get_animation(names[i]).loop_mode = Animation.LOOP_LINEAR if (lc and not String(names[i]).begins_with("death")) or names[i] in HOLD else Animation.LOOP_NONE
		t.add_node(q[0], tr); for i in names.size(): t.connect_node(q[0], i, q[0]+"_"+names[i])
	for k in 2: t.add_node("SA%d" % k, AnimationNodeTimeScale.new()); t.connect_node("SA%d" % k,0,"A%d" % k)
	t.add_node("AX", AnimationNodeBlend2.new()); t.connect_node("AX",0,"SA0"); t.connect_node("AX",1,"SA1")
	var lg := AnimationNodeBlend2.new(); lg.filter_enabled = true; var sk: Skeleton3D = mdl.find_children("*","Skeleton3D",true,false)[0]; var root: Node = ap.get_node(ap.root_node); var sp := String(root.get_path_to(sk))
	var LW := LOW.duplicate(); for i in 12: LW.append("sk%da" % i); LW.append("sk%db" % i)
	for b in LW:
		var bn: String = b if sk.find_bone(b) >= 0 else b.replace(".","_"); lg.set_filter_path(NodePath(sp+":"+bn), true)
	t.add_node("LG", lg); t.connect_node("LG",0,"AX"); t.connect_node("LG",1,"B1"); var mx := AnimationNodeBlend2.new(); t.add_node("MX", mx); t.connect_node("MX",0,"B0"); t.connect_node("MX",1,"LG"); t.connect_node("output",0,"MX")
	tree = AnimationTree.new(); tree.tree_root = t; ap.get_parent().add_child(tree); tree.anim_player = tree.get_path_to(ap); tree.active = true; go("idle", 1.0)
func go(n: String, _sp := 1.0) -> void:
	var a := "loco" if n in LOCO else n; var b := "loco" if base in LOCO else base
	if a == b: base = n; return
	if since < .19 and not n.begins_with("death") and not base.begins_with("death"): return # не рвём незаконченный переход
	var lc := (a == "loco" or a in SIDE) and (b == "loco" or b in SIDE); base = n; since = 0.0
	if not lc: phase = 0.0; if a == "loco": pos = 0.0
	tree["parameters/B0/transition_request"] = a; tree["parameters/B1/transition_request"] = a
func len_of(n: String) -> float: return ap.get_animation(n).length if ap.has_animation(n) else 1.0
func play(n: String, dur: float, whole := false) -> void:
	if not ap.has_animation(n): return
	act = n; act_len = dur; act_t = dur; hold = n in HOLD; full = whole
	ak = 1-ak; tree["parameters/A%d/transition_request" % ak] = n; tree["parameters/SA%d/scale" % ak] = len_of(n)/dur if not hold else 1.0
	axb = float(ak); amt = 1.0; if whole: leg = 0.0
	if inert: inert.jolt(clampf(dur*.26,.10,.17) if not hold else .22)
var inert: Inert
func stop() -> void: act_t = 0; hold = false; act = ""
func tick(d: float, speed: float) -> void:
	if not hold: act_t = maxf(0, act_t-d)
	tree["parameters/AX/blend_amount"] = smoothstep(0,1,axb); since += d; pos = lerpf(pos,speed,minf(1,d*9)); var fr := 1.0
	if base in LOCO: # длина цикла в метрах между соседними походками
		var i := 0; while i < 2 and pos > nat[LOCO[i+1]]: i += 1
		var u := clampf((pos-nat[LOCO[i]])/(nat[LOCO[i+1]]-nat[LOCO[i]]),0,1); var st := lerpf(nat[LOCO[i]]*len_of(LOCO[i]),nat[LOCO[i+1]]*len_of(LOCO[i+1]),u); fr = clampf(speed/st,.45,2.4)
		for q in ["B0","B1"]: tree["parameters/%s_loco_/blend_position" % q] = pos; tree["parameters/%s_loco/scale" % q] = fr
	elif base in SIDE: fr = clampf(speed/maxf(.1,nat.get(base,1.0)*len_of(base)),.0,2.6); if base == "sneak" and speed < .3: fr = 0.0
	if base in SIDE: for q in SIDE: tree["parameters/B0_%s/scale" % q] = fr; tree["parameters/B1_%s/scale" % q] = fr
	if base == "row": for q in ["B0","B1"]: tree["parameters/%s_row/scale" % q] = rate
	var on := (hold or act_t > .10) and act != ""
	if not on and amt > 0: amt = 0.0; if inert: inert.jolt(.26)
	leg = move_toward(leg, 1.0 if speed > .9 and not full else 0.0, d*7)
	if act_t <= 0 and not hold and amt <= 0: act = ""
	tree["parameters/MX/blend_amount"] = smoothstep(0,1,amt); tree["parameters/LG/blend_amount"] = leg
	if base in LOCO or base in SIDE:
		var o := phase; phase += d*fr
		if floori(phase*2) != floori(o*2): foot.emit(floori(phase*2)%2 == 1)

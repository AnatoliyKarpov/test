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
var nat := {}
signal foot(right: bool)
const BASE := ["idle","idle2","idle3","idle_c","walk","jog","run","sprint","walk_b","walk_l","walk_r","sneak","sit","sleep","stun","death"]
const ACT := ["sw1","sw2","sw3","ax1","ax2","ax3","mine","sp1","sp2","sp3","pu1","pu2","block","block_hit","parry","bow","bow_hold","bow_rel","cast","throw","roll","gather","build","eat","drink","hurt","cheer"]
const LOW := ["hips","legU.L","legU.R","legL.L","legL.R","foot.L","foot.R","toe.L","toe.R","root"]
static var _nat := {}
func setup(p: AnimationPlayer, mdl: Node3D) -> void:
	ap = p; ap.stop(); if _nat.is_empty(): _nat = JSON.parse_string(FileAccess.get_file_as_string("res://data/anims.json"))
	nat = _nat.player; var t := AnimationNodeBlendTree.new()
	for q in [["B0",BASE],["B1",BASE],["AC",ACT]]:
		var tr := AnimationNodeTransition.new(); tr.xfade_time = .2 if q[0] != "AC" else .07; var names: Array = q[1].filter(func(n): return ap.has_animation(n))
		tr.input_count = 0
		for i in names.size():
			tr.add_input(names[i]); tr.set_input_reset(i, q[0] == "AC"); var a := AnimationNodeAnimation.new(); a.animation = names[i]; t.add_node(q[0]+"_"+names[i], a)
			ap.get_animation(names[i]).loop_mode = Animation.LOOP_LINEAR if (q[0] != "AC" and names[i] != "death") or names[i] in ["block","bow_hold"] else Animation.LOOP_NONE
		t.add_node(q[0], tr); for i in names.size(): t.connect_node(q[0], i, q[0]+"_"+names[i])
	for n in ["S0","S1","SA"]: t.add_node(n, AnimationNodeTimeScale.new())
	t.add_node("SK", AnimationNodeTimeSeek.new()); t.connect_node("S0",0,"B0"); t.connect_node("S1",0,"B1"); t.connect_node("SK",0,"AC"); t.connect_node("SA",0,"SK")
	var lg := AnimationNodeBlend2.new(); lg.filter_enabled = true; var sk: Skeleton3D = mdl.find_children("*","Skeleton3D",true,false)[0]; var root: Node = ap.get_node(ap.root_node); var sp := String(root.get_path_to(sk))
	for b in LOW:
		var bn: String = b if sk.find_bone(b) >= 0 else b.replace(".","_"); lg.set_filter_path(NodePath(sp+":"+bn), true)
	t.add_node("LG", lg); t.connect_node("LG",0,"SA"); t.connect_node("LG",1,"S1"); var mx := AnimationNodeBlend2.new(); t.add_node("MX", mx); t.connect_node("MX",0,"S0"); t.connect_node("MX",1,"LG"); t.connect_node("output",0,"MX")
	tree = AnimationTree.new(); tree.tree_root = t; ap.get_parent().add_child(tree); tree.anim_player = tree.get_path_to(ap); tree.active = true; go("idle", 1.0)
func go(n: String, sp := 1.0) -> void:
	bsp = sp; tree["parameters/S0/scale"] = sp; tree["parameters/S1/scale"] = sp
	if n == base: return
	var locomotive := n in ["walk","jog","run","sprint","sneak","walk_b","walk_l","walk_r"] and base in ["walk","jog","run","sprint","sneak","walk_b","walk_l","walk_r"]
	base = n; if not locomotive: phase = 0.0
	tree["parameters/B0/transition_request"] = n; tree["parameters/B1/transition_request"] = n
func len_of(n: String) -> float: return ap.get_animation(n).length if ap.has_animation(n) else 1.0
func play(n: String, dur: float, whole := false) -> void:
	if not ap.has_animation(n): return
	act = n; act_len = dur; act_t = dur; hold = n in ["block","bow_hold"]; full = whole
	tree["parameters/AC/transition_request"] = n; tree["parameters/SK/seek_request"] = 0.0; tree["parameters/SA/scale"] = len_of(n)/dur if not hold else 1.0
func stop() -> void: act_t = 0; hold = false; act = ""
func tick(d: float, speed: float) -> void:
	if not hold: act_t = maxf(0, act_t-d)
	var on := (hold or act_t > .10) and act != ""
	amt = move_toward(amt, 1.0 if on else 0.0, d*(16.0 if on else 6.5)); leg = move_toward(leg, 1.0 if speed > .9 and not full else 0.0, d*7)
	if act_t <= 0 and not hold and amt <= 0: act = ""
	tree["parameters/MX/blend_amount"] = smoothstep(0,1,amt); tree["parameters/LG/blend_amount"] = leg
	if base in ["walk","jog","run","sprint","sneak","walk_b","walk_l","walk_r"]:
		var o := phase; phase += d*bsp/len_of(base)
		if floori(phase*2) != floori(o*2): foot.emit(floori(phase*2)%2 == 1)

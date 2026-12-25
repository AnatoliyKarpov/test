extends SceneTree
# Большой прогон: каждый герой, каждое оружие, каждая походка и каждый удар. Ищет, где вещь входит в тело, где рука дёргается, где вторая рука отпускает рукоять
# -- [m|f|mf] [часть имени оружия] [all]
var out := {}; var runs := 0; var frames := 0
func _initialize(): go.call_deferred()
class Job: 
	var sx; var r; var l; var st; var act; var dur; var pl; var t := 0; var P := {}; var pts := []; var lp := []; var nr = null; var prev := {}; var bad := {}; var idx := {}
const SP := {"idle":0.0,"fight":0.0,"walk":1.6,"jog":3.6,"run":5.2,"sprint":7.4,"sneak":1.8,"walk_b":1.6,"walk_l":2.6,"walk_r":2.6}
func verts(n: Node) -> Array:
	var o := []; var L := [n] if n is MeshInstance3D else []; L.append_array(n.find_children("*","MeshInstance3D",true,false))
	for m in L:
		var T := Transform3D.IDENTITY; var c = m
		while c != n.get_parent(): T = c.transform*T; c = c.get_parent()
		for s in m.mesh.get_surface_count(): var V: PackedVector3Array = m.mesh.surface_get_arrays(s)[0]; var st := maxi(1,V.size()/70); for i in range(0,V.size(),st): o.append(T*V[i])
	return o
const BN := ["hips","spine2","neck","head","legU.L","legU.R","legL.L","legL.R","foot.L","foot.R","armU.L","armU.R","armL.L","armL.R","hand.L","hand.R","chest","fing.L","fing.R"]
func _cap(pl) -> void: # поза после всех поправок видна только в этом сигнале
	pl.skel.skeleton_updated.connect(_grab.bind(pl))
func _grab(pl) -> void:
	var G := {}; for b in BN: G[b] = pl.skel.get_bone_global_pose(pl.skel.find_bone(pl._bn(b)))
	pl.set_meta("G",G)
static func seg(p: Vector3, a: Vector3, b: Vector3) -> float: var u := b-a; var t := clampf((p-a).dot(u)/maxf(.0001,u.length_squared()),0,1); return p.distance_to(a+u*t)
func acts(db, id: String, l: String) -> Array:
	var w: Dictionary = db.I[id]; var sh := l.begins_with("w_shield"); var o := []
	match w.get("t",""):
		"bow": return ["xb_rel","xb_load"] if w.has("xb") else ["bow","bow_rel"]
		"rod": return ["fish_cast"]
		"throw": return ["throw"]
	if w.get("t","") == "shovel": return ["dig","fill","roll"]
	if w.get("t","") == "scythe": return ["mow","roll"]
	if w.get("t","") == "missile": return ["throw","hurt","roll"]
	var c: String = db.cls(id,l != "")
	if w.get("an","") == "chop": o = ["mine"]
	elif c == "rs": o = ["rs1","chg_rs","rs4"]
	elif c == "tl": o = ["build"]
	else: o = [c+"1",c+"2",c+"3","chg_"+c,c+"4","block" if sh else "blk_"+(c if c != "ss" else "sw")]
	return o+["hurt","roll"]
func go():
	await process_frame
	var A = OS.get_cmdline_user_args(); var sxs: String = A[0] if A.size() > 0 else "mf"; var flt: String = A[1] if A.size() > 1 else ""; var db = get_root().get_node("DB"); var J := []; var root := Node3D.new(); get_root().add_child(root)
	var W := []; for id in db.I: var w: Dictionary = db.I[id]; if w.get("slot","") == "r" and (flt == "" or flt in id): W.append(id)
	for sx in sxs:
		for id in W:
			var w: Dictionary = db.I[id]; var off := [""]; if not (db.big(id) or w.has("two") or w.get("t","") in ["bow","rod"] or id in ["u_fang"] or id.begins_with("w_dual")): off = ["","w_shield_iron","w_torch"]
			for l in off:
				for st in SP: J.append([sx,id,l,st,"",0.0])
				for a in acts(db,id,l): for st in ["fight","walk","run"]: J.append([sx,id,l,st,a,w.get("spd",.6)*(1.3 if a.ends_with("3") else 1.0)])
		if flt == "": for st in SP: J.append([sx,"","",st,"",0.0]); J.append([sx,"","w_torch",st,"",0.0]); J.append([sx,"","w_shield_iron",st,"",0.0])
	print("прогонов ",J.size()); var pool := {"m":[],"f":[]}; var live := []; var qi := 0; var t0 := Time.get_ticks_msec()
	while qi < J.size() or live.size():
		while live.size() < 28 and qi < J.size():
			var q: Array = J[qi]; qi += 1; var j := Job.new(); j.sx = q[0]; j.r = q[1]; j.l = q[2]; j.st = q[3]; j.act = q[4]; j.dur = q[5]
			if pool[j.sx].is_empty(): var pl = load("res://scripts/player.gd").new(); root.add_child(pl); pl.setup(null,-1,{"name":"","col":Color("c8553d"),"trait":"wood","sex":j.sx}); pl.set_process(false); pool[j.sx].append(pl); _cap(pl); if pl.cloth: pl.cloth.active = false
			j.pl = pool[j.sx].pop_back(); var p = j.pl; p.ax.stop(); p.ax.amt = 0.0; p.set_eq([j.r,j.l,"","","",""]); j.pts = []; j.lp = []
			for c in p.hand["hand.R"].get_children(): if not c.is_queued_for_deletion(): j.nr = c; var iv: Transform3D = c.transform.affine_inverse(); for v in verts(c): j.pts.append(iv*v)
			for k in ["hand.L"]: for c in p.hand[k].get_children(): if not c.is_queued_for_deletion(): j.lp.append_array(verts(c))
			live.append(j)
		for j in live: _step(j,db)
		await process_frame
		for j in live.duplicate(): if _measure(j,db): live.erase(j); pool[j.sx].append(j.pl); runs += 1
	print("прогонов ",runs," кадров ",frames," за ",(Time.get_ticks_msec()-t0)/1000," с"); var K := out.keys(); K.sort_custom(func(a,b): return out[a][0] > out[b][0])
	var cnt := {}; var lim := int(A[2]) if A.size() > 2 else 18
	for k in K:
		var c: String = k.get_slice(" m ",0).get_slice(" f ",0); cnt[c] = cnt.get(c,0)+1; if cnt[c] <= lim: print("%-10s %.3f  раз %d  пример %s" % [k,out[k][0],out[k][1],out[k][2]])
	print(cnt)
	quit()
func _step(j, db) -> void:
	var pl = j.pl; var it: Dictionary = db.I.get(j.r,{}); var hs: float = SP[j.st]; var t: int = j.t; j.t += 1; pl.fight_t = 5.0 if j.st == "fight" or j.act != "" and t >= 24 else 0.0
	pl.ax.go("idle_c" if j.st == "fight" else j.st); var H: String = pl._carry(it,hs)
	if j.act != "" and t == 24: pl.ax.play(j.act,j.dur*1.15 if not j.act in ["hurt","roll"] else .5,j.act == "roll")
	elif j.act != "" and t > 60 and pl.ax.hold and pl.ax.act == j.act: pl.ax.hold = false; pl.ax.act_t = .1
	elif H != "" and pl.ax.act != H and (pl.ax.act == "" or pl.ax.act_t < .1 and not pl.ax.hold): pl.ax.play(H,1.0)
	elif H == "" and (pl.ax.act.begins_with("car") or pl.ax.act.begins_with("grd_")): pl.ax.hold = false; pl.ax.act_t = .1
	pl._bear(it,hs,false); pl.ax.tick(1/60.0,hs); pl._slip(1/60.0)
func note(j, k: String, v: float, lim: float) -> void:
	if v <= lim: return
	var cl: String = "%s %s %s" % [k,j.sx,(j.act if j.act != "" else j.st)]; cl += " "+String(j.r).trim_prefix("w_").get_slice("_",0)+("+щит" if j.l.begins_with("w_sh") else "+факел" if j.l != "" else "")
	if not out.has(cl): out[cl] = [0.0,0,""]
	out[cl][1] += 1
	if v > out[cl][0]: out[cl][0] = v; out[cl][2] = "%s/%s на ходу %s кадр %d" % [j.r,j.l,j.st,j.t-24]
func _measure(j, db) -> bool:
	var n: int = 24+(75 if j.act == "" else int(j.dur*1.15*60)+22 if not j.act in ["hurt","roll"] else 48)
	if j.t < 22: return false
	frames += 1; var sk: Skeleton3D = j.pl.skel; if j.idx.is_empty(): for b in ["hips","spine2","neck","head","legU.L","legU.R","legL.L","legL.R","foot.L","foot.R","armU.L","armU.R","armL.L","armL.R","hand.L","hand.R","chest","fing.L","fing.R"]: j.idx[b] = sk.find_bone(j.pl._bn(b))
	var G: Dictionary = j.pl.get_meta("G",{}); if G.is_empty(): return false
	var f := func(b): return G[b].origin
	var hd: Vector3 = f.call("head")+G["head"].basis.y.normalized()*.10; var C := [["торс",f.call("hips"),f.call("spine2"),.105],["грудь",f.call("spine2"),f.call("neck")-Vector3(0,.06,0),.115],["голова",hd,hd+Vector3(0,.03,0),.095],["бедроL",f.call("legU.L"),f.call("legL.L"),.065],["бедроR",f.call("legU.R"),f.call("legL.R"),.065],["голеньL",f.call("legL.L"),f.call("foot.L"),.042],["голеньR",f.call("legL.R"),f.call("foot.R"),.042]]
	var pr := []; if j.nr and is_instance_valid(j.nr): for v in j.pts: pr.append(j.nr.transform*v)
	for q in [["hand.R",pr,"armL.L","hand.L"],["hand.L",j.lp,"armL.R","hand.R"]]:
		if q[1].is_empty(): continue
		var H: Transform3D = G[q[0]]; var hp: Vector3 = H.origin
		for v in q[1]:
			var p: Vector3 = H*v; if p.distance_to(hp) < .13: continue
			for c in C: var d: float = c[3]-seg(p,c[1],c[2]); if d > .02: note(j,"вещь в теле:"+c[0],d,.03)
	for a in ["L","R"]:
		var h: Vector3 = G["fing."+a].origin; for c in C.slice(0,3): note(j,"кисть в теле:"+c[0],c[3]-seg(h,c[1],c[2]),.045)
		var e: Vector3 = f.call("armL."+a); var an := rad_to_deg((f.call("armU."+a)-e).angle_to(f.call("hand."+a)-e)); if OS.has_environment("EL") and j.act == OS.get_environment("EL") and j.st == "fight" and a == "R": print(j.act," ",j.r," k",j.t-24," локоть ",int(an))
		if an < 32: note(j,"локоть сложен",32-an,0)
		var up: Vector3 = f.call("hand."+a)-f.call("chest"); var key: String = "h"+a
		if OS.has_environment("TR") and a == OS.get_environment("TR") and j.t > 22 and j.t < 42 and j.prev.has(key): print("%s %s/%s %s k%d рука %.2f кисть %.0f° предпл %.0f° плечо %.0f° вес %.2f поза %.2f напр %s" % [j.act,j.r,j.l,j.st,j.t-24,up.distance_to(j.prev[key]),rad_to_deg(j.prev[key+"q"].angle_to(G["hand."+a].basis.get_rotation_quaternion())),rad_to_deg(j.prev.get(key+"f",Quaternion.IDENTITY).angle_to(G["armL."+a].basis.get_rotation_quaternion())),rad_to_deg(j.prev.get(key+"u",Quaternion.IDENTITY).angle_to(G["armU."+a].basis.get_rotation_quaternion())),j.pl.ax.amt,j.pl.pose.w[a],(G["hand."+a].basis*Vector3(0,cos(deg_to_rad(68)),sin(deg_to_rad(68)))).snapped(Vector3.ONE*.01)])
		j.prev[key+"f"] = G["armL."+a].basis.get_rotation_quaternion(); j.prev[key+"u"] = G["armU."+a].basis.get_rotation_quaternion()
		if j.prev.has(key): var dv: float = up.distance_to(j.prev[key]); note(j,"рывок руки",dv,.10 if j.act == "" else .24); var ra: float = rad_to_deg(j.prev[key+"q"].angle_to(G["hand."+a].basis.get_rotation_quaternion())); note(j,"рывок кисти",ra/100.0,.18 if j.act == "" else .50)
		j.prev[key] = up; j.prev[key+"q"] = G["hand."+a].basis.get_rotation_quaternion()
	for a in ["L","R"]: # кисть: насколько согнута относительно предплечья
		var ai := sk.find_bone(j.pl._bn("armL."+a)); var hi: int = j.idx["hand."+a]; var ra := sk.get_bone_global_rest(ai).basis.get_rotation_quaternion(); var rh := sk.get_bone_global_rest(hi).basis.get_rotation_quaternion(); var ga: Quaternion = G["armL."+a].basis.get_rotation_quaternion()*ra.inverse(); var gh: Quaternion = G["hand."+a].basis.get_rotation_quaternion()*rh.inverse(); var rq := (ga.inverse()*gh).normalized(); if rq.w < 0: rq = -rq
		var fx := (sk.get_bone_global_rest(hi).origin-sk.get_bone_global_rest(ai).origin).normalized(); var tw := Quaternion(fx.x*Vector3(rq.x,rq.y,rq.z).dot(fx),fx.y*Vector3(rq.x,rq.y,rq.z).dot(fx),fx.z*Vector3(rq.x,rq.y,rq.z).dot(fx),rq.w).normalized(); var sg := rad_to_deg((rq*tw.inverse()).get_angle()); sg = minf(sg,360-sg); var ta := rad_to_deg(tw.get_angle()); ta = minf(ta,360-ta)
		if a == "R" and j.pts.size() or a == "L" and j.lp.size(): note(j,"кисть вывернута",sg,62.0); note(j,"предплечье скручено",ta,100.0)
	if db.big(j.r) and (j.act == "" and j.st in ["idle","fight"] or j.pl.ax.act == j.act and j.pl.ax.amt > .97 and j.pl.ax.act_t > .12) and j.act in ["","gs1","gs2","gs3","gs4","ga1","ga2","ga3","blk_gs","blk_ga"]: # вторая рука на рукояти
		var H: Transform3D = G["hand.R"]; var gp: Vector3 = f.call("fing.R"); var far := gp; var bd := 0.0; for v in pr: var p: Vector3 = H*v; if p.distance_to(gp) > bd: bd = p.distance_to(gp); far = p
		var ax: Vector3 = (far-gp).normalized(); var w: Vector3 = f.call("fing.L")-gp; note(j,"левая не на рукояти",(w-ax*w.dot(ax)).length(),.10)
	return j.t >= n

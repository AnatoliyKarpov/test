extends SceneTree
func _initialize(): go.call_deferred()
var cam; var rt; var n := 0
func snap(nd: Node3D, m: String, dir: Vector3, up: Vector3, k: float) -> void:
	var bb := AABB(); var first := true
	for mi in ([nd] if nd is MeshInstance3D else [])+nd.find_children("*","MeshInstance3D",true,false):
		if not mi.is_visible_in_tree(): continue
		var a: AABB = mi.global_transform*mi.get_aabb(); bb = a if first else bb.merge(a); first = false
	var c := bb.get_center(); cam.look_at_from_position(c+dir.normalized()*20,c,up); var mx := 0.0
	for i in 8: var p = cam.global_transform.affine_inverse()*bb.get_endpoint(i); mx = maxf(mx,maxf(absf(p.x),absf(p.y)))
	cam.size = mx*k; for i in 3: await process_frame
	await RenderingServer.frame_post_draw; get_root().get_texture().get_image().save_png("/tmp/icraw/"+("b_"+m if m.begins_with("boat") else m)+".png"); n += 1
func go():
	await process_frame
	var L = load("res://scripts/lib.gd"); L.textures(); var bk := Image.create(2,2,false,Image.FORMAT_RGBA8); bk.fill(Color(0,0,0,0)); var bt := ImageTexture.create_from_image(bk); for i in 3: RenderingServer.global_shader_parameter_set("spl%d" % i,bt)
	L.gmat().albedo_color = Color(.82,.82,.82); RenderingServer.global_shader_parameter_set("gwet",0.0); rt = Node3D.new(); get_root().add_child(rt)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; var sk := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(.62,.70,.9); sm.sky_horizon_color = Color(.95,.9,.82); sm.ground_bottom_color = Color(.3,.24,.2); sk.sky_material = sm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 1.0; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = .92; e.tonemap_white = 6.0; we.environment = e; rt.add_child(we)
	for q in [[Vector3(-42,38,0),2.5,Color(1,.93,.82)],[Vector3(-12,-145,0),2.6,Color(.6,.75,1)],[Vector3(-25,-75,0),2.0,Color(1,.95,.88)]]: var s := DirectionalLight3D.new(); s.rotation_degrees = q[0]; s.light_energy = q[1]; s.light_color = q[2]; rt.add_child(s)
	get_root().transparent_bg = true; get_root().size = Vector2i(448,448); get_root().msaa_3d = Viewport.MSAA_8X; cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; rt.add_child(cam); cam.current = true
	var A := OS.get_cmdline_user_args(); var F := []
	for f in DirAccess.get_files_at("res://models"): var m := f.get_basename(); if f.ends_with(".glb") and m.substr(0,2) in ["i_","w_","t_","b_","u_"] and not m in ["i_arrow_fly","b_trap2","b_gatedoor"] and (A.is_empty() or m in A): F.append(m)
	for m in ["boat","boat4"]: if A.is_empty() or m in A: F.append(m)
	for m in F:
		var nd: Node3D = L.inst(m,"low"); rt.add_child(nd); var w: bool = m.substr(0,2) in ["w_","u_"] and not m == "w_flask"; var sh: bool = m.begins_with("w_shield"); var dir := Vector3(.5,.72,1) if not w else Vector3(-1,.10,.30); var up := Vector3(0,1,.9).normalized() if w and not sh else Vector3.UP
		var K := {"w_spear":.46,"u_thorn":.46,"w_jav":.6,"w_rod":.42,"w_gsw":.74,"w_gax":.74,"u_butcher":.8,"w_sword":.8,"w_axe":.84,"w_pick":.84,"w_bow":.8,"u_long":.76,"w_mace":.84,"w_hammer":.9,"w_arrow":.72,"w_torch":.85}
		for q in K: if m.begins_with(q): nd.scale.y = K[q]
		if m == "b_gate2": var g2: Node3D = L.inst("b_gate2door","low"); g2.position.x = -.9; nd.add_child(g2)
		if m == "b_gate": var gd: Node3D = L.inst("b_gatedoor","low"); gd.position.x = -.8; nd.add_child(gd)
		if sh: dir = Vector3(.28,.2,1)
		if m == "w_shovel": dir = Vector3(-.45,.35,-1); up = Vector3(-1,1,0).normalized(); nd.scale = Vector3(1.45,1.0,1.45) # полотно лицом к нам, иначе похоже на копьё
		if m.begins_with("w_xbow"): dir = Vector3(.25,.25,-1); up = Vector3(-.75,1,0).normalized()
		if m in ["i_hide","i_pelt","i_fur"]: dir = Vector3(.12,1,.55)
		if m in ["i_feather","i_plume"]: dir = Vector3(.1,1,.35); up = Vector3(-.7,0,-1).normalized()
		if m in ["t_cape","t_silk","t_plume"]: dir = Vector3(.3,.25,1)
		if m in ["b_trap","b_logtrap"]: dir = Vector3(.4,1.1,1)
		if m.begins_with("w_dual") or m == "u_fang":
			nd.rotation = Vector3(.62,0,0); nd.position = Vector3(.0,0,.0); var n2: Node3D = L.inst(m,"low"); nd.add_child(n2); n2.transform = nd.transform.affine_inverse()*Transform3D(Basis(Vector3.RIGHT,-.62)*Basis(Vector3.UP,PI),Vector3(-.06,0,0)); up = Vector3.UP; dir = Vector3(-1,.1,.06)
			nd.position.z = -.12; n2.global_position.z = .12
		await snap(nd,m,dir,up,2.0 if w else 2.05); nd.queue_free(); await process_frame
	if A.is_empty() or "armor" in A:
		var o: Node3D = L.actor("player"); rt.add_child(o); var P: Array = o.find_children("*","MeshInstance3D",true,false); var ap: AnimationPlayer = o.get_meta("ap"); ap.play("idle"); ap.seek(.1,true); ap.pause()
		for i in 5: await process_frame
		for k in "hbl":
			for i in range(1,6):
				for q in P: q.visible = q.name == "%s%d" % [k,i]
				await snap(o,"%s_%d" % [k,i],Vector3(.35,.22,1),Vector3.UP,2.05)
	print("icons ",n); quit()

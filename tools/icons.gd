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
	await RenderingServer.frame_post_draw; get_root().get_texture().get_image().save_png("res://icons/"+m+".png"); n += 1
func go():
	await process_frame
	var L = load("res://scripts/lib.gd"); L.textures(); var bk := Image.create(2,2,false,Image.FORMAT_RGBA8); bk.fill(Color(0,0,0,0)); var bt := ImageTexture.create_from_image(bk); for i in 3: RenderingServer.global_shader_parameter_set("spl%d" % i,bt)
	L.gmat().albedo_color = Color(.82,.82,.82); RenderingServer.global_shader_parameter_set("gwet",0.0); rt = Node3D.new(); get_root().add_child(rt)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_CLEAR_COLOR; var sk := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(.62,.70,.9); sm.sky_horizon_color = Color(.95,.9,.82); sm.ground_bottom_color = Color(.3,.24,.2); sk.sky_material = sm; e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; e.ambient_light_energy = 1.0; e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.25; e.tonemap_white = 6.0; we.environment = e; rt.add_child(we)
	for q in [[Vector3(-42,38,0),2.2,Color(1,.93,.82)],[Vector3(-15,-140,0),1.3,Color(.6,.75,1)],[Vector3(-25,-75,0),2.0,Color(1,.95,.88)]]: var s := DirectionalLight3D.new(); s.rotation_degrees = q[0]; s.light_energy = q[1]; s.light_color = q[2]; rt.add_child(s)
	get_root().transparent_bg = true; get_root().size = Vector2i(144,144); get_root().msaa_3d = Viewport.MSAA_8X; cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; rt.add_child(cam); cam.current = true
	var A := OS.get_cmdline_user_args(); var F := []
	for f in DirAccess.get_files_at("res://models"): var m := f.get_basename(); if f.ends_with(".glb") and m.substr(0,2) in ["i_","w_","t_","b_"] and (A.is_empty() or m in A): F.append(m)
	for m in F:
		var nd: Node3D = L.inst(m,"low"); rt.add_child(nd); var w: bool = m.begins_with("w_") and not m == "w_flask"; var sh: bool = m.begins_with("w_shield"); var dir := Vector3(.55,.62,1) if not w else Vector3(-1,.12,.25)
		if sh: dir = Vector3(.3,.2,1)
		await snap(nd,m,dir,Vector3.UP if not w or sh or m.begins_with("w_arrow") else Vector3(0,1,.9).normalized(),1.9 if w else 2.0); nd.queue_free(); await process_frame
	if A.is_empty() or "armor" in A:
		var o: Node3D = L.actor("player"); rt.add_child(o); var P: Array = o.find_children("*","MeshInstance3D",true,false); var ap: AnimationPlayer = o.get_meta("ap"); ap.play("idle"); ap.seek(.1,true); ap.pause()
		for i in 5: await process_frame
		for k in "hbl":
			for i in range(1,6):
				for q in P: q.visible = q.name == "%s%d" % [k,i]
				await snap(o,"%s_%d" % [k,i],Vector3(.35,.22,1),Vector3.UP,2.05)
	print("icons ",n); quit()

extends SceneTree
# удары одного оружия крупно. -- папка пол оружие левая броня  список: st[*сек] (состояния и удары подряд)   --fixed-fps 30
var NAMES := {}
func _initialize(): go.call_deferred()
func go():
	await process_frame
	var A = OS.get_cmdline_user_args(); var L = load("res://scripts/lib.gd"); L.textures(); var bk = Image.create(2,2,false,Image.FORMAT_RGBA8); bk.fill(Color(0,0,0,0)); var bt = ImageTexture.create_from_image(bk); for i in 3: RenderingServer.global_shader_parameter_set("lay%d" % i, bt)
	RenderingServer.global_shader_parameter_set("ppos",Vector3(999,0,999)); var root = Node3D.new(); get_root().add_child(root); var env = WorldEnvironment.new(); var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.30,.33,.36); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.72,.78,.9); e.ambient_light_energy = .75; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment = e; root.add_child(env)
	var s = DirectionalLight3D.new(); s.rotation_degrees = Vector3(-48,28,0); s.light_energy = 1.5; s.light_color = Color(1,.95,.86); s.shadow_enabled = true; s.directional_shadow_max_distance = 14.0; root.add_child(s); var f = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(80,80); f.mesh = pm; var fm = StandardMaterial3D.new(); fm.albedo_color = Color(.36,.40,.33); f.material_override = fm; root.add_child(f)
	var gr = MeshInstance3D.new(); var im = ImmediateMesh.new(); gr.mesh = im; var gm = StandardMaterial3D.new(); gm.shading_mode = 0; gm.albedo_color = Color(.44,.48,.40); gr.material_override = gm; im.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(-20,21): im.surface_add_vertex(Vector3(i,.004,-20)); im.surface_add_vertex(Vector3(i,.004,20)); im.surface_add_vertex(Vector3(-20,.004,i)); im.surface_add_vertex(Vector3(20,.004,i))
	im.surface_end(); root.add_child(gr)
	var PL := []; var yw := [35.0,-60.0] ; var arm: String = A[4]
	for k in 2:
		var pl = load("res://scripts/player.gd").new(); root.add_child(pl); pl.setup(null,-1,{"name":"","col":Color("c8553d"),"trait":"wood","sex":A[1]}); pl.set_process(false); pl.label.visible = false; pl.set_eq([A[2],A[3]]+(["h_"+arm,"b_"+arm,"l_"+arm] if arm != "0" else ["","",""])+["" if arm == "0" else "t_cape"]); pl.position = Vector3(-1.2+2.45*k,0,0); pl.mdl.rotation.y = deg_to_rad(yw[k]); PL.append(pl)
	var cam = Camera3D.new(); cam.fov = 17.5; root.add_child(cam); cam.position = Vector3(0,2.5,7.6); cam.look_at(Vector3(0,1.08,0)); cam.current = true
	var lb = Label.new(); lb.position = Vector2(18,12); lb.add_theme_font_size_override("font_size",24); get_root().add_child(lb)
	get_root().size = Vector2i(960,540); get_root().msaa_3d = Viewport.MSAA_2X; RenderingServer.render_loop_enabled = false
	var SP := {"idle":0.0,"walk":1.6,"jog":4.0,"run":5.2,"sprint":6.9,"sneak":1.8,"walk_l":2.6,"walk_r":2.6,"grd":0.0,"walk_b":1.6}; var DB = get_root().get_node("DB"); var fr := 0; var step := int(OS.get_environment("STEP")) if OS.has_environment("STEP") else 1; var hy := 0.0
	for q in A.slice(5):
		var n: String = q.get_slice("*",0); var sec := float(q.get_slice("*",1)) if "*" in q else 1.0; var act: String = ""; var st: String = n
		if not SP.has(n): act = n; st = "grd"
		var hold: bool = act != "" and act in Animx.HOLD; var tt := int(sec*30); lb.text = OS.get_environment("T_"+n.replace("*","")) if OS.has_environment("T_"+n) else n
		for t in tt:
			var hs: float = SP[st]
			for pl in PL:
				pl.fight_t = 5.0 if st in ["grd","walk_l","walk_r","walk_b"] or act != "" else 0.0; pl.ax.go("idle_c" if st == "grd" else st)
				if act != "" and t == 0: pl.ax.play(act,1.0 if hold else sec*.93)
				var it: Dictionary = DB.I.get(A[2],{}); var H: String = pl._carry(it,hs) if act == "" or pl.ax.act_t < .1 and not hold else ""
				if act == "" or not hold and pl.ax.act_t < .1 and t > 3:
					if H != "" and pl.ax.act != H: pl.ax.play(H,1.0)
					elif H == "" and pl.ax.hold: pl.ax.hold = false; pl.ax.act_t = .1
				pl._bear(it,hs,false); pl.ax.tick(1/30.0,hs); pl._slip(1/30.0)
			f.position.z = 0; gr.position = Vector3(0,0,0)
			await process_frame
			if fr%step == 0: RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; get_root().get_texture().get_image().save_jpg(A[0]+"/%04d.jpg" % (fr/step),.93); RenderingServer.render_loop_enabled = false
			fr += 1
	quit()

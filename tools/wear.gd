extends SceneTree
# герои с оружием во всех состояниях. -- out.png пол угол(градусы камеры) состояние:оружие:левая[:t] ...   запуск с --fixed-fps 30
var P := []
func _initialize(): go.call_deferred()
func go():
	await process_frame
	var A = OS.get_cmdline_user_args(); var L = load("res://scripts/lib.gd"); L.textures(); var bk = Image.create(2,2,false,Image.FORMAT_RGBA8); bk.fill(Color(0,0,0,0)); var bt = ImageTexture.create_from_image(bk); for i in 3: RenderingServer.global_shader_parameter_set("spl%d" % i,bt)
	RenderingServer.global_shader_parameter_set("ppos",Vector3(999,0,999)); var root = Node3D.new(); get_root().add_child(root); var env = WorldEnvironment.new(); var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.34,.38,.42); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.8,.86,.95); e.ambient_light_energy = .8; env.environment = e; root.add_child(env)
	var s = DirectionalLight3D.new(); s.rotation_degrees = Vector3(-50,30,0); s.light_energy = 1.6; s.shadow_enabled = true; root.add_child(s); var f = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(200,200); f.mesh = pm; var fm = StandardMaterial3D.new(); fm.albedo_color = Color(.36,.40,.33); f.material_override = fm; root.add_child(f)
	var q = A.slice(3); var cols := 8; var n := 0; var arm := int(OS.get_environment("ARM")) if OS.has_environment("ARM") else 0
	for c in q:
		var k = c.split(":"); var pl = load("res://scripts/player.gd").new(); root.add_child(pl); pl.setup(null,-1,{"name":"","col":Color("c8553d"),"trait":"wood","sex":A[1]}); pl.set_process(false); pl.label.visible = false; pl.set_eq([k[1],k[2]]+(["h_%d" % arm,"b_%d" % arm,"l_%d" % arm] if arm else ["","",""])+[""]); pl.position = Vector3((n%cols)*2.6,0,(n/cols)*3.4); if OS.has_environment('RT'): pl.mdl.rotation.y = deg_to_rad(float(OS.get_environment('RT'))*n)
		n += 1; P.append([pl,k])
	var cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; root.add_child(cam); var W := minf(n,cols)*2.6; var R := ceilf(n/float(cols)); var ptc := deg_to_rad(float(A[2])); cam.size = maxf(W/1.78,R*3.4*sin(ptc)+2.2*cos(ptc)); var ctr = Vector3(W/2-1.3,.9,(R-1)*1.7); var yw := deg_to_rad(float(OS.get_environment("YAW")) if OS.has_environment("YAW") else 0.0); cam.look_at_from_position(ctr+Vector3(sin(yw)*cos(ptc),sin(ptc),cos(yw)*cos(ptc))*40,ctr); cam.current = true
	get_root().size = Vector2i(1600,900); get_root().msaa_3d = Viewport.MSAA_2X; RenderingServer.render_loop_enabled = false
	var SP := {"idle":0.0,"walk":1.6,"jog":3.6,"run":5.2,"sprint":7.4,"sneak":1.8,"walk_b":1.6,"walk_l":2.6,"walk_r":2.6,"fight":0.0}
	var T := int(OS.get_environment("N")) if OS.has_environment("N") else 60
	for t in T:
		for z in P:
			if OS.has_environment('PH') and t < P.find(z)*int(OS.get_environment('PH')): continue
			var pl = z[0]; var st: String = z[1][0]; var act := ""; if "+" in st: act = st.get_slice("+",1); st = st.get_slice("+",0)
			var hs: float = SP.get(st,0.0); pl.fight_t = 5.0 if st == "fight" or act != "" else 0.0; pl.ax.go("idle_c" if st == "fight" else st); var off_: bool = st in ["sit","sitc","sleep","death","death2","death3"]; var it: Dictionary = get_root().get_node("DB").I.get(pl.eqv[0],{}); var H: String = pl._carry(it,hs)
			if act in ["bow_hold","xb_hold","block","block_w"] or act.begins_with("chg_") or act.begins_with("blk_"):
				if pl.ax.act != act: pl.ax.play(act,1.0)
			elif act != "":
				if OS.has_environment("VID"):
					var ls: Array = act.split(","); if t%27 == 3: pl.ax.play(ls[(t/27)%ls.size()],.85); pl.fight_t = 5.0
				elif t == T-1-int(z[1][3] if z[1].size() > 3 else "9"): pl.ax.play(act,.8)
			elif H != "" and not off_ and pl.ax.act != H: pl.ax.play(H,1.0)
			pl._bear(it,hs,off_); pl.ax.tick(1/30.0,hs); pl._slip(1/30.0)
		await process_frame
		if OS.has_environment('VID') and t >= 20: RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; get_root().get_texture().get_image().save_jpg('/tmp/vid/%04d.jpg' % (t-20),.92); RenderingServer.render_loop_enabled = false
	RenderingServer.render_loop_enabled = true
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw; get_root().get_texture().get_image().save_png(A[0]); quit()

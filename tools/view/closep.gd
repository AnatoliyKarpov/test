extends SceneTree
# предметы вблизи: -- out.png w h модель[,модель] "поворот,наклон,расстояние,цель_y;…"
func _initialize(): go.call_deferred()
func go():
	await process_frame
	var L=load("res://scripts/lib.gd"); L.textures(); RenderingServer.global_shader_parameter_set("ppos",Vector3(999,0,999)); RenderingServer.global_shader_parameter_set("gwind",.4)
	RenderingServer.global_shader_parameter_set("ntex", load("res://data/noise.png")); var bk=Image.create(2,2,false,Image.FORMAT_RGBA8); bk.fill(Color(0,0,0,0)); var bt=ImageTexture.create_from_image(bk)
	for i in 3: RenderingServer.global_shader_parameter_set("spl%d"%i,bt)
	var a=OS.get_cmdline_user_args(); var w=int(a[1]); var h=int(a[2]); var root=Node3D.new(); get_root().add_child(root)
	var env=WorldEnvironment.new(); var e=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.42,.50,.58); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.62,.70,.82); e.ambient_light_energy=.55; e.tonemap_mode=Environment.TONE_MAPPER_AGX; e.ssao_enabled=true; env.environment=e; root.add_child(env)
	var s=DirectionalLight3D.new(); s.rotation_degrees=Vector3(-42,32,0); s.light_energy=1.7; s.light_color=Color(1,.94,.84); s.shadow_enabled=true; s.directional_shadow_max_distance=60; root.add_child(s)
	var f=MeshInstance3D.new(); var pm=PlaneMesh.new(); pm.size=Vector2(120,120); f.mesh=pm; var fm=StandardMaterial3D.new(); fm.albedo_color=Color(.12,.15,.07); fm.roughness=1; f.material_override=fm; root.add_child(f)
	var cam=Camera3D.new(); cam.fov=38; root.add_child(cam); get_root().size=Vector2i(w,h); get_root().msaa_3d=Viewport.MSAA_4X; var ims=[]
	for mn in a[3].split(","):
		var o=Node3D.new(); root.add_child(o)
		for q in mn.split("+"): var m=L.inst(q,"*"); o.add_child(m); if q=="fx_fire": m.set_script(load("res://scripts/flick.gd"))
		if OS.has_environment("DARK"): s.light_energy=.12; e.ambient_light_energy=.10; e.background_color=Color(.03,.04,.07); e.glow_enabled=true; var ol=OmniLight3D.new(); ol.light_color=Color("ff9440"); ol.light_energy=3; ol.omni_range=8; ol.position.y=.8; o.add_child(ol)
		for v in a[4].split(";"):
			var q=v.split(","); var y=deg_to_rad(float(q[0])); var p=deg_to_rad(float(q[1])); var c=Vector3(0,float(q[3]),0); cam.position=c+Vector3(sin(y)*cos(p),sin(p),cos(y)*cos(p))*float(q[2]); cam.look_at(c); RenderingServer.global_shader_parameter_set("ppos",cam.position-Vector3(0,.9,0)-cam.basis.z*.3)
			for i in int(OS.get_environment("FR")) if OS.has_environment("FR") else 4: await process_frame
			await RenderingServer.frame_post_draw; ims.append(get_root().get_texture().get_image())
		o.queue_free()
	var n=ims.size(); var co=int(OS.get_environment("COLS")) if OS.has_environment("COLS") else mini(n,3); var out=Image.create(w*co,h*int(ceil(float(n)/co)),false,ims[0].get_format())
	for i in n: out.blit_rect(ims[i],Rect2i(0,0,w,h),Vector2i(i%co*w,i/co*h))
	out.save_png(a[0]); quit()

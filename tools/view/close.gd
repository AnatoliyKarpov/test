extends SceneTree
# -- out.png w h модель "вид;вид;…"  вид = клип%t,поворот,наклон,расстояние,цель_y,цель_z[,окрас]
func _initialize(): go.call_deferred()
func go():
	await process_frame
	var L=load("res://scripts/lib.gd"); L.textures(); RenderingServer.global_shader_parameter_set("ppos",Vector3(999,0,999)); RenderingServer.global_shader_parameter_set("gwind",.4)
	var bk=Image.create(2,2,false,Image.FORMAT_RGBA8); bk.fill(Color(0,0,0,0)); var bt=ImageTexture.create_from_image(bk)
	for i in 3: RenderingServer.global_shader_parameter_set("spl%d"%i,bt)
	var a=OS.get_cmdline_user_args(); var w=int(a[1]); var h=int(a[2]); var root=Node3D.new(); get_root().add_child(root)
	var env=WorldEnvironment.new(); var e=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.30,.36,.42); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.62,.70,.82); e.ambient_light_energy=.55; e.tonemap_mode=Environment.TONE_MAPPER_AGX; e.ssao_enabled=false; env.environment=e; root.add_child(env)
	var s=DirectionalLight3D.new(); s.rotation_degrees=Vector3(-40,32,0); s.light_energy=1.7; s.light_color=Color(1,.94,.84); s.shadow_enabled=true; root.add_child(s)
	var f=MeshInstance3D.new(); var pm=PlaneMesh.new(); pm.size=Vector2(60,60); f.mesh=pm; var fm=StandardMaterial3D.new(); fm.albedo_color=Color(.20,.23,.15); fm.roughness=1; f.material_override=fm; root.add_child(f)
	var cam=Camera3D.new(); cam.fov=30; root.add_child(cam); get_root().size=Vector2i(w,h); get_root().msaa_3d=Viewport.MSAA_4X
	var o=L.actor(a[3]); root.add_child(o); var ap=o.get_meta("ap"); var ims=[]; var pl=o.get_meta("pelt") if o.has_meta("pelt") else null
	for v in a[4].split(";"):
		var q=v.split(","); var an=q[0].get_slice("%",0); var t=float(q[0].get_slice("%",1)); ap.play(an); ap.seek(t*ap.current_animation_length,true); ap.pause()
		var y=deg_to_rad(float(q[1])); var p=deg_to_rad(float(q[2])); var c=Vector3(0,float(q[4]),0)+Vector3(0,0,float(q[5])); var d=float(q[3]); cam.position=c+Vector3(sin(y)*cos(p),sin(p),cos(y)*cos(p))*d; cam.look_at(c)
		if pl: pl.last.clear(); pl.all("recol",0.0); pl.all("lum",1.0); pl.all("lenk",1.0); pl.set_coat(q[6] if q.size()>6 else "wolf"); pl.set_lod(int(q[7]) if q.size()>7 else 0)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw; ims.append(get_root().get_texture().get_image())
	var n=ims.size(); var co=int(OS.get_environment("COLS")) if OS.has_environment("COLS") else mini(n,3); var out=Image.create(w*co,h*int(ceil(float(n)/co)),false,ims[0].get_format())
	for i in n: out.blit_rect(ims[i],Rect2i(0,0,w,h),Vector2i(i%co*w,i/co*h))
	out.save_png(a[0]); quit()

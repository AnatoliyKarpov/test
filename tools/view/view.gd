extends SceneTree
# просмотр: -- out.png anim t zoom pitch модель[:скрытые/показанные части]...
func _initialize(): go.call_deferred()
func go():
	await process_frame
	var L=load("res://scripts/lib.gd"); L.textures(); var bk=Image.create(2,2,false,Image.FORMAT_RGBA8); bk.fill(Color(0,0,0,0)); var bt=ImageTexture.create_from_image(bk); for i in 3: RenderingServer.global_shader_parameter_set("spl%d" % i,bt)
	RenderingServer.global_shader_parameter_set("ppos",Vector3(999,0,999))
	var a=OS.get_cmdline_user_args(); var out=a[0]; var an=a[1]; var t=float(a[2]); var zm=float(a[3]); var pitch=float(a[4]); var ms=a.slice(5)
	var root=Node3D.new(); get_root().add_child(root)
	var env=WorldEnvironment.new(); var e=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.32,.36,.4); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.62,.72,.88); e.ambient_light_energy=.6; e.tonemap_mode=Environment.TONE_MAPPER_FILMIC; e.tonemap_white=1.6; e.glow_enabled=true; e.ssao_enabled=true; env.environment=e; root.add_child(env)
	var s=DirectionalLight3D.new(); s.rotation_degrees=Vector3(-46,38,0); s.light_energy=1.5; s.light_color=Color(1,.95,.86); s.shadow_enabled=true; root.add_child(s)
	var f=MeshInstance3D.new(); var pm=PlaneMesh.new(); pm.size=Vector2(200,200); f.mesh=pm; var fm=StandardMaterial3D.new(); fm.albedo_color=Color(.3,.33,.28); f.material_override=fm; root.add_child(f)
	var x=0.0; var mh=0.0; var n=0; var row=0.0; var cols=int(ceil(sqrt(ms.size()*2.0))); if ms.size()<=6: cols=6
	if OS.has_environment("COLS"): cols=int(OS.get_environment("COLS"))
	var maxd=0.0; var W=0.0
	for q in ms:
		var m=q.get_slice(":",0); var show=q.get_slice(":",1).split(",") if ":" in q else []; var nd
		var anim=an; if "@" in q: anim=q.get_slice("@",1).get_slice(":",0); m=q.get_slice("@",0).get_slice(":",0)
		var tt=t; if "%" in anim: tt=float(anim.get_slice("%",1)); anim=anim.get_slice("%",0)
		var act=FileAccess.file_exists("res://models/"+m+".glb") 
		nd=L.actor(m) if load("res://models/"+m+".glb").instantiate().find_child("AnimationPlayer",true,false) else L.inst(m,"*"); root.add_child(nd); if nd.has_meta("ap"): load("res://scripts/bossanim.gd").add(nd,m); load("res://scripts/mobmo.gd").add(nd,m)
		var bb=AABB(); var first=true
		for mi in ([nd] if nd is MeshInstance3D else nd.find_children("*","MeshInstance3D",true,false)):
			var nm=String(mi.name)
			if m=="player": mi.visible = nm in ["body"] or nm in show or (show.is_empty() and nm in ["hair","tunic"])
			if not mi.visible: continue
			var b=mi.mesh.get_aabb(); bb=b if first else bb.merge(b); first=false
		var hw=max(bb.size.x,bb.size.z if OS.has_environment('ROT') else 0.0)*.5+.12; x+=hw; nd.rotation.y=deg_to_rad(float(OS.get_environment('ROT')) if OS.has_environment('ROT') else 0.0); nd.position=Vector3(x-bb.get_center().x,0,row); x+=hw; mh=max(mh,bb.size.y); maxd=max(maxd,bb.size.z)
		if nd.has_meta("ap"):
			var ap=nd.get_meta("ap"); if ap.has_animation(anim): ap.play(anim); ap.seek(tt*ap.current_animation_length,true); ap.pause()
		n+=1; W=max(W,x)
		if n%cols==0: x=0.0; row+=maxd+(float(OS.get_environment("GAP")) if OS.has_environment("GAP") else .6); maxd=0.0
	var cam=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=max(W/1.7,(row+maxd)*sin(deg_to_rad(pitch))+mh*cos(deg_to_rad(pitch))+.1)*1.04/zm; root.add_child(cam); cam.far=300; var c=Vector3(W/2,mh*.47,row/2); var p=deg_to_rad(pitch); var yw=deg_to_rad(float(OS.get_environment('YAW')) if OS.has_environment('YAW') else 0.0); cam.look_at_from_position(c+Vector3(sin(yw)*cos(p),sin(p),cos(yw)*cos(p))*80,c); cam.current=true
	get_root().size=Vector2i(1400,820); get_root().msaa_3d=Viewport.MSAA_4X
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw; get_root().get_texture().get_image().save_png(out); quit()

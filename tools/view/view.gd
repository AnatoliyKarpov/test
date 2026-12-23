extends SceneTree
# просмотрщик: -- out.png anim t модель...
func _initialize(): go.call_deferred()
func go():
	var a=OS.get_cmdline_user_args(); var out=a[0]; var an=a[1]; var t=float(a[2]); var ms=a.slice(3)
	var root=Node3D.new(); get_root().add_child(root)
	var env=WorldEnvironment.new(); var e=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.5,.55,.6); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.6,.68,.8); e.ambient_light_energy=.7; e.tonemap_mode=Environment.TONE_MAPPER_AGX; e.glow_enabled=true; env.environment=e; root.add_child(env)
	var s=DirectionalLight3D.new(); s.rotation_degrees=Vector3(-50,35,0); s.light_energy=1.6; s.shadow_enabled=true; root.add_child(s)
	var f=MeshInstance3D.new(); var pm=PlaneMesh.new(); pm.size=Vector2(200,200); f.mesh=pm; var fm=StandardMaterial3D.new(); fm.albedo_color=Color(.42,.45,.4); f.material_override=fm; root.add_child(f)
	var vm=ShaderMaterial.new(); vm.shader=load("res://shaders/vc.gdshader"); var gm=StandardMaterial3D.new(); gm.vertex_color_use_as_albedo=true; gm.emission_enabled=true; gm.emission=Color.WHITE; gm.shading_mode=0
	var x=0.0; var mh=0.0; var n=0; var row=0.0; var cols=int(ceil(sqrt(ms.size()*2.0))); var maxd=0.0; var W=0.0
	for m in ms:
		var d=GLTFDocument.new(); var st=GLTFState.new()
		if d.append_from_file(ProjectSettings.globalize_path("res://models/"+m+".glb"),st)!=OK: print("ERR ",m); continue
		var nd=d.generate_scene(st); root.add_child(nd)
		var bb=AABB(); var first=true
		for mi in nd.find_children("*","MeshInstance3D",true,false):
			var b=mi.mesh.get_aabb(); bb=b if first else bb.merge(b); first=false
			for i in mi.mesh.get_surface_count(): mi.set_surface_override_material(i, gm if String(mi.mesh.surface_get_material(i).resource_name)=="glow" else vm)
			if String(mi.name).begins_with("armor") and not String(mi.name).ends_with(a[1].right(1)): mi.visible=false
		x+=bb.size.x*.5+.15; nd.position=Vector3(x-bb.get_center().x,0,row); x+=bb.size.x*.5+.15; mh=max(mh,bb.size.y); maxd=max(maxd,bb.size.z)
		var ap=nd.find_child("AnimationPlayer",true,false)
		if ap and ap.has_animation(an): ap.play(an); ap.seek(t*ap.current_animation_length,true); ap.pause()
		n+=1; W=max(W,x)
		if n%cols==0: x=0.0; row+=maxd+.6; maxd=0.0
	var cam=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=max(W/1.7,(row+maxd)*.7+mh)*1.12; root.add_child(cam); cam.position=Vector3(W/2,50*.62,row/2+50); cam.look_at_from_position(Vector3(W/2,31,row/2+50),Vector3(W/2,mh*.35,row/2)); cam.current=true; cam.far=200
	await process_frame
	get_root().size=Vector2i(1400,820)
	for i in 6: await process_frame
	get_root().get_texture().get_image().save_png(out); quit()

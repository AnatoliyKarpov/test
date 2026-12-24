class_name Trail extends MeshInstance3D
# след оружия: лента по точкам лезвия
var p
var pts: Array = []
var t0 := 0.0
var t1 := 0.0
var t := 99.0
var col := Color.WHITE
var im := ImmediateMesh.new()
var mt := StandardMaterial3D.new()
func _ready() -> void:
	mesh = im; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.vertex_color_use_as_albedo = true; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
func start(a: float, b: float, c: Color) -> void: t = 0.0; t0 = a; t1 = b; col = c; pts.clear()
func _process(d: float) -> void:
	t += d
	for q in pts: q[2] -= d
	while pts.size() and pts[0][2] <= 0: pts.pop_front()
	if t > t0 and t < t1 and is_instance_valid(p) and p.hand.has("hand.R"):
		for c in p.hand["hand.R"].get_children():
			if String(c.name).begins_with("r") and c is MeshInstance3D: var b: AABB = c.mesh.get_aabb(); var h := b.end.y; pts.append([c.global_transform*Vector3(0,h*.45,0), c.global_transform*Vector3(0,h*.98,0), .16])
	im.clear_surfaces()
	if pts.size() < 3: return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mt)
	for i in pts.size()-1:
		for s in 3:
			var A := _cr(i, s/3.0); var B := _cr(i, (s+1)/3.0)
			for q in [A[0],A[1],B[1],A[0],B[1],B[0]]: im.surface_set_color(q[1]); im.surface_add_vertex(q[0])
	im.surface_end()
func _cr(i: int, k: float) -> Array:
	var a: Array = pts[maxi(0,i-1)]; var b: Array = pts[i]; var c: Array = pts[i+1]; var e: Array = pts[mini(pts.size()-1,i+2)]; var al := lerpf(b[2],c[2],k)/.16
	return [[b[0].cubic_interpolate(c[0],a[0],e[0],k),Color(col,.0)],[b[1].cubic_interpolate(c[1],a[1],e[1],k),Color(col,al*al*.5)]]

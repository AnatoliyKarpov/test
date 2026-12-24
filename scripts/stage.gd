class_name Stage extends TextureRect
# Витрина для героя: рисует в точках экрана с запасом 1.5×, а не в условных 1600×900, поэтому края гладкие на любом мониторе
var sv := SubViewport.new()
func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE; stretch_mode = TextureRect.STRETCH_SCALE; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sv.own_world_3d = true; sv.transparent_bg = true; sv.msaa_3d = Viewport.MSAA_8X; sv.size = Vector2i(600,900); add_child(sv); texture = sv.get_texture()
	var cm := CanvasItemMaterial.new(); cm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; material = cm # без тёмной каймы
func _ready() -> void: resized.connect(fit); get_viewport().size_changed.connect(fit); fit.call_deferred()
func fit() -> void:
	if size.x < 4 or size.y < 4: return
	var k := get_viewport().get_screen_transform().get_scale().y*1.5; var s := size*k; s *= minf(1.0,2600.0/maxf(s.x,s.y)); var q := Vector2i(maxi(8,int(s.x)),maxi(8,int(s.y)))
	if q != sv.size: sv.size = q
func on(v: bool) -> void: visible = v; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if v else SubViewport.UPDATE_DISABLED

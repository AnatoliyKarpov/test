class_name Slot extends Control
var s = null
var icon_id := ""
var sel := false
var dim := false
var key := ""
var cb: Callable
var tip: Callable
var hov := false
func _init(sz := 56) -> void: custom_minimum_size = Vector2(sz,sz); mouse_entered.connect(func(): hov = true; queue_redraw()); mouse_exited.connect(func(): hov = false; queue_redraw())
func put(v) -> void: s = v; queue_redraw()
func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index in [1,2] and cb.is_valid(): cb.call(e.button_index, e.shift_pressed); accept_event()
func _get_tooltip(_p) -> String: return "x" if (s or icon_id != "") and tip.is_valid() else ""
func _make_custom_tooltip(_t) -> Object: return tip.call(s.id if s else icon_id, s)
func _draw() -> void:
	var r := Rect2(Vector2.ZERO,size); var eq: bool = s and s.get("e",false); draw_style_box(Th.box(Color(.12,.115,.11,.92) if not hov else Color(.22,.19,.15,.95), Th.GOLD if (sel or eq or hov) else Color(.3,.27,.23), 4, 0, 2 if sel or eq else 1), r)
	var id: String = s.id if s else icon_id
	if id != "":
		var t := Lib.icon(id); if t: draw_texture_rect(t, r.grow(-size.x*.07), false, Color(1,1,1,.3) if dim else Color.WHITE)
		if s and s.n > 1: var q := str(int(s.n)); draw_string_outline(Th.body, Vector2(0,size.y-5), q, HORIZONTAL_ALIGNMENT_RIGHT, size.x-5, 16, 5, Color(0,0,0,.9)); draw_string(Th.body, Vector2(0,size.y-5), q, HORIZONTAL_ALIGNMENT_RIGHT, size.x-5, 16, Th.TXT)
		if s and s.get("q",1) > 1: for i in s.q-1: draw_circle(Vector2(8+i*8, size.y-8), 2.6, Th.GOLD)
	if key != "": draw_string(Th.body, Vector2(5,15), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Th.DIM)

class_name Slot extends Control
var s = null
var icon_id := ""
var sel := false
var dim := false
var ghost := false       # предмет сейчас в руке
var key := ""
var kind := ""
var idx := -1
var hint := ""           # силуэт пустого слота
var cb: Callable
var tip: Callable
var hov := false
var hv := 0.0
var pop := 0.0
var cd := 0.0
var ok := 0              # 1 можно положить, -1 нельзя
static var over: Slot = null
static var busy := false  # вещь в руке: подсказки не мешают
func _init(sz := 56) -> void:
	custom_minimum_size = Vector2(sz,sz); mouse_entered.connect(func(): hov = true; over = self; queue_redraw(); if s or icon_id != "": Snd.play("ui_click",null,-22,.04)); mouse_exited.connect(_out)
func _out() -> void:
	hov = false; queue_redraw()
	if over == self: over = null
func _exit_tree() -> void: if over == self: over = null
func put(v) -> void:
	var a: String = s.id if s else ""; var b: String = v.id if v else ""
	if b != "" and (a != b or v.n > get_meta("n",0)) and has_meta("n"): pop = 1.0
	s = v; set_meta("n", v.n if v else 0); queue_redraw()
func _process(d: float) -> void:
	var t := 1.0 if hov else 0.0
	if hv != t or pop > 0: hv = move_toward(hv,t,d*9); pop = move_toward(pop,0,d*5); queue_redraw()
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and cb.is_valid() and e.button_index in [1,2,3]: cb.call(self, e); accept_event()
const HN := {"ah":"Шлем","ab":"Броня","al":"Штаны и обувь","t":"Оберег","r":"Оружие или инструмент","l":"Щит, факел или фонарь"}
func _get_tooltip(_p) -> String: # пустая ячейка сумки молчит, пустая ячейка снаряжения называет своё место
	if busy or ghost: return ""
	return "x" if (s or icon_id != "") and tip.is_valid() else HN.get(get_meta("sl",""),"") if has_meta("sl") else ""
func _make_custom_tooltip(t) -> Object:
	if s or icon_id != "": return tip.call(s.id if s else icon_id, s)
	return Th.lab(HN.get(get_meta("sl",""),"Пусто") if t == "x" else t,16,Th.DIM)
func _draw() -> void:
	var r := Rect2(Vector2.ZERO,size); var eq: bool = s and s.get("e",false); var W := size.x
	draw_style_box(Th.box(Color(.10,.098,.095,.94).lerp(Color(.24,.205,.155,.97),hv), Th.GOLD if (sel or eq) else (Color(.3,.27,.23).lerp(Th.GOLD,hv) if ok == 0 else (Th.GRN if ok > 0 else Th.RED)), 5, 0, 2 if sel or eq or ok != 0 else 1), r)
	var id: String = s.id if s else icon_id
	if id == "" and hint != "": var h := Lib.icon(hint); if h: draw_texture_rect(h, r.grow(-W*.16), false, Color(.4,.38,.35,.28))
	if id != "":
		var q: int = s.get("q",1) if s else 1; if q > 1: draw_style_box(Th.box(Color([Color.WHITE,Color("7fae5a"),Color("5a9ac8"),Color("b083d8")][q-1],.16),Color.TRANSPARENT,4,0), r.grow(-3))
		var t := Lib.icon(id); var g := -W*.07+W*.05*hv+sin(pop*PI)*W*.10; if t: draw_texture_rect(t, r.grow(g), false, Color(1,1,1,.28) if dim or ghost else Color.WHITE)
		if ghost: return
		if s and s.n > 1: var n := str(int(s.n)); draw_string_outline(Th.body, Vector2(0,W-5), n, HORIZONTAL_ALIGNMENT_RIGHT, W-5, 16, 5, Color(0,0,0,.9)); draw_string(Th.body, Vector2(0,W-5), n, HORIZONTAL_ALIGNMENT_RIGHT, W-5, 16, Th.TXT)
		if q > 1: for i in q-1: draw_circle(Vector2(W-8-i*8, 9), 2.6, Th.GOLD)
		if s:
			var m := DB.mdur(s)
			if m > 0:
				var v := float(DB.dur(s))/m
				if v < .999: draw_rect(Rect2(6,W-7,W-12,3),Color(0,0,0,.75)); draw_rect(Rect2(6,W-7,(W-12)*v,3),Color("c8463a").lerp(Color("8fbf6a"),clampf(v*1.3,0,1)))
				if v <= 0: draw_line(Vector2(8,8),Vector2(W-8,W-8),Color(Th.RED,.85),2.5,true); draw_line(Vector2(W-8,8),Vector2(8,W-8),Color(Th.RED,.85),2.5,true)
		if s and DB.I[id].has("per"): # сколько зарядов осталось: видно прямо на ячейке
			var pr: int = DB.I[id].per; var ch: int = s.get("ch",0); for i in pr: draw_rect(Rect2(6+i*(W-12)/pr,W-13,(W-12)/pr-1.0,4),Color("6ff0e0") if i < ch else Color(0,0,0,.6))
		if cd > 0: draw_rect(Rect2(3,3+(W-6)*(1-cd),W-6,(W-6)*cd),Color(0,0,0,.6))
	if key != "": draw_string_outline(Th.body, Vector2(5,15), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0,0,0,.7)); draw_string(Th.body, Vector2(5,15), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Th.DIM)

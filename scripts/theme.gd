class_name Th
static var head: FontVariation
static var body: FontVariation
const INK := Color("0f1113"); const PAN := Color(.066,.072,.078,.93); const LINE := Color("4a4238"); const GOLD := Color("e2b265"); const TXT := Color("e9e2d2"); const DIM := Color("9d968a"); const RED := Color("d8574a"); const GRN := Color("8fbf6a"); const BLU := Color("8fd0e8")
static func fnt(a: String, b: String) -> FontVariation:
	var f := FontVariation.new(); f.base_font = load("res://fonts/"+a); f.fallbacks = [load("res://fonts/"+b), ThemeDB.fallback_font]; return f
static func box(c: Color, line := Color.TRANSPARENT, r := 5, m := 10, w := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.border_color = line; s.set_border_width_all(w if line.a > 0 else 0); s.set_corner_radius_all(r); s.set_content_margin_all(m); return s
static func make() -> Theme:
	head = fnt("philosopher-cyrillic-700-normal.woff2","philosopher-latin-700-normal.woff2"); body = fnt("fira-sans-condensed-cyrillic-400-normal.woff2","fira-sans-condensed-latin-400-normal.woff2")
	var t := Theme.new(); t.default_font = body; t.default_font_size = 18
	for k in ["Label","Button","LineEdit","OptionButton","CheckBox"]: t.set_color("font_color",k,TXT)
	t.set_stylebox("panel","PanelContainer",box(PAN,LINE,7,18)); t.set_stylebox("panel","Panel",box(PAN,LINE,7,18))
	for k in ["Button","OptionButton"]:
		t.set_stylebox("normal",k,box(Color(.15,.145,.135,.95),LINE,4,9)); t.set_stylebox("hover",k,box(Color(.23,.2,.16,.98),GOLD,4,9)); t.set_stylebox("pressed",k,box(Color(.33,.25,.15,1),GOLD,4,9)); t.set_stylebox("disabled",k,box(Color(.1,.1,.1,.7),Color(.2,.19,.18),4,9)); t.set_stylebox("focus",k,box(Color.TRANSPARENT,Color.TRANSPARENT)); t.set_color("font_disabled_color",k,Color(.45,.43,.4)); t.set_color("font_hover_color",k,Color("fff3d8"))
	t.set_stylebox("normal","LineEdit",box(Color(.05,.05,.055,.95),LINE,4,9)); t.set_stylebox("focus","LineEdit",box(Color.TRANSPARENT,GOLD,4,9))
	t.set_stylebox("scroll","VScrollBar",box(Color(0,0,0,.25),Color.TRANSPARENT,4,3)); t.set_stylebox("grabber","VScrollBar",box(Color(.4,.36,.3,.8),Color.TRANSPARENT,4,3)); t.set_stylebox("grabber_highlight","VScrollBar",box(GOLD,Color.TRANSPARENT,4,3)); t.set_stylebox("grabber_pressed","VScrollBar",box(GOLD,Color.TRANSPARENT,4,3))
	t.set_stylebox("panel","TooltipPanel",box(Color(.05,.05,.055,.97),GOLD,4,10)); return t
static func lab(s: String, sz := 18, c := TXT, h := false) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", c)
	if h: l.add_theme_font_override("font", head)
	return l
static func btn(s: String, f: Callable, sz := 18) -> Button:
	var b := Button.new(); b.text = s; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", sz); b.pressed.connect(func(): Snd.play("ui_click",null,-4); f.call()); return b

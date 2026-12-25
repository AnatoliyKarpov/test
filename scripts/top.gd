class_name TopWin extends CanvasLayer
# Окно поверх всего (настройки графики). Пока открыто, забирает клавиши себе: Escape закрывает сначала его, потом то, что под ним
static var all: Array = []
func _init() -> void: layer = 40; process_mode = Node.PROCESS_MODE_ALWAYS
func _enter_tree() -> void: all.append(self)
func _exit_tree() -> void: all.erase(self)
static func open() -> bool: return not all.is_empty()
func shut() -> void:
	if is_queued_for_deletion(): return
	all.erase(self); Snd.play("ui_close",null,-6); queue_free()
func _input(e: InputEvent) -> void:
	if not e is InputEventKey or all.is_empty() or all.back() != self: return
	if e.pressed and not e.echo and e.physical_keycode == KEY_ESCAPE: shut()
	if e.pressed: get_viewport().set_input_as_handled()

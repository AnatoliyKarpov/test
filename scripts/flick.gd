extends Node3D
# дрожание огня и ламп
var b := 0.0
var o := randf()*9
func _process(_d: float) -> void:
	var t := Time.get_ticks_msec()/1000.0+o; var o2: Object = self
	if o2 is Light3D:
		if b == 0.0: b = o2.light_energy
		o2.light_energy = b*(.86+.1*sin(t*11.3)+.08*sin(t*23.7+1.3)+(-.6 if sin(t*.7)*sin(t*1.9) > .93 else 0.0))
	else: scale = Vector3(1+.08*sin(t*9), 1+.14*sin(t*12.3)+.10*sin(t*7.1+1.7), 1+.08*cos(t*10)); rotation.y = sin(t*3)*.3

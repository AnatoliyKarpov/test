extends Node
# Сеть: хост решает, клиенты просят. Один канал сообщений + частые позиции.
const PORT := 27474
var game = null
var up := ""
var ip_ext := ""
var pname := "Гость"
var pcol := Color("c8553d")
var trait_ := "wood"
var sex := "m"          # m он, f она
signal joined(data)
signal failed(why)
func _ready() -> void:
	multiplayer.peer_disconnected.connect(func(id): if game: game.on_leave(id))
	multiplayer.connected_to_server.connect(func(): c2h.rpc_id(1, "hello", [pname, pcol, trait_, DB.VER, sex]))
	multiplayer.connection_failed.connect(func(): failed.emit("Не удалось подключиться. Проверь адрес и порт 27474 (UDP)."))
	multiplayer.server_disconnected.connect(func(): if game: game.host_lost() else: failed.emit("Хост закрыл соединение."))
func is_host() -> bool: return multiplayer.multiplayer_peer == null or multiplayer.is_server()
func host(port := PORT) -> int:
	var p := ENetMultiplayerPeer.new(); var e := p.create_server(port, 7)
	if e == OK: multiplayer.multiplayer_peer = p; var t := Thread.new(); t.start(_upnp.bind(port)); _t = t
	return e
var _t: Thread
func _upnp(port: int) -> void:
	var u := UPNP.new(); var r := ""
	if u.discover(1500, 2, "InternetGatewayDevice") == OK and u.get_gateway() and u.get_gateway().is_valid_gateway():
		if u.add_port_mapping(port, port, "Tish", "UDP", 0) == OK: r = u.query_external_address()
	_up_done.call_deferred(r)
func _up_done(r: String) -> void:
	if _t: _t.wait_to_finish(); _t = null
	ip_ext = r; up = "ok" if r != "" else "fail"
func join(addr: String) -> int:
	var port := PORT
	if addr.count(":") == 1: port = int(addr.get_slice(":", 1)); addr = addr.get_slice(":", 0)
	var p := ENetMultiplayerPeer.new(); var e := p.create_client(addr, port)
	if e == OK: multiplayer.multiplayer_peer = p
	return e
func close() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer: multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new(); game = null
func _exit_tree() -> void:
	if _t: _t.wait_to_finish()
@rpc("any_peer","call_remote","reliable") func c2h(m: String, a: Array) -> void:
	if game and multiplayer.is_server(): game.on_host(m, a, multiplayer.get_remote_sender_id())
@rpc("authority","call_remote","reliable") func h2c(m: String, a: Array) -> void:
	if m == "welcome": joined.emit(a)
	elif game: game.on_client(m, a)
@rpc("any_peer","call_remote","unreliable_ordered",1) func ps(a: Array) -> void:
	if game: game.on_pstate(multiplayer.get_remote_sender_id(), a)
@rpc("authority","call_remote","unreliable_ordered",2) func ms(b: PackedFloat32Array) -> void:
	if game: game.on_mobs(b)
func ask(m: String, a := []) -> void:
	if is_host(): game.on_host(m, a, 1)
	else: c2h.rpc_id(1, m, a)
func all(m: String, a := []) -> void:
	if multiplayer.get_peers().size(): h2c.rpc(m, a)
	if game: game.on_client(m, a)
func to(id: int, m: String, a := []) -> void:
	if id == 1: game.on_client(m, a)
	elif id in multiplayer.get_peers(): h2c.rpc_id(id, m, a)

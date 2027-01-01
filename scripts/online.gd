class_name Online
extends Node
## The line to the other player, through the relay in server/. One of them
## makes a room and the other joins it with the code.

signal room_opened(code: String)
signal partner_joined
signal partner_left
signal failed(why: String)
signal told(kind: String, data: Variant)

const SERVER := "wss://two-tired-relay.fly.dev"
## Raise it whenever the messages change, so old and new games don't mix.
const VERSION := 4
const CODE_LENGTH := 5
const PATIENCE := 15.0
const WHY := {
	"no_room": "No room with that code. Check it with the other player.",
	"full": "Somebody is already playing in that room.",
	"version": "You two have different versions of the game. Get the latest on both sides.",
	"slow_down": "Too many wrong codes. Wait a minute and try again.",
	"busy": "The server is full right now. Try again in a bit.",
	"idle": "The room closed because nobody joined.",
	"server": "Can't reach the server. Check your connection and try again.",
	"left": "The other player closed the room.",
}

var hosting := false
var code := ""
## Whether the other player is in the room.
var together := false

var _socket: WebSocketPeer
var _hello := {}
var _waited := 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func host() -> void:
	hosting = true
	_open({"t": "host", "v": VERSION})


func join(p_code: String) -> void:
	hosting = false
	_open({"t": "join", "code": p_code, "v": VERSION})


func leave() -> void:
	if _socket:
		_socket.close()
		# The goodbye only goes out on a poll.
		_socket.poll()
	_socket = null
	together = false
	code = ""


func open() -> bool:
	return _socket != null


func tell(kind: String, data: Variant = null) -> void:
	if together and _socket and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send(var_to_bytes([kind, data]))


func _open(hello: Dictionary) -> void:
	leave()
	_hello = hello
	_waited = 0.0
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1 << 18
	_socket.outbound_buffer_size = 1 << 18
	if _socket.connect_to_url(_server()) != OK:
		_fail("server")


## `-- --server=ws://127.0.0.1:8080` plays through a relay of your own.
func _server() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--server="):
			return arg.trim_prefix("--server=")
	return SERVER


func _process(delta: float) -> void:
	if not _socket:
		return
	_socket.poll()
	var state := _socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN and _hello:
		_socket.send_text(JSON.stringify(_hello))
		_hello = {}
	# Any message can make somebody hang up or dial again.
	var line := _socket
	while line == _socket and line.get_available_packet_count() > 0:
		var packet := line.get_packet()
		if line.was_string_packet():
			_heard_relay(JSON.parse_string(packet.get_string_from_utf8()))
		else:
			var message: Variant = bytes_to_var(packet)
			if message is Array and message.size() == 2 and message[0] is String:
				told.emit(message[0], message[1])
	if line != _socket:
		return
	if state == WebSocketPeer.STATE_CLOSED:
		_fail("server")
	elif not together and not code:
		_waited += delta
		if _waited > PATIENCE:
			_fail("server")


func _heard_relay(message: Variant) -> void:
	if not message is Dictionary:
		return
	match message.get("t"):
		"room":
			code = str(message.code)
			room_opened.emit(code)
		"joined":
			together = true
			partner_joined.emit()
		"left":
			together = false
			if hosting:
				partner_left.emit()
			else:
				_fail("left")
		"error":
			_fail(str(message.why))


func _fail(why: String) -> void:
	leave()
	failed.emit(WHY.get(why, WHY.server))

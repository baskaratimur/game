extends Node

signal packet(data: Dictionary)
signal status(text: String)
signal lost
var socket := WebSocketPeer.new()
var id := ""
var hz := 20.0
var origin := "http://127.0.0.1:3000"
var invite := ""
var active := false
var connecting := false
var started := 0

func _ready() -> void:
	if OS.has_feature("web"):
		origin = JavaScriptBridge.eval("window.location.origin",true)
		invite = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('room') || ''",true)
	elif OS.has_environment("TLL_ORIGIN"):
		origin = OS.get_environment("TLL_ORIGIN").trim_suffix("/")
	open()

func open() -> void:
	if active or connecting:
		return
	socket = WebSocketPeer.new()
	# The web client always follows the page scheme, host and port.
	var url := origin.replace("https://","wss://").replace("http://","ws://")+"/ws"
	started = Time.get_ticks_msec()
	status.emit("Menghubungkan ke server…")
	connecting = socket.connect_to_url(url)==OK
	if not connecting:
		status.emit("Server tidak tersedia. Coba Reconnect.")

func send(msg: Dictionary) -> void:
	if active:
		socket.send_text(JSON.stringify(msg))

func _process(_dt: float) -> void:
	if not connecting and not active:
		return
	socket.poll()
	var state := socket.get_ready_state()
	if state==WebSocketPeer.STATE_CLOSED or (connecting and Time.get_ticks_msec()-started>60000):
		active = false
		connecting = false
		socket.close()
		lost.emit()
		status.emit("Koneksi terputus. Pilih Reconnect.")
		return
	while socket.get_available_packet_count()>0:
		var data = JSON.parse_string(socket.get_packet().get_string_from_utf8())
		if not data is Dictionary:
			continue
		if data.type=="hello":
			id = data.id
			hz = data.hz
			connecting = false
			active = true
			status.emit("Online   •   %d Hz"%hz)
		else:
			packet.emit(data)

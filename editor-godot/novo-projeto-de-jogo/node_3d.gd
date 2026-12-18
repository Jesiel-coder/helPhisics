extends Node3D

var socket := WebSocketPeer.new()
var conectado := false

func _ready() -> void:
	var erro = socket.connect_to_url("ws://localhost:8080")
	if erro != OK: 
		print("[Godot] falha ao conectar ao servidor.")

func _process(_delta: float) -> void:
	socket.poll()
	var estado = socket.get_ready_state()
	
	if estado == WebSocketPeer.STATE_OPEN:
		if not conectado:
			conectado = true 
			print("[Godot] Conectado ao servidorhelPhisics!")

# Lê as mensagens enviadas pelo Node.js (como o catálogo de @tags)
		while socket.get_available_packet_count() > 0:
			var texto = socket.get_packet().get_string_from_utf8()
			print("[Godot] Recebeu do servidor: ", texto)

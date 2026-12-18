@tool
extends EditorPlugin

const GizmoFisicaScript = preload("res://addons/helPhisics/gizmo_fisica.gd")

var gizmo_plugin: EditorNode3DGizmoPlugin
var socket := WebSocketPeer.new()
var conectado := false
var catalogo_tags: Array = []

# Controle de visibilidade por pasta
var pastas_visiveis: Dictionary = {}
var painel_pastas: VBoxContainer

func _enter_tree() -> void:
	gizmo_plugin = GizmoFisicaScript.new(self)
	add_node_3d_gizmo_plugin(gizmo_plugin)

	# Cria a aba lateral na direita do editor
	painel_pastas = VBoxContainer.new()
	painel_pastas.name = "helPhisics"
	add_control_to_dock(DOCK_SLOT_RIGHT_UL, painel_pastas)

	socket.connect_to_url("ws://localhost:8080")
	print("[helPhisics Plugin] Iniciado. Conectando ao servidor...")

func _exit_tree() -> void:
	if painel_pastas:
		remove_control_from_docks(painel_pastas)
		painel_pastas.free()
	remove_node_3d_gizmo_plugin(gizmo_plugin)
	socket.close()

func _process(_delta: float) -> void:
	socket.poll()
	var estado := socket.get_ready_state()

	if estado == WebSocketPeer.STATE_OPEN:
		if not conectado:
			conectado = true
			print("[helPhisics Plugin] Conectado ao servidorhelPhisics!")

		while socket.get_available_packet_count() > 0:
			var texto := socket.get_packet().get_string_from_utf8()
			var json = JSON.parse_string(texto)

			if typeof(json) == TYPE_DICTIONARY:
				var tipo: String = json.get("tipo", "")

				if tipo == "CATALOGO_TAGS":
					catalogo_tags = json.get("dados", [])
					_atualizar_painel_pastas()
					if catalogo_tags.size() > 0:
						gizmo_plugin.tag_ativa = catalogo_tags[0]
						_atualizar_gizmos_cena()

				elif tipo == "ALTERNAR_PASTA":
					var pasta: String = json.get("pasta", "Geral")
					var visivel: bool = json.get("visivel", true)
					pastas_visiveis[pasta] = visivel
					_atualizar_gizmos_cena()

				elif tipo == "ATUALIZAR_PARAMETRO":
					var tag_nome: String = json.get("tag", "")
					var novo_val: float = json.get("valor", 0.0)
					for t in catalogo_tags:
						if t.get("tag") == tag_nome:
							t["valorAtual"] = novo_val
					if gizmo_plugin.tag_ativa.get("tag") == tag_nome:
						gizmo_plugin.tag_ativa["valorAtual"] = novo_val
					_atualizar_gizmos_cena()

func _atualizar_painel_pastas() -> void:
	for filho in painel_pastas.get_children():
		filho.queue_free()

	var titulo := Label.new()
	titulo.text = "Pastas de Gizmos"
	painel_pastas.add_child(titulo)

	var pastas_unicas: Array = []
	for tag in catalogo_tags:
		var pasta: String = tag.get("pasta", "Geral")
		if not pastas_unicas.has(pasta):
			pastas_unicas.append(pasta)
			if not pastas_visiveis.has(pasta):
				pastas_visiveis[pasta] = true

			var cb := CheckBox.new()
			cb.text = pasta
			cb.button_pressed = pastas_visiveis[pasta]
			cb.toggled.connect(func(ativo: bool):
				pastas_visiveis[pasta] = ativo
				_atualizar_gizmos_cena()
			)
			painel_pastas.add_child(cb)

func _atualizar_gizmos_cena() -> void:
	var raiz := get_editor_interface().get_edited_scene_root()
	if raiz:
		_propagar_update_gizmos(raiz)

func _propagar_update_gizmos(no: Node) -> void:
	if no is Node3D:
		no.update_gizmos()
	for filho in no.get_children():
		_propagar_update_gizmos(filho)

func enviar_atualizacao(tag: String, parametro: String, valor: float) -> void:
	if conectado and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		var pacote := {
			"tipo": "ATUALIZAR_PARAMETRO",
			"tag": tag,
			"parametro": parametro,
			"valor": valor
		}
		socket.send_text(JSON.stringify(pacote))

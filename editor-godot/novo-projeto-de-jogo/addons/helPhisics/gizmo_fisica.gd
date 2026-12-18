@tool
extends EditorNode3DGizmoPlugin

var plugin_principal: EditorPlugin
var tag_ativa: Dictionary = {}

func _init(plugin: EditorPlugin) -> void:
	plugin_principal = plugin
	create_material("linha_tag", Color("#FF0000"))
	create_handle_material("alca_tag")

func _get_gizmo_name() -> String:
	return "helPhisicsGizmo"

func _has_gizmo(for_node_3d: Node3D) -> bool:
	var tem_tag := for_node_3d.has_meta("helPhisics_tag")
	print("[Gizmo] _has_gizmo chamado em: ", for_node_3d.name, " -> ", tem_tag)
	return tem_tag

func _redraw(gizmo: EditorNode3DGizmo) -> void:
	gizmo.clear()
	if tag_ativa.is_empty():
		return

	# Checa se a pasta está visível ANTES de desenhar qualquer coisa
	var pasta: String = tag_ativa.get("pasta", "Geral")
	if not plugin_principal.pastas_visiveis.get(pasta, true):
		return

	var cor := Color(tag_ativa.get("cor", "#FF0000"))
	var mat_linha := get_material("linha_tag", gizmo)
	mat_linha.albedo_color = cor

	var valor: float = tag_ativa.get("valorAtual", 25.0)
	var altura: float = clamp(abs(valor) * 0.1, 0.5, 5.0)
	var direcao := -1.0 if valor < 0.0 else 1.0

	var offset := Vector3(0.4, 0.0, 0.0)
	var ponta := Vector3(0.4, altura * direcao, 0.0)

	var linhas := PackedVector3Array([offset, ponta])
	gizmo.add_lines(linhas, mat_linha, false)

	var alcas := PackedVector3Array([ponta])
	gizmo.add_handles(alcas, get_material("alca_tag", gizmo), [])


func _get_handle_name(_gizmo: EditorNode3DGizmo, _handle_id: int, _secondary: bool) -> String:
	return tag_ativa.get("parametro", "valor")

func _get_handle_value(_gizmo: EditorNode3DGizmo, _handle_id: int, _secondary: bool) -> Variant:
	return tag_ativa.get("valorAtual", 0.0)

func _set_handle(gizmo: EditorNode3DGizmo, _handle_id: int, _secondary: bool, camera: Camera3D, screen_pos: Vector2) -> void:
	if tag_ativa.is_empty():
		return

	var no := gizmo.get_node_3d()
	var origem := no.global_position
	var ray_from := camera.project_ray_origin(screen_pos)
	var ray_dir := camera.project_ray_normal(screen_pos)

	# Cria um plano vertical voltado para a câmera passando pela origem do nó
	var cam_dir := -camera.global_transform.basis.z
	cam_dir.y = 0.0
	if cam_dir.length_squared() < 0.001:
		cam_dir = Vector3.FORWARD
	var plano_vertical := Plane(cam_dir.normalized(), origem)
	var intersecao = plano_vertical.intersects_ray(ray_from, ray_dir)
	if intersecao == null:
		return

	var delta_y: float = intersecao.y - origem.y
	var min_val: float = tag_ativa.get("min", 0.0)
	var max_val: float = tag_ativa.get("max", 50.0)
	var novo_valor: float = snapped(clamp(delta_y * 10.0, min_val, max_val), 0.1)

# 1. Atualiza o valor no dicionário tag_ativa
	tag_ativa["valorAtual"] = novo_valor

	# 2. Força o Godot a redesenhar o gizmo na mesma hora
	_redraw(gizmo)

	# 3. Se você tiver a referência pro plugin/websocket aqui, manda pro servidor:
	# (troque "plugin" pelo nome real da variável no topo do seu script, se existir)
	if has_signal("parametro_alterado"):
		emit_signal("parametro_alterado", tag_ativa.get("tag", ""), tag_ativa.get("parametro", ""), novo_valor)
	
	tag_ativa["valorAtual"] = novo_valor
	no.update_gizmos()
	plugin_principal.enviar_atualizacao(tag_ativa["tag"], tag_ativa["parametro"], novo_valor)

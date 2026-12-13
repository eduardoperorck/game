class_name CartaoArma
extends Panel
## Um cartão de arma no HUD: o desenho da arma (o modelo 3D, num visor pequeno),
## o nome e a tecla. A arma da mão fica grande e com borda dourada; a das costas, menor e apagada.

const OURO := Color(0.88, 0.69, 0.29)
const CINZA := Color(0.45, 0.43, 0.5)

var ativo := false
var _visor: SubViewport
var _giro: Node3D
var _camera: Camera3D
var _nome: Label
var _tecla: Label
var _dica: Label
var _estilo: StyleBoxFlat
var _tempo := 0.0


func _init(e_ativo: bool, tamanho: Vector2) -> void:
	ativo = e_ativo
	custom_minimum_size = tamanho
	size = tamanho
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_estilo = StyleBoxFlat.new()
	_estilo.bg_color = Color(0.05, 0.05, 0.07, 0.78)
	_estilo.border_color = OURO if ativo else CINZA
	_estilo.set_border_width_all(3 if ativo else 2)
	_estilo.set_corner_radius_all(6)
	add_theme_stylebox_override(&"panel", _estilo)
	var caixa_visor := SubViewportContainer.new()
	caixa_visor.stretch = true
	caixa_visor.position = Vector2(6, 6)
	caixa_visor.size = Vector2(tamanho.x - 12, tamanho.y - 34)
	caixa_visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(caixa_visor)
	_visor = SubViewport.new()
	_visor.own_world_3d = true
	_visor.transparent_bg = true
	_visor.size = Vector2i(caixa_visor.size)
	_visor.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	caixa_visor.add_child(_visor)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.position = Vector3(0, 0, 5)
	_visor.add_child(_camera)
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.7, 0.5, 0)
	_visor.add_child(luz)
	_giro = Node3D.new()
	_visor.add_child(_giro)
	_tecla = _rotulo(Vector2(8, 4), 18 if ativo else 15, OURO if ativo else Color(0.85, 0.84, 0.8))
	_nome = _rotulo(Vector2(0, tamanho.y - 28), 15 if ativo else 12, Color(0.9, 0.88, 0.84))
	_nome.size.x = tamanho.x
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica = _rotulo(Vector2(0, -20), 12, Color(0.75, 0.74, 0.7))
	_dica.size.x = tamanho.x
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _rotulo(onde: Vector2, fonte: int, cor: Color) -> Label:
	var l := Label.new()
	l.position = onde
	l.add_theme_font_size_override(&"font_size", fonte)
	l.add_theme_color_override(&"font_color", cor)
	l.add_theme_color_override(&"font_outline_color", Color(0.03, 0.03, 0.05))
	l.add_theme_constant_override(&"outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Mostra a arma (ou o espaço vazio) com a tecla e a dica embaixo.
func mostrar(a: Arma, tecla: String, dica: String) -> void:
	for filho in _giro.get_children():
		filho.queue_free()
	_tecla.text = tecla
	_dica.text = dica
	modulate = Color(1, 1, 1, 1) if ativo else Color(1, 1, 1, 0.8)
	if a == null:
		_nome.text = "vazio" if not ativo else "mãos vazias"
		return
	_nome.text = a.nome
	var modelo := ModeloHQ.da_arma(a)
	var caixa := ModeloHQ.caixa(modelo)
	var base := ModeloHQ.deitar(caixa.size, Vector3(1, 0.45, 0).normalized(), Vector3.BACK)
	modelo.transform = Transform3D(base, -(base * caixa.get_center()))
	_giro.add_child(modelo)
	var maior := maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z))
	_camera.size = maior * 1.05
	_giro.scale = Vector3.ONE
	if ativo:
		_giro.scale = Vector3.ONE * 0.4
		create_tween().tween_property(_giro, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_tempo += delta
	if ativo:
		_giro.rotation.y = sin(_tempo * 1.3) * 0.35

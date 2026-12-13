class_name Rastro3D
extends MeshInstance3D
## Uma fita que segue um nó e some atrás dele (flecha, escudo, lanterna).
## Fica solta na cena: quando o alvo some, a fita termina de sumir sozinha.

var alvo: Node3D
var largura := 0.2
## Segundos que cada ponto da fita dura.
var vida := 0.25
var cor := Color(0.95, 0.93, 0.88, 0.85)
## Afina para a ponta (true) ou fica larga até o fim.
var afina := true

var _pontos: Array = []  # [posição, idade]
var _malha := ImmediateMesh.new()


static func seguir(no: Node3D, cor_: Color, largura_: float, vida_: float) -> Rastro3D:
	var r := Rastro3D.new()
	r.alvo = no
	r.cor = cor_
	r.largura = largura_
	r.vida = vida_
	# Fica ao lado de quem segue: quando ele some, a fita continua.
	no.get_parent().add_child(r)
	return r


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _malha
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m


func soltar() -> void:
	alvo = null


func _process(delta: float) -> void:
	for p in _pontos:
		p[1] += delta
	while not _pontos.is_empty() and _pontos[0][1] > vida:
		_pontos.pop_front()
	if alvo and is_instance_valid(alvo) and alvo.is_inside_tree():
		var aqui := alvo.global_position
		if _pontos.is_empty() or (_pontos[-1][0] as Vector3).distance_to(aqui) > 0.04:
			_pontos.append([aqui, 0.0])
	elif _pontos.is_empty():
		queue_free()
		return
	_desenhar()


func _desenhar() -> void:
	_malha.clear_surfaces()
	if _pontos.size() < 2:
		return
	var camera := get_viewport().get_camera_3d()
	var olho := camera.global_position if camera else Vector3(0, 10, 10)
	_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _pontos.size()
	for i in n:
		var p: Vector3 = _pontos[i][0]
		var antes: Vector3 = _pontos[maxi(i - 1, 0)][0]
		var depois: Vector3 = _pontos[mini(i + 1, n - 1)][0]
		var rumo := depois - antes
		var lado := rumo.cross(olho - p)
		lado = lado.normalized() if lado.length() > 0.0001 else Vector3.UP
		var frescor := 1.0 - clampf(float(_pontos[i][1]) / vida, 0.0, 1.0)
		var meia := largura * 0.5 * (frescor if afina else 1.0)
		var c := cor
		c.a = cor.a * frescor
		_malha.surface_set_color(c)
		_malha.surface_add_vertex(p + lado * meia)
		_malha.surface_set_color(c)
		_malha.surface_add_vertex(p - lado * meia)
	_malha.surface_end()

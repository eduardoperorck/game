class_name TiroHabilidade
extends Node3D
## Um tiro de habilidade (flecha, adaga): voa reto ou segue um alvo,
## e chama `ao_acertar(alvo)` em quem tocar.

var rumo := Vector3.FORWARD
var velocidade := 26.0
var alcance := 22.0
## Se tiver, o tiro curva até ele (a flecha marcada).
var seguir: Node3D
var raio := 0.9
var atravessa := false
var cor := Color(0.93, 0.91, 0.87)
var ao_acertar: Callable
var _percorrido := 0.0
var _acertados: Array[Node3D] = []


func _ready() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor
	var haste := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.05, 0.05, 0.9)
	haste.mesh = caixa
	haste.material_override = m
	add_child(haste)
	var ponta := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.09
	cone.height = 0.22
	ponta.mesh = cone
	ponta.material_override = m
	ponta.rotation.x = -PI / 2
	ponta.position = Vector3(0, 0, -0.55)
	add_child(ponta)
	var r := Rastro3D.seguir(self, Color(cor, 0.6), 0.18, 0.18)
	tree_exiting.connect(r.soltar)


func _physics_process(delta: float) -> void:
	if is_instance_valid(seguir) and seguir.is_inside_tree():
		var para := (seguir.global_position + Vector3.UP * 0.9 - global_position).normalized()
		rumo = rumo.lerp(para, minf(1.0, 9.0 * delta)).normalized()
	var passo := velocidade * delta
	global_position += rumo * passo
	_percorrido += passo
	if rumo.length() > 0.01:
		look_at(global_position + rumo, Vector3.UP if absf(rumo.y) < 0.99 else Vector3.RIGHT)
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or alvo in _acertados or not alvo.is_inside_tree():
			continue
		if global_position.distance_to(alvo.global_position + Vector3.UP * 0.9) <= raio:
			_acertados.append(alvo)
			if ao_acertar.is_valid():
				ao_acertar.call(alvo)
			if not atravessa:
				queue_free()
				return
	if _percorrido >= alcance:
		queue_free()

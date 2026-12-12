class_name Projetil
extends Node3D
## Um tiro de arma de longe (o grampo do grampeador). Segue o trilho da sala,
## se houver, e acerta a primeira coisa atingível no caminho. O acerto conta
## como o golpe que o soltou: combo, hábito e relíquias valem igual.

## Quem atirou (o protagonista).
var dono: Protagonista
## O golpe que soltou o tiro: golpe_1, cima, baixo...
var tipo: StringName = &"golpe_1"
## 1 para a frente no caminho, -1 para trás.
var direcao := 1.0
var alcance := 9.0
var velocidade := 18.0
var cor := Color(0.79, 0.78, 0.75)

var _percorrido := 0.0
var _s := 0.0
var _faixa := 0
var _altura := 0.0
var _subida := 0.0


func comecar(origem: Vector3) -> void:
	_altura = origem.y
	match tipo:
		&"cima": _subida = 0.8
		&"baixo": _subida = -0.8
	if dono.trilho:
		_s = dono.s
		_faixa = dono.faixa
	global_position = origem
	var malha := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.5, 0.1, 0.1)
	malha.mesh = caixa
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha.material_override = material
	add_child(malha)
	_virar()


func _physics_process(delta: float) -> void:
	var passo := velocidade * delta
	_percorrido += passo
	var horizontal := passo * sqrt(1.0 - _subida * _subida)
	_altura += passo * _subida
	if dono and is_instance_valid(dono) and dono.trilho:
		_s += horizontal * direcao
		var ponto := dono.trilho.ponto(_s, _faixa)
		global_position = Vector3(ponto.x, _altura, ponto.z)
	else:
		global_position += Vector3(horizontal * direcao, passo * _subida, 0.0)
	_virar()
	if _procurar():
		queue_free()
	elif _percorrido >= alcance or _altura < -1.0:
		queue_free()


func _virar() -> void:
	var frente := Vector3(direcao, 0, 0)
	if dono and is_instance_valid(dono) and dono.trilho:
		frente = dono.trilho.tangente(_s) * direcao
	frente.y = _subida
	if frente.length() > 0.01:
		look_at(global_position + frente, Vector3.UP if absf(_subida) < 0.99 else Vector3.BACK)
		rotate_object_local(Vector3.UP, PI / 2)


## Acerta o primeiro alvo perto do grampo (no corpo ou nos pés).
func _procurar() -> bool:
	if dono == null or not is_instance_valid(dono):
		return false
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or not alvo.is_inside_tree():
			continue
		var pe := alvo.global_position
		var perto := global_position.distance_to(pe) < 0.7 \
			or global_position.distance_to(pe + Vector3.UP * 0.9) < 0.8
		if perto:
			dono.acertar_de_longe(alvo, tipo)
			return true
	return false

class_name Projetil
extends Node3D
## Um tiro de arma de longe (o grampo do grampeador). Segue o trilho da sala,
## se houver, e acerta a primeira coisa atingível no caminho. O acerto conta
## como o golpe que o soltou: combo, hábito e relíquias valem igual.

## Quem atirou (o protagonista ou o herói 3D). Precisa ter acertar_de_longe().
var dono: Node3D
## No 3D: a direção do voo. Com ela, o tiro voa reto e ignora o trilho.
var rumo := Vector3.ZERO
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
var _trilho: Trilho
## O escudo: quantos pulos ainda dá, e se volta para a mão no fim.
var ricocheteia := 0
var volta := false
var malha: Mesh
var voltando := false
var _acertados: Array[Node3D] = []
var _peca: MeshInstance3D


func comecar(origem: Vector3) -> void:
	_altura = origem.y
	match tipo:
		&"cima": _subida = 0.8
		&"baixo": _subida = -0.8
	if rumo == Vector3.ZERO:
		_trilho = dono.get(&"trilho") as Trilho
	if _trilho:
		_s = dono.get(&"s")
		_faixa = dono.get(&"faixa")
	global_position = origem
	var peca := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(0.8, 0.05, 0.05) if rumo != Vector3.ZERO else Vector3(0.5, 0.1, 0.1)
	peca.mesh = malha if malha else caixa
	_peca = peca
	var malha := peca
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha.material_override = material
	add_child(malha)
	_virar()


func _physics_process(delta: float) -> void:
	var passo := velocidade * delta
	_percorrido += passo
	if rumo != Vector3.ZERO:
		if voltando:
			_voltar(passo)
			return
		global_position += rumo.normalized() * passo
		_virar()
		if _peca and malha:
			_peca.rotate_object_local(Vector3.UP, delta * 25.0)
		var acertou := _procurar()
		if acertou and _ricochetear():
			return
		if acertou or _percorrido >= alcance or global_position.y < -1.0 or _bateu(passo):
			if volta:
				voltando = true
			else:
				queue_free()
		return
	var horizontal := passo * sqrt(1.0 - _subida * _subida)
	_altura += passo * _subida
	if _trilho:
		_s += horizontal * direcao
		var ponto := _trilho.ponto(_s, _faixa)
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
	if rumo != Vector3.ZERO:
		frente = rumo
	elif _trilho:
		frente = _trilho.tangente(_s) * direcao
	if rumo == Vector3.ZERO:
		frente.y = _subida
	if frente.length() > 0.01:
		var cima := Vector3.UP if absf(frente.normalized().y) < 0.99 else Vector3.BACK
		look_at(global_position + frente, cima)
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
		if alvo in _acertados:
			continue
		var perto := global_position.distance_to(pe) < 0.7 \
			or global_position.distance_to(pe + Vector3.UP * 0.9) < 0.8
		if perto:
			_acertados.append(alvo)
			dono.call(&"acertar_de_longe", alvo, tipo)
			return true
	return false


## O escudo pula para o inimigo mais perto que ainda não levou.
func _ricochetear() -> bool:
	if ricocheteia <= 0:
		return false
	var melhor: Node3D = null
	var menor := 8.0
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or alvo in _acertados or not alvo.is_inside_tree():
			continue
		var d := global_position.distance_to(alvo.global_position + Vector3.UP)
		if d < menor:
			menor = d
			melhor = alvo
	if melhor == null:
		return false
	ricocheteia -= 1
	rumo = (melhor.global_position + Vector3.UP - global_position).normalized()
	_percorrido = 0.0
	alcance = menor + 2.0
	return true


## Volta para a mão de quem jogou, acertando de novo quem estiver no caminho.
func _voltar(passo: float) -> void:
	if dono == null or not is_instance_valid(dono):
		queue_free()
		return
	var mao := dono.global_position + Vector3.UP * 1.2
	var para := mao - global_position
	if para.length() < 0.8:
		queue_free()
		return
	rumo = para.normalized()
	global_position += rumo * minf(passo * 1.2, para.length())
	if _peca:
		_peca.rotate_object_local(Vector3.UP, passo * 2.0)


## No 3D a flecha para na parede.
func _bateu(passo: float) -> bool:
	var consulta := PhysicsRayQueryParameters3D.create(
		global_position - rumo.normalized() * passo, global_position, 1)
	return not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()

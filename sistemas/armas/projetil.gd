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
var _peca: Node3D
## A cara do tiro no 3D: flecha, lanterna, escudo ("" é o grampo do sandbox).
var estilo: StringName = &""
## O modelo do tiro (a lanterna, o escudo), se a arma tiver.
var modelo: PackedScene
var _rastro: Rastro3D
var _corrente: MeshInstance3D
var _luz: OmniLight3D
var _tempo := 0.0


func comecar(origem: Vector3) -> void:
	add_to_group(&"projetil")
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
	if rumo != Vector3.ZERO and estilo != &"":
		_montar_3d()
		_virar()
		return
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
		_animar(delta)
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
			if estilo != &"" and is_inside_tree():
				Efeitos3D.impacto(get_parent(), estilo, global_position, rumo, cor)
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
	_virar()
	_animar(passo / maxf(velocidade, 0.1))


## No 3D a flecha para na parede.
func _bateu(passo: float) -> bool:
	var consulta := PhysicsRayQueryParameters3D.create(
		global_position - rumo.normalized() * passo, global_position, 1)
	return not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


# ---------- A cara do tiro no 3D ----------

func _montar_3d() -> void:
	match estilo:
		&"flecha":
			_peca = _flecha()
			add_child(_peca)
			_rastro = Rastro3D.seguir(self, Color(cor.lerp(Efeitos3D.OSSO, 0.6), 0.8), 0.09, 0.2)
		&"lanterna":
			_peca = ModeloHQ.pintado(modelo) if modelo else _caixa(Vector3(0.25, 0.32, 0.25), Efeitos3D.AMBAR)
			add_child(_peca)
			_luz = OmniLight3D.new()
			_luz.light_color = Efeitos3D.AMBAR
			_luz.omni_range = 4.0
			_luz.light_energy = 1.5
			add_child(_luz)
			_rastro = Rastro3D.seguir(self, Color(Efeitos3D.AMBAR, 0.55), 0.22, 0.18)
			_corrente = MeshInstance3D.new()
			_corrente.mesh = ImmediateMesh.new()
			_corrente.top_level = true
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.vertex_color_use_as_albedo = true
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			_corrente.material_override = m
			add_child(_corrente)
		&"escudo":
			if modelo:
				_peca = ModeloHQ.pintado(modelo)
				# O escudo voa deitado: o modelo aponta +X, a face fica para cima.
				_peca.rotation.z = PI / 2
			else:
				var disco := MeshInstance3D.new()
				disco.mesh = malha if malha else CylinderMesh.new()
				_peca = disco
			var giro := Node3D.new()
			giro.add_child(_peca)
			_peca = giro
			add_child(_peca)
			_rastro = Rastro3D.seguir(self, Color(cor.lerp(Efeitos3D.OSSO, 0.5), 0.6), 0.55, 0.16)
			_rastro.afina = false
		_:
			_peca = _caixa(Vector3(0.6, 0.05, 0.05), cor)
			add_child(_peca)


func _animar(delta: float) -> void:
	_tempo += delta
	if _peca == null:
		return
	match estilo:
		&"flecha":
			_peca.rotate_object_local(Vector3.RIGHT, delta * 18.0)
		&"lanterna":
			_peca.rotation = Vector3(sin(_tempo * 14.0) * 0.5, 0, cos(_tempo * 11.0) * 0.4)
			if _luz:
				_luz.light_energy = 1.2 + sin(_tempo * 37.0) * 0.3 + randf() * 0.3
			_desenhar_corrente()
		&"escudo":
			_peca.rotate_object_local(Vector3.UP, delta * 22.0)


## A corrente esticada da mão até a lanterna, em elos claros e escuros.
func _desenhar_corrente() -> void:
	if _corrente == null or dono == null or not is_instance_valid(dono):
		return
	var mao: Vector3 = dono.call(&"ponto_da_mao") if dono.has_method(&"ponto_da_mao") else dono.global_position + Vector3.UP * 1.3
	var fim := global_position
	var m := _corrente.mesh as ImmediateMesh
	m.clear_surfaces()
	var camera := get_viewport().get_camera_3d()
	var olho := camera.global_position if camera else fim + Vector3(0, 5, 5)
	var comprimento := mao.distance_to(fim)
	var elos := clampi(int(comprimento / 0.14), 2, 120)
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in elos:
		var a := mao.lerp(fim, float(i) / elos)
		var b := mao.lerp(fim, float(i + 1) / elos)
		# A corrente ondula um pouco, como se balançasse.
		var onda := sin(_tempo * 20.0 + i * 0.5) * 0.04 * sin(PI * float(i) / elos)
		a.y += onda
		b.y += onda
		var lado := (b - a).cross(olho - a).normalized() * (0.035 if i % 2 else 0.05)
		var c := Color(0.32, 0.3, 0.36) if i % 2 else Color(0.62, 0.58, 0.52)
		for v in [a - lado, a + lado, b + lado, a - lado, b + lado, b - lado]:
			m.surface_set_color(c)
			m.surface_add_vertex(v)
	m.surface_end()


const FLECHA_A10 := "res://dados/armas_rpg/modelos/flecha.glb"


func _flecha() -> Node3D:
	# A10: a flecha modelada (aponta +X, como a de código).
	if ResourceLoader.exists(FLECHA_A10):
		return ModeloHQ.pintado(load(FLECHA_A10), 1.5)
	var raiz := Node3D.new()
	var haste := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.015
	cil.bottom_radius = 0.015
	cil.height = 0.8
	cil.radial_segments = 6
	haste.mesh = cil
	haste.rotation.z = PI / 2
	haste.material_override = ModeloHQ.material(Color(0.42, 0.33, 0.25), true, 1.5)
	raiz.add_child(haste)
	var ponta := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.05
	cone.height = 0.16
	cone.radial_segments = 4
	ponta.mesh = cone
	ponta.rotation.z = -PI / 2
	ponta.position.x = 0.46
	ponta.material_override = ModeloHQ.material(cor.lerp(Efeitos3D.OSSO, 0.4), true, 1.5)
	raiz.add_child(ponta)
	for lado in [0.0, PI / 2]:
		var pena := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.18, 0.08)
		pena.mesh = q
		pena.position.x = -0.32
		pena.rotation.x = lado
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(0.62, 0.25, 0.3)
		pena.material_override = m
		raiz.add_child(pena)
	return raiz


func _caixa(tamanho: Vector3, c: Color) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	no.mesh = caixa
	no.material_override = ModeloHQ.material(c, true, 1.5)
	return no


func _exit_tree() -> void:
	if _rastro and is_instance_valid(_rastro):
		_rastro.soltar()

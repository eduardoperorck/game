class_name Combatente
extends CharacterBody3D
## Um inimigo simples para o 3D: vê o herói, vai atrás, para perto e avisa
## (ergue a arma, "!" em cima e a área do golpe pintada no chão), e então bate.
## Depois do golpe fica parado um instante: a hora de punir.
##
## Sem "ia" vira boneco de treino: fica parado e só apanha.
## O visual é provisório (formas simples), até a arte chegar.

signal golpeado(vida: int)
signal golpeou
signal caiu

enum Estado { PARADO, PERSEGUIR, AVISO, RECUPERAR, ATORDOADO }

## Quantos podem atacar ao mesmo tempo; os outros esperam rodeando.
const ATACANTES_DE_UMA_VEZ := 2
const DISTANCIA_DE_ESPERA := 4.0

@export var ia := true
@export var imortal := false
@export var vida_maxima := 5
@export var dano := 1
@export var velocidade := 3.6
@export var alcance_visao := 16.0
@export var alcance_ataque := 1.9
## Largura do golpe dele, em graus.
@export var abertura_ataque := 100.0
@export var tempo_aviso := 0.65
@export var tempo_recuperar := 0.9
@export var tempo_atordoado := 0.35
@export var cor := Color(0.46, 0.27, 0.27)
## O modelo 3D (A12: o Corretor). Sem modelo, vira o boneco de cápsula (o de treino).
@export var modelo: PackedScene = preload("res://inimigos/modelos/corretor.glb")

const AVISO_FOLHA := "res://visual/efeitos/a12/aviso"
const APAGAR_FOLHA := "res://visual/efeitos/a12/apagar"
const LACOS := [&"parado", &"andar", &"rodear_d", &"rodear_e", &"atordoado", &"no_ar"]

var estado := Estado.PARADO
var vida := 5
var olhar := Vector3.FORWARD

var _gravidade: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8) * 2.0
var _timer := 0.0
## No alto depois de lançado: cai devagar, para dar tempo do combo no ar.
var _timer_pairar := 0.0
var _lancado := false
var _lado_de_rodear := 1.0 if randf() < 0.5 else -1.0
var _empurrado := Vector3.ZERO
var _materiais: Array[ShaderMaterial] = []
var _visual: Node3D
var _braco: Node3D
var _aviso: Label3D
## Estrelas girando em volta da cabeça enquanto está atordoado (preso).
var _estrelas: Node3D
var _anim: AnimationPlayer
var _corpo_3d: Node3D
var _anim_travada := 0.0
var _rodeando := 0.0
var _area: MeshInstance3D
## Efeitos das magias: lento (Névoa), esquecido (perde o herói), preso (Correntes).
var _timer_lento := 0.0
var _fator_lento := 1.0
var _timer_esquecido := 0.0
var _timer_preso := 0.0


func _ready() -> void:
	add_to_group(&"atingivel")
	collision_layer = 4
	collision_mask = 1 | 4
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	axis_lock_angular_z = true
	vida = vida_maxima
	var forma := CollisionShape3D.new()
	var capsula := CapsuleShape3D.new()
	capsula.radius = 0.42
	capsula.height = 1.8
	forma.shape = capsula
	forma.position.y = 0.9
	add_child(forma)
	_montar_visual()
	_montar_estrelas()


func _montar_estrelas() -> void:
	_estrelas = Node3D.new()
	_estrelas.position = Vector3(0, 2.3, 0)
	_estrelas.visible = false
	add_child(_estrelas)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.93, 0.91, 0.87)
	var borda := StandardMaterial3D.new()
	borda.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	borda.albedo_color = Color(0.02, 0.02, 0.03)
	borda.cull_mode = BaseMaterial3D.CULL_FRONT
	borda.grow = true
	borda.grow_amount = 0.025
	m.next_pass = borda
	for i in 3:
		var a := TAU * i / 3.0
		var estrela := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.14, 0.14, 0.14)
		estrela.mesh = caixa
		estrela.material_override = m
		estrela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		estrela.position = Vector3(cos(a), 0, sin(a)) * 0.38
		estrela.rotation = Vector3(PI / 4, 0, PI / 4)
		_estrelas.add_child(estrela)


func atordoado() -> bool:
	return _timer_preso > 0.0


func _montar_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	if modelo:
		_montar_modelo()
	else:
		_montar_capsula()
	_aviso = Label3D.new()
	_aviso.text = "!"
	_aviso.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_aviso.font_size = 120
	_aviso.outline_size = 20
	_aviso.modulate = Color(0.9, 0.3, 0.25)
	_aviso.outline_modulate = Color(0.05, 0.05, 0.07)
	_aviso.position = Vector3(0, 2.6, 0)
	_aviso.visible = false
	add_child(_aviso)
	_area = MeshInstance3D.new()
	_area.mesh = _leque(alcance_ataque + 0.4, deg_to_rad(abertura_ataque))
	var vermelho := StandardMaterial3D.new()
	vermelho.albedo_color = Color(0.9, 0.25, 0.2, 0.35)
	vermelho.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vermelho.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vermelho.cull_mode = BaseMaterial3D.CULL_DISABLED
	_area.material_override = vermelho
	_area.position.y = 0.05
	_area.visible = false
	_visual.add_child(_area)


## A12: o Corretor pintado, virado para -Z (o modelo olha para +X).
func _montar_modelo() -> void:
	_corpo_3d = ModeloHQ.pintado(modelo)
	_corpo_3d.rotation.y = PI / 2
	_visual.add_child(_corpo_3d)
	_anim = _corpo_3d.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim:
		for nome in LACOS:
			if _anim.has_animation(nome):
				_anim.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
		_anim.play(&"parado")
	# O "braço" da cápsula continua existindo (o código do golpe mexe nele), mas sem nada.
	_braco = Node3D.new()
	_visual.add_child(_braco)


func _montar_capsula() -> void:
	var corpo := _peca(CapsuleMesh.new(), cor, Vector3(0, 0.85, 0))
	(corpo.mesh as CapsuleMesh).radius = 0.4
	(corpo.mesh as CapsuleMesh).height = 1.45
	var cabeca := _peca(SphereMesh.new(), cor.lightened(0.15), Vector3(0, 1.8, 0))
	(cabeca.mesh as SphereMesh).radius = 0.26
	(cabeca.mesh as SphereMesh).height = 0.52
	# Olhos claros: mostram para onde ele olha.
	var olhos := _peca(BoxMesh.new(), Color(0.95, 0.93, 0.88), Vector3(0, 1.84, -0.22))
	(olhos.mesh as BoxMesh).size = Vector3(0.3, 0.06, 0.06)
	_braco = Node3D.new()
	_braco.position = Vector3(0.45, 1.3, 0)
	_visual.add_child(_braco)
	var arma := _peca(BoxMesh.new(), Color(0.3, 0.3, 0.34), Vector3(0, -0.1, -0.55), _braco)
	(arma.mesh as BoxMesh).size = Vector3(0.1, 0.1, 1.1)


func _peca(malha: Mesh, c: Color, onde: Vector3, pai: Node3D = null) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.position = onde
	var m := ModeloHQ.material(c).duplicate() as ShaderMaterial
	m.next_pass = m.next_pass.duplicate() if m.next_pass else null
	_materiais.append(m)
	no.material_override = m
	(pai if pai else _visual).add_child(no)
	return no


## Um leque no chão (XZ), apontando para -Z.
static func _leque(raio: float, abertura: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var partes := maxi(int(abertura / 0.15), 3)
	for i in partes:
		var a0 := -abertura * 0.5 + abertura * i / partes
		var a1 := -abertura * 0.5 + abertura * (i + 1) / partes
		st.add_vertex(Vector3.ZERO)
		st.add_vertex(Vector3(sin(a0), 0, -cos(a0)) * raio)
		st.add_vertex(Vector3(sin(a1), 0, -cos(a1)) * raio)
	return st.commit()


func _physics_process(delta: float) -> void:
	_timer_pairar -= delta
	if not is_on_floor():
		# Lançado: sobe normal; no topo fica pairando um instante.
		if _lancado and velocity.y <= 0.0:
			_lancado = false
			_timer_pairar = 0.8
		var g := _gravidade
		if _timer_pairar > 0.0 and velocity.y <= 0.0:
			g *= 0.12
			velocity.y = maxf(velocity.y, -1.2)
		velocity.y -= g * delta
	else:
		_lancado = false
		_timer_pairar = 0.0
	_empurrado = _empurrado.move_toward(Vector3.ZERO, 30.0 * delta)
	var andar := Vector3.ZERO
	_timer_lento -= delta
	_timer_esquecido -= delta
	_timer_preso -= delta
	var ritmo := _fator_lento if _timer_lento > 0.0 else 1.0
	_timer -= delta * ritmo
	var heroi := _heroi()
	_animar(delta)
	if _estrelas:
		_estrelas.visible = _timer_preso > 0.0 and vida > 0
		if _estrelas.visible:
			_estrelas.rotation.y += delta * 7.0
	if _timer_preso > 0.0:
		# Preso: não anda nem bate; o golpe que estava subindo se desfaz.
		if estado == Estado.AVISO:
			_cancelar_aviso()
		_empurrado = Vector3.ZERO
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	if ia:
		match estado:
			Estado.PARADO:
				if heroi and _distancia(heroi) < alcance_visao:
					estado = Estado.PERSEGUIR
			Estado.PERSEGUIR:
				if heroi == null or _distancia(heroi) > alcance_visao * 1.3:
					estado = Estado.PARADO
				else:
					_virar_para(heroi.global_position, delta, 8.0)
					var vez := _minha_vez()
					var para := heroi.global_position - global_position
					para.y = 0.0
					if vez and _distancia(heroi) <= alcance_ataque and is_on_floor():
						_comecar_aviso()
					elif not vez and _distancia(heroi) < DISTANCIA_DE_ESPERA:
						_rodeando = 0.2
						# Sem a vez: rodeia o herói, longe do golpe, esperando.
						var lado := para.normalized().cross(Vector3.UP) * _lado_de_rodear
						var recuo := -para.normalized() * clampf(DISTANCIA_DE_ESPERA - 0.5 - _distancia(heroi), 0.0, 1.0)
						andar = (lado * 0.5 + recuo) * velocidade * 0.6
					else:
						# Vira primeiro, anda depois: de costas ele não avança.
						andar = olhar * velocidade * clampf(olhar.dot(para.normalized()), 0.0, 1.0)
			Estado.AVISO:
				# O braço sobe devagar: o tempo de sair da área vermelha ou dar dash.
				_braco.rotation.x = lerpf(0.0, 1.6, 1.0 - clampf(_timer / tempo_aviso, 0.0, 1.0))
				if _timer <= 0.0:
					_bater(heroi)
			Estado.RECUPERAR, Estado.ATORDOADO:
				if _timer <= 0.0 and is_on_floor():
					estado = Estado.PERSEGUIR
	andar *= ritmo
	velocity.x = andar.x + _empurrado.x
	velocity.z = andar.z + _empurrado.z
	move_and_slide()
	if global_position.y < -20.0:
		_cair()


func _comecar_aviso() -> void:
	estado = Estado.AVISO
	_timer = tempo_aviso
	_area.visible = true
	if _anim:
		# A12: o sinal desenhado acima do carimbo, no tempo do aviso.
		_tocar(&"aviso", tempo_aviso, _anim.get_animation(&"aviso").length / tempo_aviso)
		FolhaEfeito.tocar(self, AVISO_FOLHA, global_position + Vector3.UP * 2.55, 1.1, FolhaEfeito.FRENTE,
			Vector3.FORWARD, false, false, 0.5, FolhaEfeito.quadros(AVISO_FOLHA) / tempo_aviso)
	else:
		_aviso.visible = true


func _bater(heroi: Node3D) -> void:
	_aviso.visible = false
	_area.visible = false
	estado = Estado.RECUPERAR
	_timer = tempo_recuperar
	_tocar(&"golpe", 0.33)
	var t := create_tween()
	t.tween_property(_braco, "rotation:x", -0.9, 0.06)
	t.tween_property(_braco, "rotation:x", 0.0, 0.4)
	golpeou.emit()
	if heroi and _no_golpe(heroi.global_position):
		heroi.call(&"tomar_dano", dano, global_position)


## Pode atacar agora? Só os mais perto do herói, até ATACANTES_DE_UMA_VEZ.
func _minha_vez() -> bool:
	var heroi := _heroi()
	if heroi == null:
		return false
	var minha := _distancia(heroi)
	var mais_perto := 0
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var outro := no as Combatente
		if outro == null or outro == self or not outro.ia or outro.vida <= 0:
			continue
		if outro.estado == Estado.AVISO or outro.estado == Estado.RECUPERAR:
			mais_perto += 1
		elif outro.estado == Estado.PERSEGUIR and outro._distancia(heroi) < minha:
			mais_perto += 1
	return mais_perto < ATACANTES_DE_UMA_VEZ


## O ponto está dentro do leque do golpe dele?
func _no_golpe(ponto: Vector3) -> bool:
	var d := ponto - global_position
	if absf(d.y) > 1.6:
		return false
	d.y = 0.0
	if d.length() > alcance_ataque + 0.5:
		return false
	return d.length() < 0.6 or rad_to_deg(olhar.angle_to(d)) <= abertura_ataque * 0.5


# ---------- Levar golpe ----------

func receber_golpe(quanto: int, origem: Variant = null) -> void:
	if vida <= 0:
		return
	if not imortal:
		vida = maxi(vida - quanto, 0)
	golpeado.emit(vida)
	_piscar_branco()
	if vida == 0:
		_cair()
		return
	# No ar, cada golpe segura ele lá em cima (dá para emendar golpes no alto).
	if not is_on_floor() and not _lancado:
		velocity.y = maxf(velocity.y, 1.0)
		_timer_pairar = 0.6
	# Durante o aviso ele aguenta firme: o golpe dele sai mesmo assim.
	if ia and estado != Estado.AVISO:
		estado = Estado.ATORDOADO
		_timer = tempo_atordoado
	if origem is Vector3:
		var lado: Vector3 = global_position - origem
		lado.y = 0.0
		if lado.length() > 0.1:
			_visual.rotation.x = 0.0
			var t := create_tween()
			t.tween_property(_visual, "position", lado.normalized() * 0.15, 0.04)
			t.tween_property(_visual, "position", Vector3.ZERO, 0.15)


func empurrar(forca: Vector3) -> void:
	if vida > 0:
		_empurrado = forca if estado != Estado.AVISO else forca * 0.3


## O golpe para cima joga ele no ar, e ele perde o golpe que estava avisando.
func lancar(forca: float) -> void:
	if vida <= 0:
		return
	velocity.y = forca
	_lancado = true
	_aviso.visible = false
	_area.visible = false
	_braco.rotation.x = 0.0
	if ia:
		estado = Estado.ATORDOADO
		_timer = maxf(_timer, 0.9)


## O final do combo no ar: joga ele de volta no chão.
func derrubar() -> void:
	if vida <= 0:
		return
	_lancado = false
	_timer_pairar = 0.0
	velocity.y = -18.0
	if ia:
		estado = Estado.ATORDOADO
		_timer = maxf(_timer, 0.7)


func _cair() -> void:
	set_physics_process(false)
	remove_from_group(&"atingivel")
	var papel := CPUParticles3D.new()
	papel.one_shot = true
	papel.explosiveness = 1.0
	papel.amount = 40
	papel.lifetime = 1.2
	papel.direction = Vector3.UP
	papel.spread = 70.0
	papel.initial_velocity_min = 3.0
	papel.initial_velocity_max = 6.0
	papel.gravity = Vector3(0, -6, 0)
	papel.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	papel.emission_box_extents = Vector3(0.4, 0.8, 0.4)
	var folha := QuadMesh.new()
	folha.size = Vector2(0.16, 0.2)
	var branco := StandardMaterial3D.new()
	branco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	branco.albedo_color = Color(0.98, 0.96, 0.9)
	branco.cull_mode = BaseMaterial3D.CULL_DISABLED
	folha.material = branco
	papel.mesh = folha
	get_parent().add_child(papel)
	papel.global_position = global_position + Vector3(0, 0.9, 0)
	papel.emitting = true
	papel.finished.connect(papel.queue_free)
	if _corpo_3d:
		# A12: o funcionário é apagado (a folha desenhada) no lugar onde caiu.
		FolhaEfeito.tocar(get_parent(), APAGAR_FOLHA, global_position + Vector3.UP * 1.0, 2.4)
	caiu.emit()
	queue_free()


# ---------- Animação (A12) ----------

func _tocar(nome: StringName, segurar: float, velocidade_anim := 1.0) -> void:
	if _anim == null or not _anim.has_animation(nome):
		return
	_anim.play(nome, 0.05, velocidade_anim)
	_anim.seek(0.0, true)
	_anim_travada = segurar


func _animar(delta: float) -> void:
	_rodeando -= delta
	if _anim == null:
		return
	_anim_travada -= delta
	var nome: StringName
	if _timer_preso > 0.0:
		nome = &"atordoado"
	elif not is_on_floor():
		nome = &"lancado" if velocity.y > 0.5 else &"no_ar"
	elif _anim_travada > 0.0:
		return
	elif estado == Estado.RECUPERAR:
		nome = &"recuperar"
	else:
		var plano := Vector2(velocity.x, velocity.z)
		if plano.length() < 0.4:
			nome = &"parado"
		elif _rodeando > 0.0:
			var lado := Vector3(plano.x, 0, plano.y).dot(olhar.cross(Vector3.UP))
			nome = &"rodear_d" if lado > 0.0 else &"rodear_e"
		else:
			nome = &"andar"
	if _anim.current_animation != nome:
		_anim.play(nome, 0.12)
		_anim.speed_scale = _fator_lento if _timer_lento > 0.0 else 1.0


# ---------- Ajudas ----------

## A Névoa: anda e ergue o golpe mais devagar por um tempo.
func desacelerar(segundos: float, fator: float) -> void:
	_timer_lento = maxf(_timer_lento, segundos)
	_fator_lento = fator


## A Névoa: perde o herói de vista e para de persegui-lo.
func esquecer(segundos: float) -> void:
	_timer_esquecido = maxf(_timer_esquecido, segundos)
	if estado == Estado.AVISO:
		_cancelar_aviso()
	if estado == Estado.PERSEGUIR:
		estado = Estado.PARADO


## As Correntes: preso no lugar.
func prender(segundos: float) -> void:
	_timer_preso = maxf(_timer_preso, segundos)


func esta_preso() -> bool:
	return _timer_preso > 0.0


func esta_lento() -> bool:
	return _timer_lento > 0.0


func _cancelar_aviso() -> void:
	estado = Estado.PARADO
	_aviso.visible = false
	_area.visible = false
	_braco.rotation.x = 0.0


func _heroi() -> Node3D:
	if _timer_esquecido > 0.0:
		return null
	# O reflexo do Espelho chama a atenção de quem estiver perto.
	var isca := get_tree().get_first_node_in_group(&"isca") as Node3D
	if isca and isca.global_position.distance_to(global_position) < 14.0:
		return isca
	var h := get_tree().get_first_node_in_group(&"heroi") as Node3D
	if h == null or int(h.get(&"vida")) <= 0 or bool(h.get(&"escondido")):
		return null
	return h


func _distancia(no: Node3D) -> float:
	var d := no.global_position - global_position
	d.y = 0.0
	return d.length()


func _virar_para(ponto: Vector3, delta: float, rapidez: float) -> void:
	var d := ponto - global_position
	d.y = 0.0
	if d.length() < 0.05:
		return
	var angulo := lerp_angle(atan2(-olhar.x, -olhar.z), atan2(-d.x, -d.z), 1.0 - exp(-rapidez * delta))
	olhar = Vector3(-sin(angulo), 0, -cos(angulo))
	_visual.rotation.y = angulo


## Vira na hora (para montar a sala e os testes).
func virar_para(direcao: Vector3) -> void:
	direcao.y = 0.0
	if direcao.length() < 0.01:
		return
	olhar = direcao.normalized()
	if _visual:
		_visual.rotation.y = atan2(-olhar.x, -olhar.z)


func _piscar_branco() -> void:
	if _corpo_3d:
		# O modelo pintado divide os materiais: pisca por cima, sem mexer neles.
		_tocar(&"dano", 0.25)
		var branco := StandardMaterial3D.new()
		branco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		branco.albedo_color = Color(1, 1, 1, 0.75)
		branco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var malhas := _corpo_3d.find_children("*", "MeshInstance3D", true, false)
		for m in malhas:
			(m as MeshInstance3D).material_overlay = branco
		get_tree().create_timer(0.08, false).timeout.connect(func() -> void:
			for m in malhas:
				if is_instance_valid(m):
					(m as MeshInstance3D).material_overlay = null)
		return
	for m in _materiais:
		m.set_shader_parameter(&"presenca", 0.2)
		m.set_shader_parameter(&"cor", Color(1, 1, 1))
	var t := create_tween()
	t.tween_interval(0.08)
	t.tween_callback(_voltar_cor)


func _voltar_cor() -> void:
	for i in _materiais.size():
		var m := _materiais[i]
		m.set_shader_parameter(&"presenca", 1.0)
	# As cores originais: corpo, cabeça, olhos, arma.
	var cores := [cor, cor.lightened(0.15), Color(0.95, 0.93, 0.88), Color(0.3, 0.3, 0.34)]
	for i in mini(_materiais.size(), cores.size()):
		_materiais[i].set_shader_parameter(&"cor", cores[i])

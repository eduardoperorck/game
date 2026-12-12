class_name Corretor
extends CharacterBody3D
## O Corretor: funcionário do Purgatório que corrige o que não está nos registros.
##
## Anda de um lado para o outro. Vendo o protagonista, vai atrás. Perto, ergue o
## carimbo (o aviso, 0,6 s) e bate. Depois do golpe fica 1 s parado: a hora de
## bater nele. Três golpes e ele é arquivado (vira papel picado).
##
## Sem "ia" ele vira boneco de treino: fica parado e só apanha.

signal golpeado(vida: int)
signal golpeou
signal arquivado

enum Estado { PATRULHA, PERSEGUIR, ATACAR, RECUPERAR, ATORDOADO }

## Desligado: boneco de treino (não anda, não bate).
@export var ia := true
## Não perde vida (para o boneco).
@export var imortal := false
@export var vida_maxima := 3
@export var dano := 1

@export_group("Andar")
@export var velocidade_patrulha := 1.5
@export var velocidade_perseguir := 3.2
## Quanto anda para cada lado do ponto onde começou.
@export var distancia_patrulha := 3.0
@export var alcance_visao := 7.0
## Quanto acima ou abaixo ele ainda enxerga o protagonista.
@export var alcance_vertical := 2.5

@export_group("Carimbo")
@export var alcance_ataque := 1.6
## O aviso: tempo com o carimbo erguido antes de bater.
@export var tempo_aviso := 0.6
## Parado depois de bater. É quando dá para punir.
@export var tempo_recuperar := 1.0
## Parado depois de levar um golpe.
@export var tempo_atordoado := 0.3

var estado := Estado.PATRULHA
var vida := 3
var olhando := 1.0

var _gravidade: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8) * 2.0
var _origem_x := 0.0
var _timer := 0.0
var _material: ShaderMaterial
var _cor_normal: Color

@onready var _pose: Node3D = $Visual/Pose
@onready var _carimbo: Node3D = $Visual/Pose/Carimbo
@onready var _aviso: Label3D = $Aviso
@onready var _fala: Label3D = $Fala


func _ready() -> void:
	add_to_group(&"atingivel")
	vida = vida_maxima
	_origem_x = global_position.x
	_aviso.visible = false
	_fala.visible = false
	_preparar_material()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravidade * delta
	if not ia:
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		move_and_slide()
		return

	_timer -= delta
	var alvo := _protagonista()
	match estado:
		Estado.PATRULHA:
			_patrulhar(alvo)
		Estado.PERSEGUIR:
			_perseguir(alvo)
		Estado.ATACAR:
			velocity.x = 0.0
			# O carimbo sobe enquanto o aviso corre.
			_carimbo.rotation.z = lerpf(0.0, 1.9, clampf((1.0 - _timer / tempo_aviso) * 1.5, 0.0, 1.0))
			if _timer <= 0.0:
				_bater(alvo)
		Estado.RECUPERAR, Estado.ATORDOADO:
			velocity.x = move_toward(velocity.x, 0.0, 25.0 * delta)
			if _timer <= 0.0:
				estado = Estado.PERSEGUIR

	velocity.z = 0.0
	move_and_slide()
	_dano_de_contato(alvo)


# ---------- Estados ----------

func _patrulhar(alvo: Protagonista) -> void:
	if _ve(alvo):
		estado = Estado.PERSEGUIR
		return
	var saiu := (global_position.x - _origem_x) * olhando > distancia_patrulha
	if saiu or is_on_wall() or _beirada_a_frente():
		_virar(-olhando)
	velocity.x = olhando * velocidade_patrulha


func _perseguir(alvo: Protagonista) -> void:
	if alvo == null or absf(alvo.global_position.x - global_position.x) > alcance_visao * 1.5:
		estado = Estado.PATRULHA
		return
	var dx := alvo.global_position.x - global_position.x
	if dx != 0.0:
		_virar(signf(dx))
	if absf(dx) <= alcance_ataque and absf(alvo.global_position.y - global_position.y) < 1.5:
		_erguer_carimbo()
	elif _beirada_a_frente():
		velocity.x = 0.0
	else:
		velocity.x = olhando * velocidade_perseguir


func _erguer_carimbo() -> void:
	estado = Estado.ATACAR
	_timer = tempo_aviso
	velocity.x = 0.0
	_aviso.visible = true


func _bater(alvo: Protagonista) -> void:
	_aviso.visible = false
	_carimbo.rotation.z = -0.4
	create_tween().tween_property(_carimbo, "rotation:z", 0.0, 0.3)
	estado = Estado.RECUPERAR
	_timer = tempo_recuperar
	golpeou.emit()
	if alvo and _alcanca(alvo.global_position, alcance_ataque + 0.4):
		alvo.tomar_dano(dano, global_position.x)


## Encostar nele também machuca (menos quando está atordoado).
func _dano_de_contato(alvo: Protagonista) -> void:
	if alvo == null or estado == Estado.ATORDOADO:
		return
	var d := alvo.global_position - global_position
	if absf(d.x) < 0.65 and absf(d.y) < 1.6:
		alvo.tomar_dano(dano, global_position.x)


## Uma fala curta sobre a cabeça, por uns segundos (as falas vêm do roteiro).
func falar(texto: String) -> void:
	_fala.text = texto
	_fala.visible = true
	var t := create_tween()
	t.tween_interval(2.8)
	t.tween_callback(func() -> void: _fala.visible = false)


# ---------- Levar golpe ----------

func receber_golpe(quanto: int, origem_x: float) -> void:
	if vida <= 0:
		return
	if not imortal:
		vida = maxi(vida - quanto, 0)
	golpeado.emit(vida)
	_piscar_branco()
	if vida == 0:
		_arquivar()
		return
	var lado := signf(global_position.x - origem_x)
	velocity.x = lado * (6.0 if not ia else 5.0)
	# Com o carimbo erguido ele não para: o golpe dele sai mesmo assim.
	if ia and estado != Estado.ATACAR:
		estado = Estado.ATORDOADO
		_timer = tempo_atordoado
		_virar(-lado)
	_pose.rotation.z = -lado * 0.25
	create_tween().tween_property(_pose, "rotation:z", 0.0, 0.25)


## O golpe para cima joga o corretor no ar. Atordoado até cair (menos com o
## carimbo erguido: aí ele aguenta firme).
func lancar(forca: float) -> void:
	if vida <= 0 or (ia and estado == Estado.ATACAR):
		return
	velocity.y = forca
	if ia:
		estado = Estado.ATORDOADO
		_timer = maxf(_timer, 0.9)


## Arquivado: vira papel picado e some.
func _arquivar() -> void:
	set_physics_process(false)
	remove_from_group(&"atingivel")
	$Forma.set_deferred(&"disabled", true)
	_aviso.visible = false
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
	papel.angular_velocity_min = -360.0
	papel.angular_velocity_max = 360.0
	papel.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	papel.emission_box_extents = Vector3(0.4, 0.8, 0.1)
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
	arquivado.emit()
	queue_free()


# ---------- Ajudas ----------

func _protagonista() -> Protagonista:
	var p := get_tree().get_first_node_in_group(&"protagonista") as Protagonista
	if p == null or p.vida <= 0:
		return null
	return p


func _ve(alvo: Protagonista) -> bool:
	if alvo == null:
		return false
	var d := alvo.global_position - global_position
	return absf(d.x) < alcance_visao and absf(d.y) < alcance_vertical


func _alcanca(ponto: Vector3, alcance: float) -> bool:
	var frente := (ponto.x - global_position.x) * olhando
	return frente > -0.4 and frente < alcance and absf(ponto.y - global_position.y) < 1.5


func _beirada_a_frente(lado: float = 0.0) -> bool:
	if not is_on_floor():
		return false
	if lado == 0.0:
		lado = olhando
	var de := global_position + Vector3(lado * 0.6, 0.3, 0.0)
	var consulta := PhysicsRayQueryParameters3D.create(de, de + Vector3(0, -1.0, 0), 1)
	consulta.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func _virar(lado: float) -> void:
	olhando = lado
	_pose.scale.x = lado


func _preparar_material() -> void:
	var corpo := $Visual/Pose/Corpo as MeshInstance3D
	_material = (corpo.material_override as ShaderMaterial).duplicate()
	_cor_normal = _material.get_shader_parameter(&"cor")
	for no in $Visual.find_children("*", "MeshInstance3D"):
		var m := no as MeshInstance3D
		if m.material_override == corpo.material_override:
			m.material_override = _material


func _piscar_branco() -> void:
	_material.set_shader_parameter(&"cor", Color(1, 1, 1))
	var t := create_tween()
	t.tween_interval(0.08)
	t.tween_callback(func() -> void: _material.set_shader_parameter(&"cor", _cor_normal))

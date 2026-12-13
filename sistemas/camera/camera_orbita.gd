class_name CameraOrbita
extends Node3D
## A câmera de terceira pessoa: fica atrás do herói, o mouse (ou o analógico
## direito) gira em volta dele. Um braço de mola encurta quando bate na parede.
##
## No navegador o mouse só fica preso depois de um clique na tela; Esc solta.
## Com um alvo travado, a câmera gira sozinha para mostrar herói e alvo.

@export var alvo: Node3D
## Altura do ponto que a câmera olha, acima dos pés.
@export var altura := 1.6
@export var distancia := 5.2
## A câmera fica um pouco à direita do ombro: a mira do centro não cobre o herói.
@export var ombro := 0.6
@export var sensibilidade_mouse := 0.0025
@export var sensibilidade_controle := 2.6
@export_range(-89.0, 0.0) var inclinacao_minima := -65.0
@export_range(0.0, 89.0) var inclinacao_maxima := 35.0

## Giro em volta do herói (radianos). 0 = a câmera atrás, olhando para -Z.
var giro := 0.0
## Inclinação (radianos). Negativo = de cima para baixo.
var inclinacao := -0.3

var _pitch: Node3D
var _braco: SpringArm3D
var camera: Camera3D


func _ready() -> void:
	top_level = true
	_pitch = Node3D.new()
	add_child(_pitch)
	_braco = SpringArm3D.new()
	_braco.spring_length = distancia
	_braco.margin = 0.3
	_braco.collision_mask = 1
	_braco.position.x = ombro
	var bola := SphereShape3D.new()
	bola.radius = 0.25
	_braco.shape = bola
	_pitch.add_child(_braco)
	camera = Camera3D.new()
	camera.fov = 65.0
	camera.position = Vector3(0, 0, distancia)
	_braco.add_child(camera)
	camera.current = true
	if alvo:
		_braco.add_excluded_object(alvo.get_rid())
		global_position = alvo.global_position + Vector3.UP * altura
	_aplicar()


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventMouseButton and evento.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evento is InputEventKey and evento.pressed and evento.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif evento is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var m := evento as InputEventMouseMotion
		girar(-m.relative.x * sensibilidade_mouse, -m.relative.y * sensibilidade_mouse)


## Gira a câmera (usado pelo mouse e pelos testes).
func girar(no_giro: float, na_inclinacao: float) -> void:
	giro = wrapf(giro + no_giro, -PI, PI)
	inclinacao = clampf(inclinacao + na_inclinacao, deg_to_rad(inclinacao_minima), deg_to_rad(inclinacao_maxima))
	_aplicar()


func _process(delta: float) -> void:
	# Analógico direito do controle.
	var x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var y := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(x) > 0.15 or absf(y) > 0.15:
		girar(-x * sensibilidade_controle * delta, -y * sensibilidade_controle * delta)
	if alvo == null or not is_instance_valid(alvo):
		return
	var travado_v: Variant = alvo.get(&"alvo_travado")
	var travado: Node3D = travado_v if is_instance_valid(travado_v) else null
	if travado:
		# Atrás do herói, olhando para o alvo.
		var para := travado.global_position - alvo.global_position
		para.y = 0.0
		if para.length() > 0.5:
			var desejado := atan2(-para.x, -para.z)
			giro = lerp_angle(giro, desejado, 1.0 - exp(-6.0 * delta))
			inclinacao = lerpf(inclinacao, -0.28, 1.0 - exp(-3.0 * delta))
			_aplicar()
	var ponto := alvo.global_position + Vector3.UP * altura
	global_position = global_position.lerp(ponto, 1.0 - exp(-18.0 * delta))


func _aplicar() -> void:
	rotation = Vector3(0, giro, 0)
	if _pitch:
		_pitch.rotation = Vector3(inclinacao, 0, 0)


## Para onde a câmera olha no chão (frente sem inclinação).
func frente_no_chao() -> Vector3:
	return Vector3(-sin(giro), 0, -cos(giro))


## O ponto na mira (centro da tela), até onde o raio alcança.
func ponto_na_mira(alcance: float, excluir: Array[RID] = []) -> Vector3:
	var de := camera.global_position
	var para := de - camera.global_basis.z * alcance
	var consulta := PhysicsRayQueryParameters3D.create(de, para, 1 | 4)
	consulta.exclude = excluir
	var r := get_world_3d().direct_space_state.intersect_ray(consulta)
	return r.position if r else para

class_name Formulario
extends Node3D
## O formulário que o arquivista lança. Voa em arco e some ao bater em algo.
##
## Machuca o protagonista, menos no dash (atravessa). Um golpe rasga o papel.

var velocidade := Vector3.ZERO
var gravidade := 14.0
var dano := 1
var _restante := 4.0


func _ready() -> void:
	add_to_group(&"atingivel")


func _physics_process(delta: float) -> void:
	_restante -= delta
	if _restante <= 0.0:
		queue_free()
		return
	var antes := global_position
	velocidade.y -= gravidade * delta
	var depois := antes + velocidade * delta
	var raio := PhysicsRayQueryParameters3D.create(antes, depois, 1)
	if not get_world_3d().direct_space_state.intersect_ray(raio).is_empty():
		rasgar()
		return
	global_position = depois
	rotate_z(-signf(velocidade.x) * 9.0 * delta)
	var alvo := get_tree().get_first_node_in_group(&"protagonista") as Protagonista
	if alvo == null or alvo.vida <= 0:
		return
	var d := global_position - (alvo.global_position + Vector3(0, 0.9, 0))
	if absf(d.x) < 0.5 and absf(d.y) < 1.0 and alvo.tomar_dano(dano, global_position.x):
		rasgar()


## Um golpe no formulário o rasga.
func receber_golpe(_quanto: int, _origem_x: float) -> void:
	rasgar()


func rasgar() -> void:
	if is_queued_for_deletion():
		return
	remove_from_group(&"atingivel")
	var papel := CPUParticles3D.new()
	papel.one_shot = true
	papel.explosiveness = 1.0
	papel.amount = 10
	papel.lifetime = 0.6
	papel.spread = 180.0
	papel.initial_velocity_min = 2.0
	papel.initial_velocity_max = 4.0
	papel.gravity = Vector3(0, -8, 0)
	var folha := QuadMesh.new()
	folha.size = Vector2(0.1, 0.12)
	folha.material = ($Folha as MeshInstance3D).material_override
	papel.mesh = folha
	get_parent().add_child(papel)
	papel.global_position = global_position
	papel.emitting = true
	papel.finished.connect(papel.queue_free)
	queue_free()

class_name Reflexo
extends Node3D
## O reflexo do Espelho rachado: uma cópia do herói, meio transparente, que
## chama os inimigos por uns segundos e se parte quando acaba ou apanha.

var modelo: PackedScene
var duracao := 3.0
var pancadas := 3
## Os inimigos leem isto para saber se o alvo está vivo.
var vida := 1


func _ready() -> void:
	add_to_group(&"isca")
	var corpo := ModeloHQ.pintado(modelo) if modelo else Node3D.new()
	# O modelo olha para +X; o reflexo olha para -Z, como o herói.
	corpo.rotation.y = PI / 2
	add_child(corpo)
	for malha in corpo.find_children("*", "GeometryInstance3D", true, false):
		(malha as GeometryInstance3D).transparency = 0.45
	var anim := corpo.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim and anim.has_animation(&"parado"):
		anim.play(&"parado")
	Efeitos3D.estrela(get_parent(), global_position + Vector3.UP, Color(0.62, 0.55, 0.85), 0.9, 8, 0.2)
	get_tree().create_timer(duracao, false).timeout.connect(partir)


## Os inimigos batem no reflexo como batem no herói.
func tomar_dano(_quanto: int, _origem: Vector3) -> bool:
	pancadas -= 1
	if pancadas <= 0:
		partir()
	return true


func partir() -> void:
	if not is_inside_tree() or vida <= 0:
		return
	vida = 0
	remove_from_group(&"isca")
	var centro := global_position + Vector3.UP
	Efeitos3D.estrela(get_parent(), centro, Efeitos3D.OSSO, 1.0, 10, 0.2)
	Efeitos3D.faiscas(get_parent(), centro, Vector3.UP, Color(0.75, 0.7, 0.95), 14, 6.0, -12.0, 0.45)
	queue_free()

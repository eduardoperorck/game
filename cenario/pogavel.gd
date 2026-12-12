class_name Pogavel
extends Node3D
## Algo no ar que não quebra: o golpe para baixo quica nele (o pogo).
## Uma lanterna de arquivo pendurada, por enquanto.

var vezes := 0


func _ready() -> void:
	add_to_group(&"atingivel")


func receber_golpe(_quanto: int, _origem_x: float) -> void:
	vezes += 1
	scale = Vector3(1.35, 0.7, 1.35)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.2)

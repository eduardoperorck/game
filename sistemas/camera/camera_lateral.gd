class_name CameraLateral
extends Camera3D
## Câmera de lado que segue o protagonista com suavidade e olha um pouco à frente.

@export var alvo: Node3D
## Distância e altura em relação ao alvo.
@export var deslocamento := Vector3(0.0, 2.2, 15.0)
## Quanto a câmera adianta na direção em que o protagonista olha.
@export var olhar_a_frente := 2.0
## Quanto maior, mais rápido ela alcança o alvo.
@export var suavidade := 5.0
## Limites do centro da câmera no eixo X (a sala).
@export var limite_esquerda := -1000.0
@export var limite_direita := 1000.0
@export var limite_baixo := -1000.0

var _adiantar := 0.0


func _ready() -> void:
	if alvo:
		global_position = _posicao_desejada()


func _physics_process(delta: float) -> void:
	if not alvo:
		return
	var lado: float = alvo.get(&"olhando") if &"olhando" in alvo else 1.0
	_adiantar = move_toward(_adiantar, lado * olhar_a_frente, 4.0 * delta)
	var peso := 1.0 - exp(-suavidade * delta)
	global_position = global_position.lerp(_posicao_desejada(), peso)


func _posicao_desejada() -> Vector3:
	var p := alvo.global_position + deslocamento + Vector3(_adiantar, 0.0, 0.0)
	p.x = clampf(p.x, limite_esquerda, limite_direita)
	p.y = maxf(p.y, limite_baixo)
	return p

class_name CameraLateral
extends Camera3D
## Câmera de lado que segue o protagonista com suavidade e olha um pouco à frente.
##
## Se o protagonista anda num Trilho, a câmera fica sempre do lado da faixa da
## frente e gira junto nas curvas, como uma câmera de cinema.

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
var _foco := Vector3.ZERO


func _ready() -> void:
	if alvo:
		global_position = _posicao_desejada()
		_foco = _foco_desejado()
		if _trilho():
			look_at(_foco)


func _physics_process(delta: float) -> void:
	if not alvo:
		return
	var lado: float = alvo.get(&"olhando") if &"olhando" in alvo else 1.0
	_adiantar = move_toward(_adiantar, lado * olhar_a_frente, 4.0 * delta)
	var peso := 1.0 - exp(-suavidade * delta)
	global_position = global_position.lerp(_posicao_desejada(), peso)
	if _trilho():
		_foco = _foco.lerp(_foco_desejado(), peso)
		look_at(_foco)


func _trilho() -> Trilho:
	var t: Variant = alvo.get(&"trilho") if &"trilho" in alvo else null
	return t as Trilho


func _posicao_desejada() -> Vector3:
	var trilho := _trilho()
	if trilho:
		var s: float = alvo.get(&"s")
		var t := trilho.tangente(s)
		var base := trilho.ponto(s, 0.0)
		base.y = alvo.global_position.y
		return base + trilho.normal(s) * deslocamento.z + Vector3.UP * deslocamento.y + t * _adiantar
	var p := alvo.global_position + deslocamento + Vector3(_adiantar, 0.0, 0.0)
	p.x = clampf(p.x, limite_esquerda, limite_direita)
	p.y = maxf(p.y, limite_baixo)
	return p


func _foco_desejado() -> Vector3:
	var trilho := _trilho()
	if trilho == null:
		return alvo.global_position
	var s: float = alvo.get(&"s")
	var base := trilho.ponto(s, 0.0)
	base.y = alvo.global_position.y + deslocamento.y * 0.55
	return base + trilho.tangente(s) * _adiantar

class_name Trilho
extends Path3D
## O caminho do protagonista num mundo 3D.
##
## O controle continua de jogo 2D (esquerda e direita), mas "direita" é andar
## para a frente no trilho, que pode fazer curvas em profundidade. Ao lado do
## trilho há faixas: fundo (-1), meio (0) e frente (+1, mais perto da câmera).
## O trilho é plano: a altura vem da física, não da curva.

## Distância entre as faixas, em metros.
@export var largura_faixa := 1.6


func _ready() -> void:
	add_to_group(&"trilho")
	curve.bake_interval = 0.1


func comprimento() -> float:
	return curve.get_baked_length()


## Onde, ao longo do trilho, fica o ponto mais perto de uma posição.
func offset_de(posicao: Vector3) -> float:
	var local := to_local(posicao)
	local.y = 0.0
	return curve.get_closest_offset(local)


## O ponto do trilho numa distância e numa faixa (altura zero do trilho).
func ponto(s: float, faixa: float = 0.0) -> Vector3:
	var p := to_global(curve.sample_baked(clampf(s, 0.0, comprimento())))
	return p + normal(s) * faixa * largura_faixa


## Para onde o trilho vai, no chão (sem subir nem descer).
func tangente(s: float) -> Vector3:
	var total := comprimento()
	var a := to_global(curve.sample_baked(clampf(s - 0.1, 0.0, total)))
	var b := to_global(curve.sample_baked(clampf(s + 0.1, 0.0, total)))
	var d := b - a
	d.y = 0.0
	if d.length_squared() < 0.000001:
		return Vector3.RIGHT
	return d.normalized()


## A direção da faixa da frente, para o lado da câmera.
func normal(s: float) -> Vector3:
	return tangente(s).cross(Vector3.UP)


## Um transform no trilho: X segue o caminho, Y para cima, Z para a frente.
## Serve para pôr objetos do cenário alinhados às curvas.
func transform_em(s: float, faixa: float = 0.0, altura: float = 0.0) -> Transform3D:
	var t := tangente(s)
	var base := Basis(t, Vector3.UP, t.cross(Vector3.UP))
	return Transform3D(base, ponto(s, faixa) + Vector3.UP * altura)

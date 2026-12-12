class_name Arma
extends Resource
## Uma arma inicial. Cada uma é o símbolo de uma variante do trauma (a bíblia)
## e luta de um jeito. Os números ficam aqui, não no protagonista.

@export var id: StringName
@export var nome := ""
## O que o jogador lê ao pegar. Muda com as memórias, mais tarde.
@export_multiline var descricao := ""
## A variante do trauma e o deus ligados a ela.
@export var variante := ""
@export var deus := ""

@export_group("Golpe")
@export var dano := 1
## Quanto o golpe alcança à frente, em metros.
@export var alcance := 1.7
## Tempo até o golpe valer e até quando vale, desde o aperto.
@export var inicio := 0.05
@export var fim := 0.14
## Espera depois do golpe final do combo.
@export var recarga := 0.32
## Quanto o inimigo voa para trás ao levar o golpe.
@export var empurrao := 6.0

@export_group("Jeito próprio")
## Segundos entre o golpe encostar e o dano chegar (o relógio parado).
@export var atraso := 0.0
## Marca o inimigo como "pendente": o próximo golpe nele dá +1 de dano.
@export var marca_pendente := false
## Abre portas trancadas.
@export var abre_portas := false

@export_group("De longe")
## O golpe solta um projétil, que vai até o alcance.
@export var projetil := false
@export var velocidade_projetil := 18.0

@export_group("Para o jogador")
## Como a arma luta, em uma linha.
@export var jeito := ""
## Como testar o jeito dela no sandbox.
@export_multiline var como_testar := ""

@export_group("Nomes dos golpes")
@export var golpe_1 := "Golpe"
@export var golpe_2 := "Golpe de volta"
## Terceiro golpe sem pausa.
@export var final_rapido := "Final"
## Terceiro golpe depois de uma pausa: vira quadro de HQ.
@export var final_pausado := "Final pausado"
@export var golpe_cima := "Para cima"
@export var golpe_baixo := "Para baixo"
## O que aparece escrito no quadro de HQ.
@export var onomatopeia := "POW!"

@export_group("Visual")
@export var cor := Color(0.79, 0.78, 0.75)
## O modelo 3D (pedido A4). Sem ele, o jogo usa formas provisórias (formas()).
@export var modelo: PackedScene
## A onomatopeia desenhada (pedido A6). Sem ela, o quadro usa o texto.
@export var onomatopeia_imagem: Texture2D


## O nome de um tipo de golpe nesta arma.
func nome_do_golpe(tipo: StringName) -> String:
	match tipo:
		&"golpe_1": return golpe_1
		&"golpe_2": return golpe_2
		&"final_rapido": return final_rapido
		&"final_pausado": return final_pausado
		&"cima": return golpe_cima
		&"baixo": return golpe_baixo
	return golpe_1


## Formas provisórias de cada arma, até a arte do pedido A4 chegar.
## Cada item: [malha, transform], com a origem no punho.
static func formas(id: StringName) -> Array:
	var partes := []
	match id:
		&"chave":
			var anel := TorusMesh.new()
			anel.inner_radius = 0.05
			anel.outer_radius = 0.1
			partes.append([anel, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, -0.05, 0))])
			var haste := BoxMesh.new()
			haste.size = Vector3(0.04, 0.45, 0.04)
			partes.append([haste, Transform3D(Basis(), Vector3(0, -0.36, 0))])
			var dente := BoxMesh.new()
			dente.size = Vector3(0.1, 0.06, 0.04)
			partes.append([dente, Transform3D(Basis(), Vector3(0.06, -0.55, 0))])
		&"carimbo":
			var cabo := CylinderMesh.new()
			cabo.top_radius = 0.05
			cabo.bottom_radius = 0.06
			cabo.height = 0.22
			partes.append([cabo, Transform3D(Basis(), Vector3(0, -0.08, 0))])
			var base := BoxMesh.new()
			base.size = Vector3(0.24, 0.08, 0.16)
			partes.append([base, Transform3D(Basis(), Vector3(0, -0.23, 0))])
		&"relogio":
			var corrente := BoxMesh.new()
			corrente.size = Vector3(0.02, 0.6, 0.02)
			partes.append([corrente, Transform3D(Basis(), Vector3(0, -0.3, 0))])
			var disco := CylinderMesh.new()
			disco.top_radius = 0.16
			disco.bottom_radius = 0.16
			disco.height = 0.05
			partes.append([disco, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, -0.72, 0))])
		&"grampeador":
			var corpo := BoxMesh.new()
			corpo.size = Vector3(0.3, 0.08, 0.08)
			partes.append([corpo, Transform3D(Basis(), Vector3(0.1, -0.06, 0))])
			var tampa := BoxMesh.new()
			tampa.size = Vector3(0.28, 0.05, 0.07)
			partes.append([tampa, Transform3D(Basis(Vector3.BACK, 0.25), Vector3(0.1, 0.02, 0))])
	return partes

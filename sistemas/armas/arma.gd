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
## No 3D: a largura do golpe, em graus, à frente do herói.
@export_range(10.0, 360.0) var abertura := 120.0
## No 3D: quanto o herói avança a cada golpe.
@export var avanco := 3.0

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
## O tiro puxa o inimigo até o herói (a lanterna na corrente).
@export var puxa := false
## Quantos inimigos a mais o tiro acerta, pulando de um para outro.
@export var ricocheteia := 0
## O tiro volta para a mão; enquanto não volta, não dá para atirar de novo.
@export var volta := false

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
## O risco do golpe no 3D (pedido A8): folha de 4 quadros, virada para a câmera.
@export var risco: Texture2D
## A família de animação do herói 3D: "" (espada), adagas, machado, lanca, arco, corrente.
@export var familia := ""


## A cara do tiro no 3D (veja Efeitos3D): escudo, lanterna ou flecha.
func estilo_do_tiro() -> StringName:
	if volta or ricocheteia > 0:
		return &"escudo"
	if familia == "corrente" or puxa:
		return &"lanterna"
	return &"flecha"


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
		# As armas de RPG (3D). Estas apontam para +X a partir do punho, como os modelos.
		&"espada":
			_peca(partes, Vector3(0.75, 0.09, 0.025), Vector3(0.5, 0, 0))
			_peca(partes, Vector3(0.05, 0.3, 0.06), Vector3(0.1, 0, 0))
			_peca(partes, Vector3(0.2, 0.05, 0.05), Vector3(-0.02, 0, 0))
		&"adagas":
			_peca(partes, Vector3(0.38, 0.06, 0.02), Vector3(0.27, 0, 0))
			_peca(partes, Vector3(0.04, 0.16, 0.05), Vector3(0.07, 0, 0))
			_peca(partes, Vector3(0.12, 0.04, 0.04), Vector3(-0.01, 0, 0))
		&"machado":
			_peca(partes, Vector3(0.85, 0.06, 0.06), Vector3(0.33, 0, 0))
			_peca(partes, Vector3(0.22, 0.42, 0.04), Vector3(0.68, 0.1, 0))
		&"lanca":
			_peca(partes, Vector3(1.9, 0.05, 0.05), Vector3(0.45, 0, 0))
			_peca(partes, Vector3(0.3, 0.1, 0.02), Vector3(1.5, 0, 0))
		&"lanterna":
			_peca(partes, Vector3(0.5, 0.025, 0.025), Vector3(0.25, 0, 0))
			_peca(partes, Vector3(0.22, 0.3, 0.22), Vector3(0.6, -0.05, 0))
			_peca(partes, Vector3(0.12, 0.06, 0.12), Vector3(0.6, 0.14, 0))
		&"escudo":
			var disco := CylinderMesh.new()
			disco.top_radius = 0.36
			disco.bottom_radius = 0.36
			disco.height = 0.06
			partes.append([disco, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.1, 0, 0))])
			var miolo := CylinderMesh.new()
			miolo.top_radius = 0.12
			miolo.bottom_radius = 0.14
			miolo.height = 0.1
			partes.append([miolo, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.14, 0, 0))])
		&"arco":
			var curva := TorusMesh.new()
			curva.inner_radius = 0.5
			curva.outer_radius = 0.54
			partes.append([curva, Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(0.5, 1, 1)), Vector3(0.2, 0, 0))])
			_peca(partes, Vector3(0.012, 1.0, 0.012), Vector3(0.2, 0, 0))
	return partes


static func _peca(partes: Array, tamanho: Vector3, onde: Vector3) -> void:
	var caixa := BoxMesh.new()
	caixa.size = tamanho
	partes.append([caixa, Transform3D(Basis(), onde)])

extends Node3D
## A arena 3D: o sandbox da terceira pessoa. Um salão fechado do guichê
## (o kit A3 do GPT) com:
## - Armas (oeste): pedestais, E para pegar.
## - Ringue (norte): boneco de treino e botões para chamar inimigos.
## - Escalada (leste): caixas, arquivos e balcões em degraus.
## - Túnel (sul): uma viga baixa para passar deslizando (C).
##
## O visual ainda é provisório: as armas são formas simples até a arte nova.

const ARMAS := [
	preload("res://dados/armas_rpg/espada.tres"),
	preload("res://dados/armas_rpg/adagas.tres"),
	preload("res://dados/armas_rpg/machado.tres"),
	preload("res://dados/armas_rpg/lanca.tres"),
	preload("res://dados/armas_rpg/arco.tres"),
	preload("res://dados/armas_rpg/lanterna.tres"),
	preload("res://dados/armas_rpg/escudo.tres"),
]
const MAGIAS := [
	preload("res://dados/magias/rebobinar.tres"),
	preload("res://dados/magias/mao.tres"),
	preload("res://dados/magias/sombra.tres"),
	preload("res://dados/magias/nevoa.tres"),
	preload("res://dados/magias/correntes.tres"),
	preload("res://dados/magias/portal.tres"),
]
const ITENS := [
	preload("res://dados/itens/ampulheta.tres"),
	preload("res://dados/itens/espelho.tres"),
	preload("res://dados/itens/frasco.tres"),
	preload("res://dados/itens/coracao.tres"),
	preload("res://dados/itens/dente.tres"),
	preload("res://dados/itens/botas.tres"),
	preload("res://dados/itens/pedra_trovao.tres"),
	preload("res://dados/itens/lamina_eco.tres"),
	preload("res://dados/itens/anel.tres"),
]

const MAT_CHAO := preload("res://visual/materiais/chao.tres")
const MAT_FUNDO := preload("res://visual/materiais/fundo.tres")
const MAT_MOVEL := preload("res://visual/materiais/movel.tres")
const M_PISO := preload("res://cenario/modelos/piso_ladrilho.glb")
const M_PERSIANA := preload("res://cenario/modelos/persiana.glb")
const M_PERSIANA_MEIA := preload("res://cenario/modelos/persiana_meia.glb")
const M_BALCAO := preload("res://cenario/modelos/balcao.glb")
const M_ARQUIVO := preload("res://cenario/modelos/arquivo_gavetas.glb")
const M_ESTANTE := preload("res://cenario/modelos/estante.glb")
const M_PEDESTAL := preload("res://cenario/modelos/pedestal_fila.glb")
const M_LANTERNA := preload("res://cenario/modelos/lanterna.glb")
const M_PAPEL := preload("res://cenario/modelos/pilha_papel.glb")

## Metade do lado do salão, em metros.
const MEIO := 22.0
const INICIO := Vector3(0, 0.2, 8)
const MAX_INIMIGOS := 6
const CONTROLES := "Mouse olhar (clique prende, Esc solta) · WASD andar · Espaço pular (2x no ar) · Shift dash · " \
	+ "V deslizar (no ar: descer batendo) · Clique/J golpe · C, Q, E habilidades da arma · X suprema · " \
	+ "F pegar (e magia, se tiver) · 1 2 ou rodinha armas · Tab travar · R recomeçar · F1 esconde isto"
## Os itens saíram da arena por agora: o foco é o kit de cada arma.
const COM_ITENS := false

var heroi: Heroi
var _ficha_dono: Botao
var _tween_golpe: Tween
var _tempo_agora := 0.0

var _vida_barra: ColorRect
var _vida_texto: Label
var _arma_texto: Label
var _cartao_mao: CartaoArma
var _cartao_costas: CartaoArma
var _barra_habilidades: BarraHabilidades
var _lembranca_barra: ColorRect
var _magia_texto: Label
var _magia_barra: ColorRect
var _ficha_heroi: Label
var _espacos: Array[Dictionary] = []
var _golpe: Label
var _combo: Label
var _ficha: Label
var _mira: Label
var _ajuda: Label
var _aviso_mouse: Label

@onready var _cenario: Node3D = $Cenario
@onready var _estacoes: Node3D = $Estacoes
@onready var _inimigos: Node3D = $Inimigos


func _ready() -> void:
	heroi = $Heroi
	heroi.teleportar(INICIO)
	heroi.virar_para(Vector3.FORWARD)
	_construir_salao()
	_construir_armas()
	_construir_magias()
	if COM_ITENS:
		_construir_itens()
	_construir_ringue()
	_construir_escalada()
	_construir_tunel()
	_montar_hud()
	heroi.vida_mudou.connect(func(_v: int) -> void: _atualizar_vida())
	heroi.arma_mudou.connect(func(_a: Arma) -> void: _atualizar_arma())
	heroi.magia_mudou.connect(func(_m: Magia) -> void: _atualizar_arma())
	heroi.golpe_acertou.connect(_ao_acertar)
	if COM_ITENS:
		heroi.bolsa.mudou.connect(_atualizar_itens)
	heroi.final_pronto.connect(func() -> void: _tempo_agora = 0.5)
	heroi.morreu.connect(_recomecar.call_deferred)
	_atualizar_vida()
	_atualizar_arma()
	_atualizar_itens()


func _process(delta: float) -> void:
	if heroi.global_position.y < -10.0:
		_recomecar()
	if Input.is_action_just_pressed(&"reiniciar"):
		_recomecar()
	if Input.is_action_just_pressed(&"depurar"):
		_ajuda.visible = not _ajuda.visible
	_atualizar_combo(delta)
	_magia_barra.size.x = 200.0 * (1.0 - heroi.recarga_da_magia()) if heroi.magia else 0.0
	_magia_barra.color = Color(0.88, 0.69, 0.29) if heroi.recarga_da_magia() == 0.0 else Color(0.45, 0.43, 0.42)
	_atualizar_recargas()
	var cheia := heroi.habilidades.lembranca / Habilidades.LEMBRANCA_MAX
	_lembranca_barra.size.x = 260.0 * cheia
	_lembranca_barra.color = Color(0.88, 0.69, 0.29) if cheia >= 1.0 else Color(0.93, 0.91, 0.87)
	_aviso_mouse.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED \
		and DisplayServer.get_name() != "headless"


func _recomecar() -> void:
	heroi.teleportar(INICIO)
	heroi.virar_para(Vector3.FORWARD)
	heroi.restaurar_vida()
	heroi.travar(null)


# ---------- Montagem ----------

## Uma caixa sólida (chão, parede, degrau).
func caixa(centro: Vector3, tamanho: Vector3, material: Material, colisao := true) -> MeshInstance3D:
	var malha := MeshInstance3D.new()
	var forma := BoxMesh.new()
	forma.size = tamanho
	malha.mesh = forma
	malha.material_override = material
	malha.position = centro
	_cenario.add_child(malha)
	if colisao:
		var corpo := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var caixa_forma := BoxShape3D.new()
		caixa_forma.size = tamanho
		col.shape = caixa_forma
		corpo.add_child(col)
		malha.add_child(corpo)
	return malha


func _modelo(cena: PackedScene, t: Transform3D) -> Node3D:
	var no := ModeloHQ.instanciar(cena)
	no.transform = t
	_cenario.add_child(no)
	return no


func _repetir(cena: PackedScene, posicoes: Array[Transform3D], contorno := true) -> void:
	if posicoes.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = ModeloHQ.malha(cena, contorno)
	multi.instance_count = posicoes.size()
	for i in posicoes.size():
		multi.set_instance_transform(i, posicoes[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = multi
	_cenario.add_child(no)


func _placa(onde: Vector3, texto: String, virado: float = 0.0, tamanho := 110) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = tamanho
	rotulo.outline_size = 24
	rotulo.modulate = Color(0.79, 0.78, 0.75)
	rotulo.outline_modulate = Color(0.05, 0.05, 0.07)
	rotulo.position = onde
	rotulo.rotation.y = virado
	_cenario.add_child(rotulo)


func _botao(onde: Vector3, aviso: String, ao_apertar: Callable, tamanho := Vector3(2.0, 3.0, 2.0)) -> Botao:
	var botao := Botao.new()
	botao.aviso = aviso
	var forma := CollisionShape3D.new()
	var caixa_forma := BoxShape3D.new()
	caixa_forma.size = tamanho
	forma.shape = caixa_forma
	forma.position.y = 1.5
	botao.add_child(forma)
	botao.position = onde
	_estacoes.add_child(botao)
	if ao_apertar.is_valid():
		botao.apertado.connect(ao_apertar)
	return botao


func _construir_salao() -> void:
	# O chão: uma caixa de colisão e ladrilhos de 2 x 2 m por cima (sem contorno).
	caixa(Vector3(0, -0.5, 0), Vector3(MEIO * 2, 1.0, MEIO * 2), MAT_CHAO)
	var placas: Array[Transform3D] = []
	var x := -MEIO + 1.0
	while x < MEIO:
		var z := -MEIO + 1.0
		while z < MEIO:
			placas.append(Transform3D(Basis(), Vector3(x, -0.075, z)))
			z += 2.0
		x += 2.0
	_repetir(M_PISO, placas, false)
	# As paredes: portas de enrolar de 3 m entre pilares, nos quatro lados.
	var portas: Array[Transform3D] = []
	var meias: Array[Transform3D] = []
	for lado in 4:
		var giro := Basis(Vector3.UP, lado * PI / 2)
		var n := 0
		var a := -MEIO + 0.3
		while a + 3.6 < MEIO:
			var pilar := giro * Vector3(a + 0.3, 4.5, -MEIO + 0.25)
			caixa(pilar, giro * Vector3(0.6, 9.0, 0.5) if lado % 2 == 0 else Vector3(0.5, 9.0, 0.6), MAT_MOVEL, false)
			var t := Transform3D(giro, giro * Vector3(a + 2.1, 0, -MEIO + 0.2))
			if n % 5 == 3:
				meias.append(t)
			else:
				portas.append(t)
			a += 3.6
			n += 1
		# A parede de verdade, atrás das portas.
		var muro := giro * Vector3(0, 4.5, -MEIO - 0.5)
		caixa(muro, Vector3(MEIO * 2 + 2, 9.0, 1.0) if lado % 2 == 0 else Vector3(1.0, 9.0, MEIO * 2 + 2), MAT_FUNDO)
	_repetir(M_PERSIANA, portas)
	_repetir(M_PERSIANA_MEIA, meias)
	# Pilares soltos no meio: a câmera precisa desviar deles.
	for p in [Vector3(-5, 0, -12), Vector3(5, 0, -12), Vector3(-12, 0, 12), Vector3(12, 0, -14)]:
		caixa(p + Vector3.UP * 4.5, Vector3(1.0, 9.0, 1.0), MAT_MOVEL)
	_placa(Vector3(0, 6.5, -MEIO + 0.7), "O GUICHÊ · ARENA 3D", 0.0, 140)


func _construir_armas() -> void:
	_placa(Vector3(-MEIO + 0.7, 5.0, 0), "ARMAS", PI / 2)
	for i in ARMAS.size():
		var arma: Arma = ARMAS[i]
		var z := -7.5 + i * 3.0
		var base := Vector3(-14, 0, z)
		_modelo(M_PEDESTAL, Transform3D(Basis(), base))
		var suporte := Node3D.new()
		suporte.position = base + Vector3(0, 1.7, 0)
		if arma.modelo:
			var modelo := ModeloHQ.pintado(arma.modelo)
			modelo.scale = Vector3.ONE * 1.3
			modelo.position = Vector3(-0.4, 0, 0) * 1.3
			suporte.add_child(modelo)
		var material := ModeloHQ.material(arma.cor, true, 2.0)
		for parte in ([] if arma.modelo else Arma.formas(arma.id)):
			var malha := MeshInstance3D.new()
			malha.mesh = parte[0]
			malha.transform = parte[1].scaled(Vector3(1.6, 1.6, 1.6))
			malha.transform.origin -= Vector3(0.6, 0, 0)
			malha.material_override = material
			suporte.add_child(malha)
		_estacoes.add_child(suporte)
		var giro := suporte.create_tween().set_loops()
		giro.tween_property(suporte, "rotation:y", TAU, 6.0).from(0.0)
		var nome := Label3D.new()
		nome.text = arma.nome
		nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nome.font_size = 44
		nome.outline_size = 12
		nome.modulate = Color(0.79, 0.78, 0.75)
		nome.outline_modulate = Color(0.05, 0.05, 0.07)
		nome.position = base + Vector3(0, 2.5, 0)
		_estacoes.add_child(nome)
		var botao := _botao(base + Vector3(1.0, 0, 0), "F · pegar " + arma.nome, func() -> void: heroi.pegar_arma(arma))
		botao.name = "Arma_%s" % arma.id
		botao.perto_mudou.connect(func(dentro: bool) -> void: _mostrar_ficha(dentro, arma, botao))


## Os altares das magias (sudoeste): uma por vez, usada com F.
func _construir_magias() -> void:
	_placa(Vector3(-MEIO + 0.7, 5.0, 14), "MAGIAS", PI / 2)
	for i in MAGIAS.size():
		var magia: Magia = MAGIAS[i]
		# Duas colunas de três altares.
		var base := Vector3(-14.0 - (i / 3) * 3.5, 0, 13 + (i % 3) * 3.0)
		caixa(base + Vector3(0, 0.45, 0), Vector3(0.9, 0.9, 0.9), MAT_MOVEL)
		var luz := MeshInstance3D.new()
		var bola := SphereMesh.new()
		bola.radius = 0.25
		bola.height = 0.5
		luz.mesh = bola
		luz.material_override = ModeloHQ.material(magia.cor, true, 2.0)
		luz.position = base + Vector3(0, 1.6, 0)
		_estacoes.add_child(luz)
		var sobe := luz.create_tween().set_loops()
		sobe.tween_property(luz, "position:y", 1.9, 1.2).set_trans(Tween.TRANS_SINE)
		sobe.tween_property(luz, "position:y", 1.6, 1.2).set_trans(Tween.TRANS_SINE)
		var nome := Label3D.new()
		nome.text = magia.nome
		nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nome.font_size = 44
		nome.outline_size = 12
		nome.modulate = Color(0.79, 0.78, 0.75)
		nome.outline_modulate = Color(0.05, 0.05, 0.07)
		nome.position = base + Vector3(0, 2.5, 0)
		_estacoes.add_child(nome)
		var botao := _botao(base + Vector3(1.0, 0, 0), "F · aprender " + magia.nome, func() -> void: heroi.equipar_magia(magia))
		botao.name = "Magia_%s" % magia.id
		botao.perto_mudou.connect(func(dentro: bool) -> void: _mostrar_ficha_magia(dentro, magia, botao))


func _construir_itens() -> void:
	_placa(Vector3(MEIO - 0.7, 5.0, 12), "ITENS (leve 3)", -PI / 2)
	for i in ITENS.size():
		var item: Item = ITENS[i]
		var base := Vector3(17.5, 0, 4.5 + i * 1.95)
		caixa(base + Vector3(0, 0.4, 0), Vector3(0.7, 0.8, 0.7), MAT_MOVEL)
		var objeto := ModeloHQ.pintado(item.modelo) if item.modelo else _forma_do_item(item)
		objeto.position = base + Vector3(0, 1.35, 0)
		_estacoes.add_child(objeto)
		var gira := objeto.create_tween().set_loops()
		gira.tween_property(objeto, "rotation:y", TAU, 4.0).from(0.0)
		var nome := Label3D.new()
		nome.text = item.nome + (" (mágico)" if item.ativo else "")
		nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nome.font_size = 36
		nome.outline_size = 10
		nome.modulate = item.cor.lerp(Color(0.9, 0.88, 0.84), 0.5)
		nome.outline_modulate = Color(0.05, 0.05, 0.07)
		nome.position = base + Vector3(0, 2.15, 0)
		_estacoes.add_child(nome)
		var botao := _botao(base + Vector3(-1.0, 0, 0), "F · levar " + item.nome,
			func() -> void: heroi.bolsa.pegar(item), Vector3(1.6, 3.0, 1.7))
		botao.name = "Item_%s" % item.id
		botao.perto_mudou.connect(func(dentro: bool) -> void: _mostrar_ficha_item(dentro, item, botao))


## Forma provisória de cada item, até os modelos do pedido A11.
func _forma_do_item(item: Item) -> Node3D:
	var raiz := Node3D.new()
	var partes: Array = []
	match item.id:
		&"ampulheta":
			var c1 := CylinderMesh.new(); c1.top_radius = 0.0; c1.bottom_radius = 0.16; c1.height = 0.22
			var c2 := CylinderMesh.new(); c2.top_radius = 0.16; c2.bottom_radius = 0.0; c2.height = 0.22
			partes = [[c1, Vector3(0, 0.11, 0)], [c2, Vector3(0, -0.11, 0)]]
		&"espelho":
			var b := BoxMesh.new(); b.size = Vector3(0.3, 0.42, 0.04)
			partes = [[b, Vector3.ZERO]]
		&"frasco":
			var corpo := SphereMesh.new(); corpo.radius = 0.15; corpo.height = 0.3
			var gargalo := CylinderMesh.new(); gargalo.top_radius = 0.05; gargalo.bottom_radius = 0.05; gargalo.height = 0.14
			partes = [[corpo, Vector3.ZERO], [gargalo, Vector3(0, 0.18, 0)]]
		&"coracao":
			var esf := SphereMesh.new(); esf.radius = 0.18; esf.height = 0.36
			partes = [[esf, Vector3.ZERO]]
		&"dente":
			var cone := CylinderMesh.new(); cone.top_radius = 0.0; cone.bottom_radius = 0.09; cone.height = 0.36
			partes = [[cone, Vector3.ZERO]]
		&"botas":
			var cano := BoxMesh.new(); cano.size = Vector3(0.14, 0.3, 0.14)
			var pe := BoxMesh.new(); pe.size = Vector3(0.3, 0.1, 0.14)
			partes = [[cano, Vector3(-0.08, 0.1, 0)], [pe, Vector3(0, -0.08, 0)]]
		&"pedra_trovao":
			var pedra := SphereMesh.new(); pedra.radius = 0.17; pedra.height = 0.3; pedra.radial_segments = 6; pedra.rings = 3
			partes = [[pedra, Vector3.ZERO]]
		&"lamina_eco":
			var lam := BoxMesh.new(); lam.size = Vector3(0.05, 0.5, 0.12)
			partes = [[lam, Vector3.ZERO]]
		_:
			var toro := TorusMesh.new(); toro.inner_radius = 0.1; toro.outer_radius = 0.16
			partes = [[toro, Vector3.ZERO]]
	for p in partes:
		var m := MeshInstance3D.new()
		m.mesh = p[0]
		m.position = p[1]
		m.material_override = ModeloHQ.material(item.cor, true, 2.0)
		raiz.add_child(m)
	if item.id == &"anel":
		raiz.rotation.x = PI / 2
	return raiz


func _construir_ringue() -> void:
	_placa(Vector3(0, 4.0, -MEIO + 0.7), "RINGUE")
	var boneco := Combatente.new()
	boneco.name = "Boneco"
	boneco.ia = false
	boneco.modelo = null  # o boneco de treino segue de cápsula
	boneco.imortal = true
	boneco.cor = Color(0.5, 0.45, 0.36)
	boneco.position = Vector3(0, 0.1, -6)
	_inimigos.add_child(boneco)
	boneco.virar_para(Vector3.BACK)
	_botao(Vector3(5, 0, -4), "F · chamar 1 inimigo", func() -> void: chamar(1)).name = "Chamar1"
	_botao(Vector3(8, 0, -4), "F · chamar 3 inimigos", func() -> void: chamar(3)).name = "Chamar3"
	_botao(Vector3(-5, 0, -4), "F · encher a Lembrança (testar a X)",
		func() -> void: heroi.habilidades.ganhar(Habilidades.LEMBRANCA_MAX)).name = "Lembranca"
	_modelo(M_PAPEL, Transform3D(Basis(), Vector3(5, 0, -5.2)))
	_modelo(M_PAPEL, Transform3D(Basis(Vector3.UP, 0.6), Vector3(8, 0, -5.2)))


## Chama inimigos no fundo do ringue.
func chamar(quantos: int) -> Array[Combatente]:
	var novos: Array[Combatente] = []
	for i in quantos:
		if _inimigos.get_child_count() > MAX_INIMIGOS:
			break
		var inimigo := Combatente.new()
		inimigo.position = Vector3(-4.0 + i * 4.0 + randf_range(-0.5, 0.5), 0.2, -16)
		_inimigos.add_child(inimigo)
		inimigo.virar_para(Vector3.BACK)
		novos.append(inimigo)
	return novos


func _construir_escalada() -> void:
	_placa(Vector3(MEIO - 0.7, 5.5, -4), "ESCALADA", -PI / 2)
	# Degraus de 1 m: cada um dá para subir com um pulo.
	var degraus := [
		[Vector3(12, 0.5, -6), Vector3(3, 1, 3)],
		[Vector3(15, 1.0, -6), Vector3(3, 2, 3)],
		[Vector3(18, 1.5, -6), Vector3(3, 3, 3)],
		[Vector3(18, 2.0, -10), Vector3(3, 4, 5)],
		[Vector3(14, 2.0, -13), Vector3(5, 0.4, 2)],
	]
	for d in degraus:
		caixa(d[0], d[1], MAT_MOVEL)
	# Arquivos e balcões soltos, para pular entre eles.
	_modelo(M_ARQUIVO, Transform3D(Basis(), Vector3(9.5, 0, -2)))
	_modelo(M_ARQUIVO, Transform3D(Basis(), Vector3(10.2, 0, -2)))
	caixa(Vector3(9.85, 0.7, -2), Vector3(1.2, 1.4, 0.6), MAT_MOVEL, true).visible = false
	_modelo(M_BALCAO, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(13, 0, 2)))
	caixa(Vector3(13, 0.55, 2), Vector3(0.8, 1.1, 3), MAT_MOVEL, true).visible = false
	_modelo(M_ESTANTE, Transform3D(Basis(), Vector3(18, 4.0, -12)))
	_modelo(M_LANTERNA, Transform3D(Basis(), Vector3(14, 4.6, -13)))


func _construir_tunel() -> void:
	_placa(Vector3(10, 3.2, 12), "DESLIZE (C)", PI)
	# Paredes dos lados e uma viga baixa: em pé não passa.
	caixa(Vector3(8.5, 1.5, 14), Vector3(0.6, 3.0, 4.0), MAT_MOVEL)
	caixa(Vector3(11.5, 1.5, 14), Vector3(0.6, 3.0, 4.0), MAT_MOVEL)
	caixa(Vector3(10, 2.05, 14), Vector3(2.4, 1.9, 4.0), MAT_MOVEL)


# ---------- HUD ----------

func _montar_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	var fundo_vida := ColorRect.new()
	fundo_vida.color = Color(0.05, 0.05, 0.07, 0.8)
	fundo_vida.position = Vector2(24, 24)
	fundo_vida.size = Vector2(260, 18)
	hud.add_child(fundo_vida)
	_vida_barra = ColorRect.new()
	_vida_barra.color = Color(0.75, 0.32, 0.28)
	_vida_barra.position = Vector2(27, 27)
	_vida_barra.size = Vector2(254, 12)
	hud.add_child(_vida_barra)
	_vida_texto = _rotulo(hud, Vector2(24, 44), 16)
	_arma_texto = _rotulo(hud, Vector2(24, 70), 18)
	_magia_texto = _rotulo(hud, Vector2(24, 96), 18)
	_magia_barra = ColorRect.new()
	_magia_barra.color = Color(0.88, 0.69, 0.29)
	_magia_barra.position = Vector2(24, 124)
	_magia_barra.size = Vector2(0, 5)
	hud.add_child(_magia_barra)
	_ficha_heroi = _rotulo(hud, Vector2(24, 134), 15)
	# HUD limpo: só a vida, a Lembrança, as armas e as habilidades.
	for l in [_vida_texto, _arma_texto, _magia_texto, _magia_barra, _ficha_heroi]:
		l.visible = false
	if COM_ITENS:
		_montar_espacos(hud)
	_montar_cartoes(hud)
	_barra_habilidades = BarraHabilidades.new(heroi)
	_barra_habilidades.anchor_left = 0.5
	_barra_habilidades.anchor_right = 0.5
	_barra_habilidades.anchor_top = 1.0
	_barra_habilidades.anchor_bottom = 1.0
	_barra_habilidades.offset_left = -260
	_barra_habilidades.offset_right = 260
	_barra_habilidades.offset_top = -190
	_barra_habilidades.offset_bottom = -70
	_barra_habilidades.alignment = BoxContainer.ALIGNMENT_CENTER
	hud.add_child(_barra_habilidades)
	# A Lembrança, logo embaixo da vida (enche golpeando; a suprema gasta).
	var fundo_l := ColorRect.new()
	fundo_l.color = Color(0.05, 0.05, 0.07, 0.8)
	fundo_l.position = Vector2(24, 18)
	fundo_l.size = Vector2(260, 5)
	hud.add_child(fundo_l)
	_lembranca_barra = ColorRect.new()
	_lembranca_barra.color = Color(0.93, 0.91, 0.87)
	_lembranca_barra.position = Vector2(24, 18)
	_lembranca_barra.size = Vector2(0, 5)
	hud.add_child(_lembranca_barra)
	_golpe = _rotulo(hud, Vector2(0, 0), 34)
	_centrar(_golpe, 0.0, 90, 600)
	_golpe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo = _rotulo(hud, Vector2(0, 0), 26)
	_centrar(_combo, 0.0, 140, 600)
	_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mira = _rotulo(hud, Vector2.ZERO, 28)
	_mira.text = "+"
	_centrar(_mira, 0.5, -22, 40)
	_mira.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ficha = _rotulo(hud, Vector2.ZERO, 18)
	_centrar(_ficha, 1.0, -190, 760)
	_ficha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ficha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ficha.visible = false
	_ajuda = _rotulo(hud, Vector2.ZERO, 15)
	_ajuda.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_ajuda.offset_left = 24
	_ajuda.offset_right = -24
	_ajuda.offset_top = -60
	_ajuda.offset_bottom = -12
	_ajuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ajuda.text = CONTROLES
	_ajuda.visible = false
	var dica := _rotulo(hud, Vector2.ZERO, 14)
	dica.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dica.offset_left = -170
	dica.offset_top = -34
	dica.text = "F1 · controles"
	dica.modulate = Color(1, 1, 1, 0.6)
	_aviso_mouse = _rotulo(hud, Vector2.ZERO, 22)
	_centrar(_aviso_mouse, 0.5, 30, 700)
	_aviso_mouse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso_mouse.text = "Clique na tela para controlar a câmera com o mouse"


## Centraliza um rótulo na horizontal, a uma altura da âncora (0 topo, 0,5 meio, 1 base).
func _centrar(l: Label, ancora: float, y: float, largura: float) -> void:
	l.anchor_left = 0.5
	l.anchor_right = 0.5
	l.anchor_top = ancora
	l.anchor_bottom = ancora
	l.offset_left = -largura * 0.5
	l.offset_right = largura * 0.5
	l.offset_top = y
	l.offset_bottom = y + 40


func _rotulo(hud: CanvasLayer, onde: Vector2, tamanho: int) -> Label:
	var l := Label.new()
	l.position = onde
	l.add_theme_font_size_override(&"font_size", tamanho)
	l.add_theme_color_override(&"font_color", Color(0.79, 0.78, 0.75))
	l.add_theme_color_override(&"font_outline_color", Color(0.05, 0.05, 0.07))
	l.add_theme_constant_override(&"outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(l)
	return l


func _atualizar_vida() -> void:
	_vida_barra.size.x = 254.0 * heroi.vida / heroi.vida_maxima
	_vida_texto.text = "Vida %d/%d" % [heroi.vida, heroi.vida_maxima]


## Os cartões das duas armas, embaixo à esquerda: a da mão grande, a das costas menor.
func _montar_cartoes(hud: CanvasLayer) -> void:
	_cartao_mao = CartaoArma.new(true, Vector2(150, 118))
	_cartao_costas = CartaoArma.new(false, Vector2(112, 90))
	for c in [_cartao_mao, _cartao_costas]:
		c.anchor_top = 1.0
		c.anchor_bottom = 1.0
		hud.add_child(c)
	_cartao_mao.offset_left = 24
	_cartao_mao.offset_top = -76 - 118
	_cartao_mao.offset_right = 24 + 150
	_cartao_mao.offset_bottom = -76
	_cartao_costas.offset_left = 184
	_cartao_costas.offset_top = -76 - 90
	_cartao_costas.offset_right = 184 + 112
	_cartao_costas.offset_bottom = -76


func _atualizar_arma() -> void:
	var a := heroi.arma
	_arma_texto.text = ("%s · %s" % [a.nome, a.jeito]) if a else "Mãos vazias"
	var reserva := heroi.arma_reserva()
	if _cartao_mao:
		_cartao_mao.mostrar(a, str(heroi.arma_ativa + 1), "NA MÃO")
		_cartao_costas.mostrar(reserva, str(2 - heroi.arma_ativa), "NAS COSTAS · rodinha" if reserva else "pegue outra arma")
	var m: Magia = heroi.magia
	_magia_texto.text = ("F · %s" % m.nome) if m else "F · sem magia (pegue uma nos altares)"


func _mostrar_ficha(dentro: bool, arma: Arma, botao: Botao) -> void:
	if dentro:
		_ficha_dono = botao
		_ficha.text = "%s\n%s\nComo testar: %s" % [arma.nome.to_upper(), arma.jeito, arma.como_testar]
		_ficha.visible = true
	elif _ficha_dono == botao:
		_ficha.visible = false


func _mostrar_ficha_magia(dentro: bool, magia: Magia, botao: Botao) -> void:
	if dentro:
		_ficha_dono = botao
		_ficha.text = "%s (magia, F)\n%s\nComo testar: %s" % [magia.nome.to_upper(), magia.jeito, magia.como_testar]
		_ficha.visible = true
	elif _ficha_dono == botao:
		_ficha.visible = false


## Os três espaços de item, no canto de baixo à direita.
func _montar_espacos(hud: CanvasLayer) -> void:
	for i in Bolsa.ESPACOS:
		var caixa_ := Panel.new()
		caixa_.anchor_left = 1.0
		caixa_.anchor_right = 1.0
		caixa_.anchor_top = 1.0
		caixa_.anchor_bottom = 1.0
		caixa_.offset_left = -96.0 * (Bolsa.ESPACOS - i) - 16.0
		caixa_.offset_right = caixa_.offset_left + 86.0
		caixa_.offset_top = -170.0
		caixa_.offset_bottom = -84.0
		caixa_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var estilo := StyleBoxFlat.new()
		estilo.bg_color = Color(0.05, 0.05, 0.07, 0.75)
		estilo.border_color = Color(0.45, 0.43, 0.5)
		estilo.set_border_width_all(2)
		caixa_.add_theme_stylebox_override(&"panel", estilo)
		hud.add_child(caixa_)
		var cor_ := ColorRect.new()
		cor_.position = Vector2(8, 8)
		cor_.size = Vector2(70, 40)
		cor_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa_.add_child(cor_)
		var sombra := ColorRect.new()
		sombra.color = Color(0, 0, 0, 0.65)
		sombra.position = Vector2(8, 8)
		sombra.size = Vector2(70, 0)
		sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa_.add_child(sombra)
		var tecla := Label.new()
		tecla.position = Vector2(6, 2)
		tecla.text = str(i + 3)
		tecla.add_theme_font_size_override(&"font_size", 16)
		tecla.add_theme_color_override(&"font_outline_color", Color(0.05, 0.05, 0.07))
		tecla.add_theme_constant_override(&"outline_size", 6)
		caixa_.add_child(tecla)
		var nome := Label.new()
		nome.position = Vector2(4, 50)
		nome.size = Vector2(78, 34)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nome.add_theme_font_size_override(&"font_size", 11)
		nome.add_theme_color_override(&"font_color", Color(0.79, 0.78, 0.75))
		caixa_.add_child(nome)
		var cargas := Label.new()
		cargas.position = Vector2(56, 26)
		cargas.add_theme_font_size_override(&"font_size", 15)
		cargas.add_theme_color_override(&"font_outline_color", Color(0.05, 0.05, 0.07))
		cargas.add_theme_constant_override(&"outline_size", 6)
		caixa_.add_child(cargas)
		_espacos.append({"cor": cor_, "sombra": sombra, "nome": nome, "cargas": cargas, "borda": estilo})


func _atualizar_itens() -> void:
	for i in _espacos.size():
		var e := _espacos[i]
		var item: Item = heroi.bolsa.itens[i]
		(e["cor"] as ColorRect).color = item.cor if item else Color(0.15, 0.15, 0.18)
		(e["nome"] as Label).text = item.nome if item else "vazio"
		(e["borda"] as StyleBoxFlat).border_color = Color(0.88, 0.69, 0.29) if item and item.ativo else Color(0.45, 0.43, 0.5)
	var f := heroi.bolsa.ficha()
	var magia_txt := "" if is_equal_approx(f["magia"], 1.0) else " · Magia %d%% mais rápida" % roundi((1.0 - f["magia"]) * 100.0)
	_ficha_heroi.text = "Vida %d · Velocidade %.1f · Dash ×%d%s" % [f["vida"], f["velocidade"], f["dashes"], magia_txt]
	_atualizar_vida()


func _atualizar_recargas() -> void:
	for i in _espacos.size():
		var e := _espacos[i]
		var item: Item = heroi.bolsa.itens[i]
		(e["sombra"] as ColorRect).size.y = 40.0 * heroi.bolsa.recarga(i)
		(e["cargas"] as Label).text = str(heroi.bolsa.cargas(i)) if item and item.cargas > 0 else ""


func _mostrar_ficha_item(dentro: bool, item: Item, botao: Botao) -> void:
	if dentro:
		_ficha_dono = botao
		var tipo := "item mágico, teclas 3 a 5" if item.ativo else "item"
		_ficha.text = "%s (%s)\n%s\n%s Como testar: %s" % [item.nome.to_upper(), tipo, item.efeito, item.lore, item.como_testar]
		_ficha.visible = true
	elif _ficha_dono == botao:
		_ficha.visible = false


func _ao_acertar(nome: String, _tipo: StringName) -> void:
	_golpe.text = nome
	_golpe.modulate.a = 1.0
	if _tween_golpe:
		_tween_golpe.kill()
	_tween_golpe = create_tween()
	_tween_golpe.tween_interval(0.6)
	_tween_golpe.tween_property(_golpe, "modulate:a", 0.0, 0.3)


func _atualizar_combo(delta: float) -> void:
	_tempo_agora -= delta
	var passo := heroi.passo_do_combo()
	if heroi.final_pausado_pronto() or _tempo_agora > 0.0 and passo == 2:
		_combo.text = "1 · 2 · AGORA!"
		_combo.modulate = Color(0.88, 0.69, 0.29)
	elif passo > 0:
		_combo.text = ["", "1", "1 · 2", "1 · 2 · 3"][passo]
		_combo.modulate = Color(0.79, 0.78, 0.75)
	else:
		_combo.text = ""

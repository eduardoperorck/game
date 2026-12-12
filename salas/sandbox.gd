extends Sala
## O sandbox: o guichê do Purgatório, uma sala só para testar as mecânicas.
##
## O caminho é um trilho que curva para o fundo e volta. Ao longo dele:
## 1. Arsenal (balcão): pegar uma arma, pôr e tirar relíquias.
## 2. Ringue: boneco de treino, chamar corretores e arquivistas, estante que cai.
## 3. Pista (no fundo): troca de faixa, plataformas finas, pulo de parede.
## 4. Volta: deslizar por baixo e atravessar os pregos no pogo.
##
## O cenário é montado aqui, em código, com formas simples. A arte de verdade
## vem do pedido A3 (arte/pedidos/a3-guiche-purgatorio.md).

const ARMAS := [
	preload("res://dados/armas/chave.tres"),
	preload("res://dados/armas/carimbo.tres"),
	preload("res://dados/armas/relogio.tres"),
	preload("res://dados/armas/grampeador.tres"),
]
const RELIQUIAS := [
	preload("res://dados/reliquias/botao.tres"),
	preload("res://dados/reliquias/bilhete.tres"),
	preload("res://dados/reliquias/ponteiro.tres"),
	preload("res://dados/reliquias/lacre.tres"),
	preload("res://dados/reliquias/luva.tres"),
	preload("res://dados/reliquias/sabao.tres"),
]
const CORRETOR := preload("res://inimigos/corretor/corretor.tscn")
const ARQUIVISTA := preload("res://inimigos/corretor/arquivista.tscn")
const MAT_CHAO := preload("res://visual/materiais/chao.tres")
const MAT_FUNDO := preload("res://visual/materiais/fundo.tres")
const MAT_MOVEL := preload("res://visual/materiais/movel.tres")
const MAT_PAPEL := preload("res://visual/materiais/papel.tres")

## Metade da largura do chão, em metros (as três faixas e uma folga).
const MEIA_LARGURA := 3.2
## Onde fica a parede das persianas, atrás da faixa do fundo.
const PAREDE := -3.6
const MAX_INIMIGOS := 4

var trilho: Trilho
var _ultimo_golpe := ""
var _tween_golpe: Tween
var _ficha: PanelContainer
var _ficha_texto: Label
## O botão cuja ficha está na tela.
var _ficha_dono: Botao
var _caderno: PanelContainer
var _caderno_texto: Label
var _combo: Label
var _tempo_agora := 0.0

@onready var _cenario: Node3D = $Cenario
@onready var _estacoes: Node3D = $Estacoes
@onready var _inimigos: Node3D = $Inimigos
@onready var _equipamento: Label = %Equipamento
@onready var _golpe_hud: Label = %Golpe
@onready var _depurar: Label = %Depurar


func _ready() -> void:
	Memoria.reiniciar()
	trilho = $Trilho
	_construir_chao_e_paredes()
	_construir_arsenal()
	_construir_ringue()
	_construir_pista()
	_construir_volta()
	super._ready()
	protagonista.arma_mudou.connect(func(_a: Arma) -> void: _atualizar_equipamento())
	protagonista.reliquias_mudaram.connect(func(_r: Array[Reliquia]) -> void: _atualizar_equipamento())
	protagonista.golpe_acertou.connect(_ao_acertar_golpe)
	protagonista.faixa_mudou.connect(_ao_mudar_faixa)
	Habitos.nivel_subiu.connect(_ao_subir_habito)
	protagonista.final_pronto.connect(func() -> void: _tempo_agora = 0.6)
	_montar_hud()
	_atualizar_equipamento()
	_golpe_hud.text = ""
	_mostrar("Chegue perto das armas no balcão para ler a ficha. Tab: caderno de golpes.", 6.0)


func _process(delta: float) -> void:
	if _depurar.visible:
		_atualizar_painel()
	if Input.is_action_just_pressed(&"caderno"):
		_caderno.visible = not _caderno.visible
	if _caderno.visible:
		_atualizar_caderno()
	_atualizar_combo(delta)


func _unhandled_input(evento: InputEvent) -> void:
	super._unhandled_input(evento)
	if evento.is_action_pressed(&"depurar"):
		_depurar.visible = not _depurar.visible
	if not _depurar.visible or not (evento is InputEventKey) or not evento.pressed or evento.echo:
		return
	match (evento as InputEventKey).physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			protagonista.equipar_arma(ARMAS[(evento as InputEventKey).physical_keycode - KEY_1])
		KEY_0:
			protagonista.equipar_arma(null)
		KEY_H:
			if _ultimo_golpe != "":
				Habitos.registrar(_ultimo_golpe, 50)
		KEY_V:
			protagonista.restaurar_vida()


# ---------- Montagem do cenário ----------

## A distância no trilho de um ponto do mundo (x e z no chão).
func s_de(x: float, z: float = 0.0) -> float:
	return trilho.offset_de(Vector3(x, 0.0, z))


## Uma caixa alinhada ao trilho: de s0 a s1, centrada numa distância lateral
## (em metros, + é a frente), da altura y0 a y1. Com colisão, vira chão ou parede.
func caixa(s0: float, s1: float, lado: float, largura: float, y0: float, y1: float,
		material: Material, colisao: bool = true, pai: Node3D = null) -> Node3D:
	var meio := (s0 + s1) * 0.5
	var tamanho := Vector3(absf(s1 - s0), y1 - y0, largura)
	var t := trilho.transform_em(meio, 0.0, (y0 + y1) * 0.5)
	t.origin += trilho.normal(meio) * lado
	var no: Node3D
	if colisao:
		var corpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		var caixa_forma := BoxShape3D.new()
		caixa_forma.size = tamanho
		forma.shape = caixa_forma
		corpo.add_child(forma)
		no = corpo
	else:
		no = Node3D.new()
	var malha := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = tamanho
	malha.mesh = box
	malha.material_override = material
	no.add_child(malha)
	no.transform = t
	(pai if pai else _cenario).add_child(no)
	return no


## Uma faixa contínua ao longo do trilho inteiro (chão, saia, parede).
## Cada ponto: [lado, altura]. Devolve a malha.
func _fita(a: Vector2, b: Vector2, material: Material, colisao: bool = false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var total := trilho.comprimento()
	var passo := 0.5
	var s := 0.0
	var anterior: Array[Vector3] = []
	while s <= total + 0.01:
		var base := trilho.ponto(s, 0.0)
		var n := trilho.normal(s)
		var pa := base + n * a.x + Vector3.UP * a.y
		var pb := base + n * b.x + Vector3.UP * b.y
		if not anterior.is_empty():
			for v: Vector3 in [anterior[0], pa, anterior[1], anterior[1], pa, pb]:
				st.add_vertex(v)
		anterior = [pa, pb]
		s += passo
	st.generate_normals()
	var malha := MeshInstance3D.new()
	malha.mesh = st.commit()
	malha.material_override = material
	_cenario.add_child(malha)
	if colisao:
		var corpo := StaticBody3D.new()
		var forma := CollisionShape3D.new()
		forma.shape = malha.mesh.create_trimesh_shape()
		(forma.shape as ConcavePolygonShape3D).backface_collision = true
		corpo.add_child(forma)
		_cenario.add_child(corpo)
	return malha


func _construir_chao_e_paredes() -> void:
	# Chão de ladrilhos e a borda da frente (o que a câmera vê do piso).
	_fita(Vector2(-MEIA_LARGURA - 0.6, 0.0), Vector2(MEIA_LARGURA, 0.0), MAT_CHAO, true)
	_fita(Vector2(MEIA_LARGURA, 0.0), Vector2(MEIA_LARGURA, -4.0), MAT_CHAO)
	# A parede das persianas do guichê, com as lâminas.
	_fita(Vector2(PAREDE, 0.0), Vector2(PAREDE, 9.0), MAT_FUNDO)
	var y := 1.4
	while y < 8.6:
		_fita(Vector2(PAREDE + 0.05, y), Vector2(PAREDE + 0.05, y + 0.06), MAT_MOVEL)
		y += 0.45
	# Como na pintura do GPT (a2_purgatorio.png): pilares entre as portas de
	# enrolar e o piso de ladrilho, com rejunte escuro.
	var total_s := trilho.comprimento()
	var sp := 2.0
	while sp < total_s:
		caixa(sp, sp + 0.7, PAREDE + 0.25, 0.5, 0.0, 9.0, MAT_MOVEL, false)
		sp += 7.0
	sp = 0.0
	while sp < total_s:
		caixa(sp, sp + 0.04, -0.3, MEIA_LARGURA * 2.0 + 0.6, 0.0, 0.012, MAT_FUNDO, false)
		sp += 1.6
	for lado in [-2.4, -0.8, 0.8, 2.4]:
		_fita(Vector2(lado - 0.02, 0.012), Vector2(lado + 0.02, 0.012), MAT_FUNDO)
	# As pontas do caminho são paredes.
	var total := trilho.comprimento()
	caixa(-1.0, 0.0, 0.0, MEIA_LARGURA * 2.0, 0.0, 9.0, MAT_FUNDO)
	caixa(total, total + 1.0, 0.0, MEIA_LARGURA * 2.0, 0.0, 9.0, MAT_FUNDO)


func _placa(s: float, texto: String, altura: float = 4.9) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = 120
	rotulo.outline_size = 24
	rotulo.modulate = Color(0.79, 0.78, 0.75)
	rotulo.outline_modulate = Color(0.05, 0.05, 0.07)
	rotulo.transform = trilho.transform_em(s, 0.0, altura)
	rotulo.transform.origin += trilho.normal(s) * (PAREDE + 0.6)
	_cenario.add_child(rotulo)


func _aviso_no_chao(s: float, texto: String) -> void:
	var rotulo := Label3D.new()
	rotulo.text = texto
	rotulo.font_size = 48
	rotulo.outline_size = 12
	rotulo.modulate = Color(0.88, 0.69, 0.29)
	rotulo.outline_modulate = Color(0.05, 0.05, 0.07)
	rotulo.transform = trilho.transform_em(s, 0.0, 3.4)
	rotulo.transform.origin += trilho.normal(s) * (PAREDE + 0.6)
	_cenario.add_child(rotulo)


func _botao(s: float, aviso: String, ao_apertar: Callable) -> Botao:
	var botao := Botao.new()
	botao.aviso = aviso
	var forma := CollisionShape3D.new()
	var caixa_forma := BoxShape3D.new()
	caixa_forma.size = Vector3(1.6, 3.0, MEIA_LARGURA * 2.0)
	forma.shape = caixa_forma
	forma.position.y = 1.5
	botao.add_child(forma)
	botao.transform = trilho.transform_em(s)
	_estacoes.add_child(botao)
	if ao_apertar.is_valid():
		botao.apertado.connect(ao_apertar)
	return botao


## Um objeto exposto sobre o balcão (arma ou relíquia), girando devagar.
func _exposto(s: float, partes: Array, cor: Color) -> Node3D:
	var suporte := Node3D.new()
	suporte.transform = trilho.transform_em(s, 0.0, 1.75)
	suporte.transform.origin += trilho.normal(s) * -2.7
	var material := StandardMaterial3D.new()
	material.albedo_color = cor
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for parte in partes:
		var malha := MeshInstance3D.new()
		malha.mesh = parte[0]
		malha.transform = parte[1].scaled(Vector3(1.8, 1.8, 1.8))
		malha.material_override = material
		suporte.add_child(malha)
	_estacoes.add_child(suporte)
	var giro := suporte.create_tween().set_loops()
	giro.tween_property(suporte, "rotation:y", suporte.rotation.y + TAU, 6.0).from(suporte.rotation.y)
	return suporte


func _construir_arsenal() -> void:
	var s0 := s_de(-15.0)
	var s1 := s_de(10.0)
	_placa(s_de(-6.0), "1 · ARSENAL")
	# O balcão do guichê, com papéis e um carimbo em cima.
	caixa(s0, s1, -2.7, 1.0, 0.0, 1.1, MAT_MOVEL, false)
	caixa(s_de(8.6), s_de(9.4), -2.7, 0.6, 1.1, 1.4, MAT_PAPEL, false)
	# Arquivos de gaveta nas pontas e postes de fila na frente.
	caixa(s_de(-15.5), s_de(-14.2), -2.6, 1.2, 0.0, 3.2, MAT_MOVEL, false)
	caixa(s_de(10.4), s_de(11.8), -2.6, 1.2, 0.0, 3.2, MAT_MOVEL, false)
	# Pedestais de fila com a fita, na frente do balcão.
	var fita := StandardMaterial3D.new()
	fita.albedo_color = Color(0.36, 0.2, 0.22)
	fita.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var postes := [-13.0, -9.0, -5.0, -1.0, 3.0, 7.0]
	for i in postes.size():
		var x: float = postes[i]
		caixa(s_de(x - 0.08), s_de(x + 0.08), 2.6, 0.16, 0.0, 1.0, MAT_MOVEL, false)
		caixa(s_de(x - 0.16), s_de(x + 0.16), 2.6, 0.32, 0.0, 0.05, MAT_MOVEL, false)
		if i + 1 < postes.size():
			caixa(s_de(x + 0.08), s_de(postes[i + 1] - 0.08), 2.6, 0.04, 0.86, 0.94, fita, false)
	# O carimbo e a pilha de papel em cima do balcão, como na pintura.
	caixa(s_de(9.6), s_de(9.9), -2.7, 0.25, 1.1, 1.18, MAT_MOVEL, false)
	caixa(s_de(9.7), s_de(9.8), -2.7, 0.08, 1.18, 1.42, MAT_MOVEL, false)

	var xs := [-12.2, -10.2, -8.2, -6.2]
	for i in ARMAS.size():
		var arma: Arma = ARMAS[i]
		var s := s_de(xs[i])
		_exposto(s, Arma.formas(arma.id), arma.cor)
		var botao_arma := _botao(s, "E · pegar %s" % arma.nome.to_lower(), _pegar_arma.bind(arma))
		botao_arma.perto_mudou.connect(_mostrar_ficha.bind(_ficha_da_arma.bind(arma), botao_arma))
	_botao(s_de(-4.0), "E · largar a arma (mãos vazias)", _pegar_arma.bind(null))

	for i in RELIQUIAS.size():
		var reliquia: Reliquia = RELIQUIAS[i]
		var s := s_de(-1.5 + i * 1.9)
		var cubo := BoxMesh.new()
		cubo.size = Vector3(0.18, 0.18, 0.18)
		_exposto(s, [[cubo, Transform3D(Basis.from_euler(Vector3(0.6, 0.6, 0.0)), Vector3.ZERO)]], _cor_do_deus(reliquia.deus))
		var botao := _botao(s, "", Callable())
		botao.aviso = _aviso_reliquia(reliquia)
		botao.apertado.connect(_alternar_reliquia.bind(reliquia, botao))
		botao.perto_mudou.connect(_mostrar_ficha.bind(_ficha_da_reliquia.bind(reliquia), botao))

	_botao(s_de(-14.5), "E · ir para a fila (a abertura)", func() -> void:
		get_tree().change_scene_to_file("res://salas/prototipo.tscn"))


func _cor_do_deus(deus: String) -> Color:
	match deus:
		"O Destino": return Color(0.88, 0.69, 0.29)
		"A Honra": return Color(0.62, 0.3, 0.32)
		"A Lavadeira": return Color(0.45, 0.62, 0.7)
	return Color(0.79, 0.78, 0.75)


func _construir_ringue() -> void:
	_placa(s_de(24.0), "2 · RINGUE")
	var boneco := CORRETOR.instantiate() as Corretor
	boneco.ia = false
	boneco.imortal = true
	boneco.name = "Boneco"
	boneco.position = Vector3(20.0, 0.1, 0.0)
	_inimigos.add_child(boneco)
	_botao(s_de(14.0), "E · chamar um corretor", _chamar.bind(CORRETOR, 31.0))
	_botao(s_de(16.0), "E · chamar um arquivista", _chamar.bind(ARQUIVISTA, 34.0))
	# A estante: derrube com um golpe para prender quem estiver do outro lado.
	var estante := Estante.new()
	estante.transform = trilho.transform_em(s_de(26.0))
	estante.transform.origin += trilho.normal(s_de(26.0)) * -0.7
	var pivo := Node3D.new()
	pivo.name = "Pivo"
	estante.add_child(pivo)
	var corpo := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 3.2, 0.8)
	corpo.mesh = box
	corpo.position.y = 1.6
	corpo.material_override = MAT_MOVEL
	pivo.add_child(corpo)
	_estacoes.add_child(estante)
	_aviso_no_chao(s_de(26.0), "golpeie a estante")


func _construir_pista() -> void:
	var z := -10.0
	_placa(s_de(62.0, z), "3 · PISTA")
	# Troca de faixa: um arquivo bloqueia o meio. Fundo livre, frente com caixote.
	_zona_de_faixa(s_de(58.5, z), s_de(64.0, z))
	_aviso_no_chao(s_de(61.0, z), "W/S troca de faixa (em qualquer lugar)")
	caixa(s_de(67.0, z), s_de(69.0, z), 0.0, 1.3, 0.0, 3.4, MAT_MOVEL)
	caixa(s_de(67.0, z), s_de(69.0, z), 1.6, 1.3, 0.0, 1.0, MAT_PAPEL)
	_zona_de_faixa(s_de(71.0, z), s_de(76.0, z))
	# Plataformas finas: atravessa subindo; S + espaço desce.
	_plataforma_fina(s_de(79.5, z), s_de(83.0, z), 2.3)
	_plataforma_fina(s_de(83.5, z), s_de(87.0, z), 4.6)
	caixa(s_de(87.0, z), s_de(90.0, z), 0.0, MEIA_LARGURA * 2.0, 0.0, 6.6, MAT_MOVEL)
	_aviso_no_chao(s_de(81.0, z), "plataformas finas · S + espaço desce")
	# Pulo de parede: um pilar pendurado e um paredão.
	caixa(s_de(93.0, z), s_de(94.0, z), 0.0, MEIA_LARGURA * 2.0, 2.4, 11.0, MAT_MOVEL)
	caixa(s_de(97.0, z), s_de(103.0, z), 0.0, MEIA_LARGURA * 2.0, 0.0, 7.5, MAT_MOVEL)
	_aviso_no_chao(s_de(95.5, z), "pule entre as paredes")


func _zona_de_faixa(s0: float, s1: float) -> void:
	var zona := Area3D.new()
	zona.collision_layer = 0
	zona.collision_mask = 2
	zona.monitorable = false
	var forma := CollisionShape3D.new()
	var caixa_forma := BoxShape3D.new()
	caixa_forma.size = Vector3(absf(s1 - s0), 3.0, MEIA_LARGURA * 2.0)
	forma.shape = caixa_forma
	forma.position.y = 1.5
	zona.add_child(forma)
	zona.transform = trilho.transform_em((s0 + s1) * 0.5)
	_estacoes.add_child(zona)
	# Marcas amarelas no chão, uma por faixa.
	var marca := StandardMaterial3D.new()
	marca.albedo_color = Color(0.88, 0.69, 0.29)
	marca.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for f in [-1, 0, 1]:
		caixa(s0, s1, f * trilho.largura_faixa, 0.12, 0.0, 0.02, marca, false, _estacoes)


func _plataforma_fina(s0: float, s1: float, altura: float) -> void:
	var p := caixa(s0, s1, 0.0, MEIA_LARGURA * 2.0, altura - 0.15, altura, MAT_PAPEL)
	p.add_to_group(&"plataforma_fina")
	p.set_meta(&"topo", altura)


func _construir_volta() -> void:
	_placa(s_de(140.0), "4 · VOLTA")
	# Deslizar: um teto baixo demais para passar de pé.
	caixa(s_de(134.0), s_de(140.0), 0.0, MEIA_LARGURA * 2.0, 1.05, 4.2, MAT_MOVEL)
	_aviso_no_chao(s_de(131.0), "S + Shift: deslizar")
	# Pogo: pregos no chão e lanternas para quicar (S + J no ar).
	var s0 := s_de(147.0)
	var s1 := s_de(159.0)
	var pregos := Espinhos.new()
	pregos.retorno = Vector3(144.0, 0.5, 0.0)
	var forma := CollisionShape3D.new()
	var caixa_forma := BoxShape3D.new()
	caixa_forma.size = Vector3(s1 - s0, 0.5, MEIA_LARGURA * 2.0)
	forma.shape = caixa_forma
	forma.position.y = 0.25
	pregos.add_child(forma)
	pregos.transform = trilho.transform_em((s0 + s1) * 0.5)
	_estacoes.add_child(pregos)
	var x := 147.4
	while x < 159.0:
		caixa(s_de(x), s_de(x + 0.3), 0.0, MEIA_LARGURA * 2.0, 0.0, 0.35, MAT_PAPEL, false)
		x += 0.6
	for xl in [149.5, 152.6, 155.7]:
		var lanterna := Pogavel.new()
		lanterna.transform = trilho.transform_em(s_de(xl), 0.0, 2.7)
		var malha := MeshInstance3D.new()
		var esfera := SphereMesh.new()
		esfera.radius = 0.35
		esfera.height = 0.7
		malha.mesh = esfera
		malha.material_override = MAT_PAPEL
		lanterna.add_child(malha)
		_estacoes.add_child(lanterna)
		caixa(s_de(xl - 0.03), s_de(xl + 0.03), 0.0, 0.06, 3.05, 9.0, MAT_MOVEL, false, _estacoes)
	_aviso_no_chao(s_de(145.5), "S + J no ar: quicar nas lanternas")
	_placa(s_de(166.0), "FIM · R recomeça")


# ---------- O que acontece ----------

func _pegar_arma(arma: Arma) -> void:
	protagonista.equipar_arma(arma)
	if arma == null:
		_mostrar("Mãos vazias.", 2.5)
	else:
		_mostrar("Pegou %s. %s" % [arma.nome.to_lower(), arma.jeito], 5.0)


func _aviso_reliquia(reliquia: Reliquia) -> String:
	var deus := " · %s" % reliquia.deus if reliquia.deus != "" else ""
	var acao := "tirar" if protagonista and protagonista.tem_reliquia(reliquia.id) else "pôr"
	return "E · %s %s%s" % [acao, reliquia.nome.to_lower(), deus]


func _alternar_reliquia(reliquia: Reliquia, botao: Botao) -> void:
	if not protagonista.alternar_reliquia(reliquia):
		_mostrar("Os %d espaços de relíquia estão cheios. Tire uma antes." % protagonista.espacos_reliquia, 3.0)
		return
	botao.aviso = _aviso_reliquia(reliquia)
	if protagonista.tem_reliquia(reliquia.id):
		_mostrar("%s: %s" % [reliquia.nome, reliquia.efeito], 4.0)
	_ficha_texto.text = _ficha_da_reliquia(reliquia)


func _chamar(cena: PackedScene, x: float) -> void:
	if _inimigos.get_child_count() > MAX_INIMIGOS:
		_mostrar("Já tem gente demais no ringue.", 2.0)
		return
	var inimigo := cena.instantiate() as Node3D
	inimigo.position = Vector3(x, 0.1, 0.0)
	_inimigos.add_child(inimigo)


func _ao_acertar_golpe(nome: String, _tipo: StringName) -> void:
	_ultimo_golpe = nome
	_golpe_hud.text = "%s · %s (%d)" % [nome, Habitos.nome_do_nivel(nome), Habitos.acertos(nome)]
	_golpe_hud.modulate.a = 1.0
	if _tween_golpe:
		_tween_golpe.kill()
	_tween_golpe = create_tween()
	_tween_golpe.tween_interval(1.5)
	_tween_golpe.tween_property(_golpe_hud, "modulate:a", 0.0, 0.6)


func _ao_subir_habito(golpe: String, nivel: int) -> void:
	var nomes := ["", "virou costume", "virou hábito"]
	_mostrar("%s %s. +1 de dano nele." % [golpe, nomes[nivel]], 3.5)


func _ao_mudar_faixa(faixa: int) -> void:
	var nomes := {-1: "fundo", 0: "meio", 1: "frente"}
	_golpe_hud.text = "Faixa: %s" % nomes[faixa]
	_golpe_hud.modulate.a = 1.0


func _atualizar_equipamento() -> void:
	var linhas: Array[String] = []
	var arma := protagonista.arma
	linhas.append(arma.nome if arma else "Mãos vazias")
	var nomes: Array[String] = []
	for r in protagonista.reliquias:
		nomes.append(r.nome)
	while nomes.size() < protagonista.espacos_reliquia:
		nomes.append("·")
	linhas.append("Relíquias: " + "  |  ".join(nomes))
	var sinergias := protagonista.sinergias()
	if not sinergias.is_empty():
		linhas.append("Sinergia: " + ", ".join(sinergias))
	_equipamento.text = "\n".join(linhas)


func _atualizar_painel() -> void:
	var p := protagonista
	var linhas: Array[String] = [
		"PAINEL (F1)  ·  1/2/3/4 armas · 0 mãos vazias · H +50 no último golpe · V vida",
		"trilho s=%.1f  faixa=%d  vel=%.1f, %.1f" % [p.s, p.faixa, p.velocity.x, p.velocity.y],
		"chão=%s  parede=%s  dash=%s  deslizando=%s" % [p.is_on_floor(), p.na_parede, p.em_dash, p.deslizando],
		"golpe=%s  combo=%d  dano=%d" % [p.tipo_golpe, p._passo_combo, p.dano_do_golpe_atual()],
		"",
		"Hábitos:",
	]
	for tipo in [&"golpe_1", &"golpe_2", &"final_rapido", &"final_pausado", &"cima", &"baixo"]:
		var nome := p.nome_do_golpe(tipo)
		linhas.append("  %s: %s (%d)" % [nome, Habitos.nome_do_nivel(nome), Habitos.acertos(nome)])
	_depurar.text = "\n".join(linhas)


# ---------- Fichas, caderno e combo ----------

func _montar_hud() -> void:
	var hud: CanvasLayer = $HUD
	_ficha = _painel(hud, Vector2(24, 140), Vector2(430, 0))
	_ficha_texto = _ficha.get_child(0)
	_ficha.visible = false
	_caderno = _painel(hud, Vector2(0, 0), Vector2(620, 0))
	_caderno_texto = _caderno.get_child(0)
	_caderno.visible = false
	_combo = Label.new()
	_combo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_combo.offset_top = -150
	_combo.offset_bottom = -90
	_combo.offset_left = -300
	_combo.offset_right = 300
	_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo.add_theme_font_size_override(&"font_size", 30)
	_combo.add_theme_constant_override(&"outline_size", 10)
	_combo.add_theme_color_override(&"font_outline_color", Color(0.05, 0.05, 0.07))
	hud.add_child(_combo)


func _painel(hud: CanvasLayer, posicao: Vector2, tamanho: Vector2) -> PanelContainer:
	var painel := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.07, 0.09, 0.92)
	estilo.border_color = Color(0.79, 0.78, 0.75)
	estilo.set_border_width_all(2)
	estilo.set_content_margin_all(16)
	painel.add_theme_stylebox_override(&"panel", estilo)
	painel.position = posicao
	painel.custom_minimum_size = tamanho
	var texto := Label.new()
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size.x = tamanho.x - 32
	texto.add_theme_font_size_override(&"font_size", 17)
	texto.add_theme_color_override(&"font_color", Color(0.85, 0.84, 0.8))
	painel.add_child(texto)
	hud.add_child(painel)
	return painel


func _mostrar_ficha(dentro: bool, texto: Callable, botao: Botao) -> void:
	if dentro:
		_ficha_dono = botao
		_ficha.visible = true
		_ficha_texto.text = texto.call()
	elif _ficha_dono == botao:
		_ficha_dono = null
		_ficha.visible = false


func _ficha_da_arma(arma: Arma) -> String:
	var linhas: Array[String] = [
		arma.nome.to_upper(),
		"%s · %s" % [arma.variante, arma.deus],
		"",
		arma.jeito,
		"Dano %d · alcance %.1f m · empurrão %.0f%s" % [arma.dano, arma.alcance, arma.empurrao, " · de longe" if arma.projetil else ""],
		"",
		"Golpes: %s > %s > %s (ou, esperando o !, %s). W+J: %s. S+J no ar: %s." % [
			arma.golpe_1, arma.golpe_2, arma.final_rapido, arma.final_pausado, arma.golpe_cima, arma.golpe_baixo],
		"",
		"COMO TESTAR",
		arma.como_testar,
		"",
		"\"%s\"" % arma.descricao,
	]
	return "\n".join(linhas)


func _ficha_da_reliquia(reliquia: Reliquia) -> String:
	var linhas: Array[String] = [
		reliquia.nome.to_upper(),
		reliquia.deus if reliquia.deus != "" else "Sem deus",
		"",
		reliquia.efeito,
		"",
		"COMO TESTAR",
		reliquia.como_testar,
		"",
		"SINERGIAS (duas do mesmo deus)",
		"O Destino: dois dashes no ar.",
		"A Honra: o final pausado cura 1 de vida.",
		"",
		"Equipada: %s · espaços usados: %d de %d" % [
			"sim" if protagonista.tem_reliquia(reliquia.id) else "não",
			protagonista.reliquias.size(), protagonista.espacos_reliquia],
	]
	return "\n".join(linhas)


func _atualizar_caderno() -> void:
	var p := protagonista
	var linhas: Array[String] = [
		"CADERNO DE GOLPES  (Tab fecha)",
		"Arma: %s" % (p.arma.nome if p.arma else "mãos vazias"),
		"Cada acerto conta. 50 acertos: costume (+1 de dano). 200: hábito (+2).",
		"",
	]
	var tipos := {&"golpe_1": "J", &"golpe_2": "J J", &"final_rapido": "J J J (rápido)",
		&"final_pausado": "J J ... ! J", &"cima": "W + J", &"baixo": "S + J no ar"}
	for tipo: StringName in tipos:
		var nome := p.nome_do_golpe(tipo)
		var acertos := Habitos.acertos(nome)
		var nivel := Habitos.nivel(nome)
		var proximo := ""
		if nivel < Habitos.LIMIARES.size() - 1:
			var falta: int = Habitos.LIMIARES[nivel + 1] - acertos
			proximo = " · faltam %d" % falta
		linhas.append("%-16s %-18s %s (%d)%s" % [tipos[tipo], nome, Habitos.nome_do_nivel(nome), acertos, proximo])
	linhas.append("")
	linhas.append("O COMBO: aperte J três vezes. Se esperar o ! aparecer antes do terceiro,")
	linhas.append("sai o final pausado: o jogo congela num quadro de HQ.")
	_caderno_texto.text = "\n".join(linhas)
	_caderno.size = Vector2.ZERO
	_caderno.position = (get_viewport().get_visible_rect().size - _caderno.get_combined_minimum_size()) * 0.5
	_ficha.visible = false


## Os passos do combo embaixo da tela, e o "AGORA!" do final pausado.
func _atualizar_combo(delta: float) -> void:
	var passo := protagonista.passo_do_combo()
	_tempo_agora -= delta
	if protagonista.final_pausado_pronto():
		_combo.text = "J  J  ·  AGORA!  J"
		_combo.add_theme_color_override(&"font_color", Color(0.88, 0.69, 0.29))
		var pulso := 1.0 + 0.12 * maxf(_tempo_agora, 0.0) / 0.6
		_combo.scale = Vector2(pulso, pulso)
		_combo.pivot_offset = _combo.size * 0.5
	elif passo > 0:
		var marcas := ["J", "J", "J"]
		var texto: Array[String] = []
		for i in 3:
			texto.append(marcas[i] if i < passo else "·")
		_combo.text = "  ".join(texto) + ("   espere o !" if passo == 2 else "")
		_combo.add_theme_color_override(&"font_color", Color(0.85, 0.84, 0.8))
		_combo.scale = Vector2.ONE
	else:
		_combo.text = ""


extends Node
## Testes automáticos do jogo.
##
## Rodar sem abrir janela (é o que o GitHub faz a cada push):
##   godot --headless --path . --fixed-fps 60 res://testes/testes.tscn
## No editor: abra testes/testes.tscn e aperte F6. O resultado sai no painel Saída.
##
## Cada função que começa com "teste_" é um teste. Use conferir() para cada
## coisa que precisa ser verdade.

const SALA := preload("res://salas/prototipo.tscn")
const SALA3 := preload("res://salas/sala3_fuga.tscn")
const SANDBOX := preload("res://salas/sandbox.tscn")
const ARENA := preload("res://salas/arena.tscn")
const ID_ESCADA := &"escada_relogio"

var _falhas: Array[String] = []
var _teste_atual := ""
var _sala: Node3D


func _ready() -> void:
	var nomes: Array[String] = []
	for metodo in get_method_list():
		if metodo.name.begins_with("teste_"):
			nomes.append(metodo.name)
	# TESTES=parte_do_nome roda só os testes com esse pedaço no nome.
	var filtro := OS.get_environment("TESTES")
	if filtro != "":
		nomes = nomes.filter(func(n: String) -> bool: return filtro in n)
	print("Rodando %d testes" % nomes.size())
	for nome in nomes:
		_teste_atual = nome
		Memoria.reiniciar()
		Habitos.reiniciar()
		var falhas_antes := _falhas.size()
		await call(nome)
		_soltar_controles()
		if _sala:
			_sala.queue_free()
			_sala = null
			await get_tree().process_frame
		print("  %s %s" % ["ok   " if _falhas.size() == falhas_antes else "FALHOU", nome])
	if _falhas.is_empty():
		print("Tudo certo: %d testes passaram." % nomes.size())
	else:
		print("%d problema(s):" % _falhas.size())
		for falha in _falhas:
			print("  - " + falha)
	get_tree().quit(1 if _falhas.size() > 0 else 0)


# ---------- Registro da memória ----------

func teste_memoria_carrega_o_csv() -> void:
	conferir(Memoria.ids().size() == 7, "o CSV tem 7 memórias (achou %d)" % Memoria.ids().size())
	conferir(Memoria.nome(ID_ESCADA) == "A escada do relógio", "nome da escada vem do CSV")
	conferir(not Memoria.existe(ID_ESCADA), "a escada começa esquecida")
	conferir(Memoria.existe(&"menina_da_fila"), "a menina começa existindo")
	conferir(Memoria.existe(&"protagonista"), "o protagonista existe com força 0")
	conferir(not Memoria.conhece(&"nao_existe"), "id fora do CSV é desconhecido")


func teste_lembrar_e_apagar() -> void:
	var avisos: Array = []
	var ouvir := func(id: StringName, forca: int, existe: bool) -> void: avisos.append([id, forca, existe])
	Memoria.memoria_mudou.connect(ouvir)
	Memoria.lembrar(ID_ESCADA)
	conferir(Memoria.existe(ID_ESCADA), "lembrar faz a escada existir")
	conferir(avisos == [[ID_ESCADA, 1, true]], "lembrar avisa pelo sinal (recebeu %s)" % [avisos])
	Memoria.apagar(ID_ESCADA)
	conferir(not Memoria.existe(ID_ESCADA), "apagar faz a escada sumir")
	Memoria.apagar(ID_ESCADA)
	conferir(Memoria.forca(ID_ESCADA) == 0, "a força não fica negativa")
	conferir(avisos.size() == 2, "apagar com força zero não avisa de novo")
	Memoria.memoria_mudou.disconnect(ouvir)


func teste_encontrar_nao_muda_a_forca() -> void:
	Memoria.encontrar(ID_ESCADA)
	conferir(Memoria.foi_encontrada(ID_ESCADA), "a lembrança fica marcada como encontrada")
	conferir(not Memoria.existe(ID_ESCADA), "encontrar não é lembrar")
	Memoria.lembrar(ID_ESCADA)
	conferir(not Memoria.foi_encontrada(ID_ESCADA), "depois de lembrada, sai das encontradas")


func teste_salvar_e_carregar() -> void:
	var caminho := "user://teste_memoria.json"
	Memoria.lembrar(ID_ESCADA)
	Memoria.encontrar(&"fragmento_maos_molhadas")
	conferir(Memoria.salvar(caminho), "salvar funciona")
	Memoria.reiniciar()
	conferir(not Memoria.existe(ID_ESCADA), "reiniciar esquece tudo")
	conferir(Memoria.carregar_save(caminho), "carregar funciona")
	conferir(Memoria.existe(ID_ESCADA), "o save guarda a escada lembrada")
	conferir(Memoria.foi_encontrada(&"fragmento_maos_molhadas"), "o save guarda o que foi encontrado")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho))


# ---------- Contrato com o roteiro ----------

func teste_roteiro_executa_tags() -> void:
	var tracos: Array[float] = []
	var ouvir := func(valor: float) -> void: tracos.append(valor)
	Roteiro.traco_mudou.connect(ouvir)
	conferir(Roteiro.executar_tag("memoria: lembrar escada_relogio"), "tag de memória é aceita")
	conferir(Memoria.existe(ID_ESCADA), "a tag de memória lembra a escada")
	conferir(Roteiro.executar_tag("traco: tinta"), "tag de traço é aceita")
	conferir(tracos == [0.5], "traço tinta vira 0,5 (recebeu %s)" % [tracos])
	conferir(Roteiro.executar_tag("titulo"), "tag sem valor é aceita")
	Roteiro.traco_mudou.disconnect(ouvir)


func teste_roteiro_recusa_tags_erradas() -> void:
	conferir(not Roteiro.validar_tag("brilho: forte"), "chave desconhecida é recusada")
	conferir(not Roteiro.validar_tag("traco: neon"), "traço desconhecido é recusado")
	conferir(not Roteiro.validar_tag("memoria: lembrar escada_inexistente"), "id fora do CSV é recusado")
	conferir(not Roteiro.validar_tag("memoria: sonhar escada_relogio"), "ação de memória desconhecida é recusada")
	conferir(not Memoria.existe(ID_ESCADA), "tag recusada não muda nada")


## O roteiro de verdade (narrativa/abertura.ink) só usa tags que o jogo entende.
func teste_tags_do_roteiro_seguem_o_contrato() -> void:
	var texto := FileAccess.get_file_as_string("res://narrativa/abertura.ink")
	conferir(not texto.is_empty(), "abertura.ink foi lido")
	var total := 0
	for linha in texto.split("\n"):
		var sem_comentario := linha.split("//")[0]
		var partes := sem_comentario.split("#")
		for i in range(1, partes.size()):
			var tag := partes[i].strip_edges()
			if tag.is_empty():
				continue
			total += 1
			conferir(Roteiro.validar_tag(tag), "tag do roteiro aceita pelo jogo: '%s'" % tag)
	conferir(total > 30, "o roteiro tem tags (achou %d)" % total)
	conferir(not Memoria.existe(ID_ESCADA), "validar não executa as tags")


# ---------- Protagonista ----------

func teste_protagonista_cai_e_fica_no_chao() -> void:
	var p := await _abrir_sala()
	p.teleportar(Vector3(-16, 3, 0))
	await _fisica(60)
	conferir(p.is_on_floor(), "pousou no chão")
	conferir(absf(p.global_position.y) < 0.1, "parou na altura do chão (y = %.2f)" % p.global_position.y)


func teste_protagonista_anda_e_vira() -> void:
	var p := await _abrir_sala()
	var x0 := p.global_position.x
	Input.action_press(&"mover_direita")
	await _fisica(30)
	Input.action_release(&"mover_direita")
	conferir(p.global_position.x - x0 > 2.5, "andou para a direita (%.2f m)" % (p.global_position.x - x0))
	conferir(absf(p.velocity.x - p.velocidade) < 0.01, "chegou na velocidade máxima")
	Input.action_press(&"mover_esquerda")
	await _fisica(5)
	Input.action_release(&"mover_esquerda")
	conferir(p.olhando == -1.0, "virou para a esquerda")
	conferir(p.global_position.z == 0.0, "não saiu do plano")


func teste_pulo_curto_e_pulo_alto() -> void:
	var p := await _abrir_sala()
	var alto := await _altura_do_pulo(p, 40)
	var curto := await _altura_do_pulo(p, 3)
	conferir(absf(alto - p.altura_pulo) < 0.25, "segurando, pula perto de %.1f m (pulou %.2f)" % [p.altura_pulo, alto])
	conferir(curto < alto * 0.5, "soltando cedo, o pulo é bem mais baixo (%.2f contra %.2f)" % [curto, alto])


func teste_coiote_e_buffer() -> void:
	var p := await _abrir_sala()
	# Coiote: sai da beirada da plataforma 1 e pula logo depois, ainda no ar.
	p.teleportar(Vector3(1.2, 2.7, 0))
	await _fisica(20)
	conferir(p.is_on_floor(), "parado na plataforma 1")
	Input.action_press(&"mover_direita")
	var saiu := false
	for i in 60:
		await get_tree().physics_frame
		if not p.is_on_floor():
			saiu = true
			break
	await _fisica(3)
	Input.action_press(&"pular")
	await _fisica(2)
	conferir(saiu and p.velocity.y > 5.0, "pulou 3 quadros depois de sair da beirada")
	_soltar_controles()
	# Buffer: aperta pular pouco antes de tocar o chão.
	p.teleportar(Vector3(-16, 1.2, 0))
	for i in 60:
		await get_tree().physics_frame
		if p.global_position.y < 0.35 and p.velocity.y < 0.0:
			break
	Input.action_press(&"pular")
	await _fisica(12)
	conferir(p.global_position.y > 1.0, "o pulo apertado no ar vale quando toca o chão")


func teste_dash() -> void:
	var p := await _abrir_sala()
	var x0 := p.global_position.x
	Input.action_press(&"dash")
	await _fisica(2)
	conferir(p.em_dash and p.invulneravel, "durante o dash fica invulnerável")
	conferir(absf(p.velocity.x - p.velocidade_dash) < 0.01, "o dash vai na direção em que olha")
	await _fisica(ceili((p.duracao_dash + p.invulneravel_depois) * 60.0) + 2)
	Input.action_release(&"dash")
	conferir(not p.em_dash and not p.invulneravel, "o dash acaba e a invulnerabilidade também")
	var distancia := p.global_position.x - x0
	conferir(distancia > 2.5 and distancia < 4.5, "o dash anda uns 3 m (andou %.2f)" % distancia)
	Input.action_press(&"dash")
	await _fisica(2)
	conferir(not p.em_dash, "não dá dash de novo antes da recarga")


# ---------- A regra do mundo ----------

func teste_escada_so_existe_quando_lembrada() -> void:
	var p := await _abrir_sala()
	var escada: Lembravel = _sala.get_node("EscadaRelogio")
	var degrau: CSGBox3D = escada.get_node("Degrau2")
	var topo := degrau.global_position.y + degrau.size.y / 2.0
	conferir(not escada.existe, "a escada começa esquecida")
	p.teleportar(Vector3(degrau.global_position.x, topo + 0.5, 0))
	await _fisica(40)
	conferir(p.global_position.y < topo - 1.0, "esquecida, a escada não segura ninguém")

	Memoria.lembrar(ID_ESCADA)
	await _fisica(2)
	conferir(escada.existe and escada.visible, "lembrada, a escada aparece")
	p.teleportar(Vector3(degrau.global_position.x, topo + 0.5, 0))
	await _fisica(40)
	conferir(p.is_on_floor() and absf(p.global_position.y - topo) < 0.1, "lembrada, dá para ficar no degrau")


func teste_menina_lembra_da_escada() -> void:
	var p := await _abrir_sala()
	var conversa: Interacao = _sala.get_node("Menina/Conversa")
	p.teleportar(Vector3(conversa.get_node("Forma").global_position.x, 0.1, 0))
	await _fisica(10)
	conferir(conversa.perto, "perto da menina, dá para conversar")
	for i in conversa.falas.size():
		conferir(not Memoria.existe(ID_ESCADA), "antes da última fala, nada muda (fala %d)" % i)
		conversa.interagir()
	conferir(Memoria.existe(ID_ESCADA), "na última fala, a escada passa a existir")
	conferir(p.traco == 0.5, "o traço do protagonista vira tinta")


func teste_a_menina_esquece_quem_se_afasta() -> void:
	var p := await _abrir_sala()
	var conversa: Interacao = _sala.get_node("Menina/Conversa")
	p.teleportar(Vector3(conversa.get_node("Forma").global_position.x, 0.1, 0))
	await _fisica(10)
	conversa.interagir()
	conferir(conversa.indice == 0, "primeira fala")
	p.teleportar(Vector3(16, 0.1, 0))
	await _fisica(10)
	conferir(conversa.indice == -1, "longe, ela esquece a conversa")


func teste_cair_no_vao_volta_ao_checkpoint() -> void:
	var p := await _abrir_sala()
	p.teleportar(Vector3(11, 2, 0))
	await _fisica(90)
	conferir(p.global_position.y > -1.0 and p.global_position.x < 0.0, "voltou ao início depois de cair no vão")


# ---------- Ajudantes ----------

func teste_a_fila_responde_ao_f() -> void:
	var p := await _abrir_sala()
	var conversa: Interacao = _sala.get_node("Fila/ConversaPessoa2")
	p.teleportar(Vector3(conversa.global_position.x, 0.1, 0.0))
	await _fisica(10)
	conferir(conversa.perto and conversa.rotulo_aviso.visible, "perto de alguém da fila aparece o aviso")
	await _apertar_f()
	conferir(conversa.balao.visible and conversa.balao.text == conversa.falas[0], "apertar F faz a pessoa falar")
	conferir(_sala.get_node("Fila").get_node_or_null("ConversaPessoa14") == null, "quem está colado na menina não disputa o E")


func teste_menina_responde_ao_f_do_teclado() -> void:
	var p := await _abrir_sala()
	var conversa: Interacao = _sala.get_node("Menina/Conversa")
	# Andando até encostar na parede, como quem joga.
	p.teleportar(Vector3(16.0, 0.1, 0.0))
	Input.action_press(&"mover_direita")
	await _fisica(120)
	Input.action_release(&"mover_direita")
	await _fisica(5)
	conferir(conversa.perto, "encostado na parede, ainda está perto da menina (x %.2f)" % p.global_position.x)
	for i in conversa.falas.size():
		await _apertar_f()
	conferir(conversa.indice == conversa.falas.size() - 1, "três apertos de F passam pelas três falas")
	conferir(Memoria.existe(ID_ESCADA), "e a escada passa a existir")


# ---------- Combate ----------

func teste_golpe_acerta_o_boneco_uma_vez() -> void:
	var p := await _abrir_sala()
	var boneco: Corretor = _sala.get_node("Inimigos/Boneco")
	var golpes := [0]
	boneco.golpeado.connect(func(_vida: int) -> void: golpes[0] += 1)
	p.teleportar(Vector3(boneco.global_position.x - 1.2, 0.1, 0.0))
	await _fisica(10)
	await _golpear(p)
	conferir(golpes[0] == 1, "um golpe acerta o boneco uma vez só (acertou %d)" % golpes[0])
	conferir(boneco.vida == boneco.vida_maxima, "o boneco é imortal")
	await _fisica(5)
	conferir(is_equal_approx(Engine.time_scale, 1.0), "a pausa do impacto acaba")
	# De costas não acerta.
	Input.action_press(&"mover_esquerda")
	await _fisica(1)
	Input.action_release(&"mover_esquerda")
	p.teleportar(Vector3(boneco.global_position.x - 1.2, 0.1, 0.0))
	await _fisica(20)
	await _golpear(p)
	conferir(golpes[0] == 1, "de costas o golpe não acerta")


func teste_tres_golpes_arquivam_o_corretor() -> void:
	var p := await _abrir_sala()
	var c: Corretor = _sala.get_node("Inimigos/Corretor")
	c.ia = false
	var arquivou := [false]
	c.arquivado.connect(func() -> void: arquivou[0] = true)
	for i in 3:
		p.teleportar(Vector3(c.global_position.x - 1.2, 0.1, 0.0))
		await _fisica(25)
		await _golpear(p)
	conferir(arquivou[0], "três golpes arquivam o Corretor")
	conferir(not is_instance_valid(c) or c.is_queued_for_deletion(), "o Corretor some")


func teste_corretor_patrulha_perto_de_onde_comecou() -> void:
	await _abrir_sala()
	var c: Corretor = _sala.get_node("Inimigos/Corretor")
	var origem := c._origem_x
	var menor := origem
	var maior := origem
	for i in 600:
		await get_tree().physics_frame
		menor = minf(menor, c.global_position.x)
		maior = maxf(maior, c.global_position.x)
	conferir(c.estado == Corretor.Estado.PATRULHA, "longe do protagonista ele só patrulha")
	conferir(maior - menor > 4.0, "anda para os dois lados (%.1f m)" % (maior - menor))
	conferir(origem - menor < c.distancia_patrulha + 0.5 and maior - origem < c.distancia_patrulha + 0.5,
		"não se afasta do posto (de %.1f a %.1f)" % [menor, maior])


func teste_carimbo_avisa_antes_de_bater() -> void:
	var p := await _abrir_sala()
	var c: Corretor = _sala.get_node("Inimigos/Corretor")
	p.teleportar(Vector3(c.global_position.x - 1.3, 0.1, 0.0))
	await _fisica(30)
	conferir(c.estado == Corretor.Estado.ATACAR, "perto, o Corretor ergue o carimbo")
	conferir(c.get_node("Aviso").visible, "o aviso aparece")
	conferir(p.vida == p.vida_maxima, "o aviso ainda não machuca (meio segundo depois)")
	await _fisica(18)
	conferir(p.vida == p.vida_maxima - 1, "depois do aviso o carimbo bate (vida %d)" % p.vida)
	conferir(c.estado == Corretor.Estado.RECUPERAR, "depois de bater ele fica parado")


func teste_dash_atravessa_o_carimbo() -> void:
	var p := await _abrir_sala()
	var c: Corretor = _sala.get_node("Inimigos/Corretor")
	p.teleportar(Vector3(c.global_position.x - 1.3, 0.1, 0.0))
	await _fisica(34)
	conferir(c.estado == Corretor.Estado.ATACAR, "o carimbo está erguido")
	Input.action_press(&"dash")
	await _fisica(12)
	Input.action_release(&"dash")
	await _fisica(10)
	conferir(p.vida == p.vida_maxima, "o dash passa por ele sem levar dano (vida %d)" % p.vida)
	conferir(p.global_position.x > c.global_position.x, "e sai do outro lado")


func teste_punir_depois_do_carimbo() -> void:
	var p := await _abrir_sala()
	var c: Corretor = _sala.get_node("Inimigos/Corretor")
	p.teleportar(Vector3(c.global_position.x - 1.3, 0.1, 0.0))
	await _fisica(50)
	conferir(c.estado == Corretor.Estado.RECUPERAR, "o Corretor bateu e está parado")
	p.teleportar(Vector3(c.global_position.x - 1.2, 0.1, 0.0))
	await _golpear(p)
	conferir(c.vida == c.vida_maxima - 1, "dá para bater nele enquanto se recupera")
	conferir(c.estado == Corretor.Estado.ATORDOADO, "o golpe o atordoa")


func teste_dano_empurra_e_pisca() -> void:
	var p := await _abrir_sala()
	var hud: HBoxContainer = _sala.get_node("%Vida")
	conferir(hud.get_child_count() == p.vida_maxima, "o HUD mostra %d marcas de vida" % p.vida_maxima)
	conferir(p.tomar_dano(1, p.global_position.x + 1.0), "o dano pega")
	conferir(p.vida == p.vida_maxima - 1, "perde um ponto de vida")
	conferir(p.velocity.x < 0.0 and p.velocity.y > 0.0, "é empurrado para longe e para cima")
	conferir((hud.get_child(p.vida_maxima - 1) as ColorRect).color.a < 0.5, "a marca perdida fica vazia")
	conferir(not p.tomar_dano(1, p.global_position.x + 1.0), "logo depois, outro dano não pega")
	await _fisica(70)
	conferir(not p.invulneravel and p.get_node("Visual").visible, "depois de 1 s para de piscar")
	Input.action_press(&"dash")
	await _fisica(2)
	conferir(not p.tomar_dano(1, p.global_position.x + 1.0), "durante o dash o dano não pega")


func teste_sem_vida_volta_ao_checkpoint() -> void:
	var p := await _abrir_sala()
	var inicio: Marker3D = _sala.get_node("Checkpoints/Inicio")
	p.teleportar(Vector3(-8.0, 0.1, 0.0))
	await _fisica(5)
	p.vida = 1
	p.tomar_dano(1, p.global_position.x - 1.0)
	await _fisica(2)
	conferir(p.vida == p.vida_maxima, "volta com a vida cheia")
	conferir(absf(p.global_position.x - inicio.global_position.x) < 0.5, "volta ao checkpoint")
	conferir(not p.invulneravel, "sem piscar ao voltar")


# ---------- Encontros (sala 3) ----------

func teste_falas_dos_corretores_vem_do_roteiro() -> void:
	var falas := Falas.ler("falas_corretores")
	conferir(falas.size() == 4, "as 4 falas de falas_corretores saem do abertura.ink (achou %d)" % falas.size())
	conferir(falas.size() > 0 and falas[0].begins_with("Formulário 27-B"), "a primeira é a do formulário 27-B")


func teste_a_sala_3_tem_tres_encontros_em_ordem() -> void:
	await _abrir_sala(SALA3)
	var ids: Array = []
	var xs: Array = []
	for e: Encontro in _sala.get_node("Encontros").get_children():
		ids.append(e.id)
		xs.append(e.get_node("Gatilho").global_position.x)
	conferir(ids == [&"corretor_sozinho", &"arquivista", &"dupla"], "um Corretor, o arquivista e a dupla (%s)" % [ids])
	conferir(xs[0] < xs[1] and xs[1] < xs[2], "na ordem do corredor, da esquerda para a direita")
	conferir(_sala.get_node("Encontros/Encontro2/Inimigos").get_child(0) is Arquivista, "o segundo é um arquivista")
	conferir(_sala.get_node("Encontros/Encontro3/Inimigos").get_child_count() == 2, "o terceiro tem dois Corretores")


func teste_luta_fecha_portas_e_trava_a_camera() -> void:
	var p := await _abrir_sala(SALA3)
	var e: Encontro = _sala.get_node("Encontros/Encontro1")
	var camera: CameraLateral = _sala.get_node("Camera")
	var porta: CSGBox3D = e.get_node("Portas/PortaEsquerda")
	conferir(not e.ativo and not porta.use_collision, "antes da luta a porta está aberta")
	var c: Corretor = e.get_node("Inimigos/Corretor")
	var x_parado := c.global_position.x
	await _fisica(20)
	conferir(is_equal_approx(c.global_position.x, x_parado), "antes da luta o Corretor espera parado")
	p.teleportar(Vector3(10.5, 0.1, 0.0))
	await _fisica(5)
	conferir(e.ativo and porta.use_collision and porta.visible, "ao entrar, a luta começa e a porta fecha")
	conferir(camera.limite_esquerda == e.camera_esquerda and camera.limite_direita == e.camera_direita, "a câmera fica presa na arena")
	e.falar()
	conferir(c.get_node("Fala").visible and c.get_node("Fala").text in Falas.ler("falas_corretores"), "o Corretor diz uma fala do roteiro")
	for i in 3:
		c.receber_golpe(1, c.global_position.x - 1.0)
	await _fisica(3)
	conferir(e.vencido and not e.ativo, "sem Corretores, a luta acaba")
	conferir(not porta.use_collision, "e a porta abre")
	conferir(camera.limite_esquerda < e.camera_esquerda, "e a câmera fica livre")


func teste_cair_na_luta_recomeca_a_luta() -> void:
	var p := await _abrir_sala(SALA3)
	var e: Encontro = _sala.get_node("Encontros/Encontro1")
	p.teleportar(Vector3(10.5, 0.1, 0.0))
	await _fisica(5)
	var c: Corretor = e.get_node("Inimigos/Corretor")
	c.receber_golpe(1, c.global_position.x - 1.0)
	conferir(c.vida == c.vida_maxima - 1, "o Corretor levou um golpe")
	p.vida = 1
	p.tomar_dano(1, p.global_position.x + 1.0)
	await _fisica(3)
	var novo: Corretor = e.get_node("Inimigos/Corretor")
	conferir(not e.ativo and not e.get_node("Portas/PortaEsquerda").use_collision, "a luta para e a porta abre")
	conferir(novo.vida == novo.vida_maxima and novo.process_mode == Node.PROCESS_MODE_DISABLED, "o Corretor volta inteiro, esperando")
	conferir(p.global_position.x < 6.0, "o protagonista volta ao checkpoint antes da arena")


func teste_tag_do_roteiro_comeca_a_luta() -> void:
	await _abrir_sala(SALA3)
	var e: Encontro = _sala.get_node("Encontros/Encontro3")
	Roteiro.executar_tag("combate: dupla")
	await _fisica(2)
	conferir(e.ativo, "a tag combate: dupla começa a luta da dupla")


func teste_arquivista_lanca_formulario_em_arco() -> void:
	var p := await _abrir_sala(SALA3)
	var e: Encontro = _sala.get_node("Encontros/Encontro2")
	var a: Arquivista = e.get_node("Inimigos/Arquivista")
	var lancou := [0]
	a.golpeou.connect(func() -> void: lancou[0] += 1)
	p.teleportar(Vector3(44.0 - 1.5, 0.1, 0.0))
	await _fisica(5)
	conferir(e.ativo, "a luta do arquivista começou")
	await _fisica(150)
	conferir(lancou[0] >= 1, "o arquivista lançou formulários (%d)" % lancou[0])
	conferir(p.vida < p.vida_maxima, "parado, o protagonista leva o formulário (vida %d)" % p.vida)
	conferir(absf(a.global_position.x - 52.5) < 1.5 and a.global_position.y > 2.5, "ele fica no alto dos arquivos, sem cair")


func teste_formulario_dash_atravessa_e_golpe_rasga() -> void:
	var p := await _abrir_sala()
	_sala.get_node("Inimigos").queue_free()
	await _fisica(2)
	var molde: Arquivista = preload("res://inimigos/corretor/arquivista.tscn").instantiate()
	molde.ia = false
	_sala.add_child(molde)
	molde.global_position = Vector3(p.global_position.x + 6.0, 0.0, 0.0)
	await _fisica(5)
	# Dash: o formulário passa pelo corpo sem machucar.
	var papel := molde.lancar_em(p.global_position + Vector3(0, 0.9, 0))
	var chegada := ceili(molde.tempo_voo * 60.0)
	await _fisica(chegada - 10)
	Input.action_press(&"dash")
	await _fisica(12)
	Input.action_release(&"dash")
	conferir(p.vida == p.vida_maxima, "no dash o formulário não machuca (vida %d)" % p.vida)
	await _fisica(60)
	# Golpe: rasga o formulário no ar.
	p.teleportar(Vector3(molde.global_position.x - 6.0, 0.1, 0.0))
	if p.olhando < 0.0:
		Input.action_press(&"mover_direita")
		await _fisica(1)
		Input.action_release(&"mover_direita")
	await _fisica(10)
	papel = molde.lancar_em(p.global_position + Vector3(0, 0.9, 0))
	var rasgou := [false]
	papel.tree_exiting.connect(func() -> void: rasgou[0] = true)
	var antes_de_chegar := ceili(molde.tempo_voo * 60.0) - 12
	await _fisica(antes_de_chegar)
	await _golpear(p)
	await _fisica(5)
	conferir(rasgou[0], "o golpe rasga o formulário")
	conferir(p.vida == p.vida_maxima, "e ele não machuca (vida %d)" % p.vida)


# ---------- Sandbox: trilho, faixas, movimento ----------

func teste_trilho_faz_a_curva() -> void:
	var p := await _abrir_sala(SANDBOX)
	conferir(p.trilho != null, "o sandbox tem trilho")
	p.teleportar(Vector3(34, 0.5, 0))
	await _fisica(20)
	Input.action_press(&"mover_direita")
	await _fisica(150)
	Input.action_release(&"mover_direita")
	await _fisica(10)
	conferir(p.s > 60.0, "andou ao longo do trilho (s = %.1f)" % p.s)
	conferir(p.global_position.z < -5.0, "seguiu a curva para o fundo (z = %.1f)" % p.global_position.z)
	var no_trilho := p.trilho.ponto(p.s, p.faixa)
	var fora := Vector2(p.global_position.x - no_trilho.x, p.global_position.z - no_trilho.z).length()
	conferir(fora < 0.2, "ficou em cima do trilho (desvio %.2f m)" % fora)


func teste_troca_de_faixa_em_qualquer_lugar() -> void:
	var p := await _abrir_sala(SANDBOX)
	p.teleportar(Vector3(20, 0.5, 0))
	await _fisica(20)
	var z0 := p.global_position.z
	await _tocar(&"cima")
	await _fisica(30)
	conferir(p.faixa == -1, "W leva para a faixa do fundo, até no ringue (faixa %d)" % p.faixa)
	conferir(p.global_position.z < z0 - 1.0, "o corpo foi para o fundo (%.2f -> %.2f)" % [z0, p.global_position.z])
	await _tocar(&"cima")
	await _fisica(20)
	conferir(p.faixa == -1, "não passa da faixa do fundo")
	await _tocar(&"baixo")
	await _fisica(20)
	conferir(p.faixa == 0, "S volta para o meio")


func teste_w_mais_j_golpeia_sem_trocar_de_faixa() -> void:
	var p := await _abrir_sala(SANDBOX)
	var boneco: Corretor = _sala.get_node("Inimigos/Boneco")
	var alturas := [0.0]
	p.teleportar(Vector3(boneco.global_position.x - 1.2, 0.5, 0.0))
	await _fisica(20)
	Input.action_press(&"cima")
	await _fisica(1)
	Input.action_press(&"atacar")
	for i in 30:
		await get_tree().physics_frame
		alturas[0] = maxf(alturas[0], boneco.global_position.y)
	Input.action_release(&"atacar")
	Input.action_release(&"cima")
	conferir(p.faixa == 0, "W + J não troca de faixa")
	conferir(alturas[0] > 0.8, "o golpe para cima joga o boneco no ar (subiu %.2f m)" % alturas[0])


func teste_parede_impede_trocar_de_faixa() -> void:
	var p := await _abrir_sala(SANDBOX)
	# Na pista, o caixote da frente tem 1 m: de pé ao lado dele, não dá para entrar.
	p.teleportar(Vector3(68, 0.5, -10))
	await _fisica(20)
	conferir(not p.pode_trocar_de_faixa(1), "o caixote ocupa a faixa da frente")


func teste_deslizar_passa_por_baixo() -> void:
	var p := await _abrir_sala(SANDBOX)
	p.teleportar(Vector3(131.5, 0.5, 0))
	await _fisica(20)
	Input.action_press(&"mover_direita")
	await _fisica(4)
	conferir(p.global_position.x < 134.0, "começa antes do teto baixo")
	Input.action_press(&"baixo")
	Input.action_press(&"dash")
	await _fisica(4)
	Input.action_release(&"dash")
	Input.action_release(&"baixo")
	await _fisica(60)
	Input.action_release(&"mover_direita")
	conferir(p.global_position.x > 137.0, "deslizando entrou embaixo do teto (x = %.1f)" % p.global_position.x)


# ---------- Sandbox: combo, armas, relíquias, hábito ----------

func teste_combo_por_ritmo() -> void:
	var p := await _abrir_sala(SANDBOX)
	p.quadro_no_final = false
	var boneco: Corretor = _sala.get_node("Inimigos/Boneco")
	var tipos: Array = []
	p.golpe_acertou.connect(func(_nome: String, tipo: StringName) -> void: tipos.append(tipo))
	p.teleportar(Vector3(boneco.global_position.x - 1.2, 0.5, 0.0))
	await _fisica(20)
	# Segura para a frente, como quem persegue o alvo durante o combo.
	Input.action_press(&"mover_direita")
	await _golpear(p)
	await _golpear(p)
	await _golpear(p)
	conferir(tipos == [&"golpe_1", &"golpe_2", &"final_rapido"], "três golpes seguidos: %s" % [tipos])
	Input.action_release(&"mover_direita")
	await _fisica(40)
	p.teleportar(Vector3(boneco.global_position.x - 1.0, 0.5, 0.0))
	await _fisica(5)
	tipos.clear()
	await _golpear(p)
	await _golpear(p)
	await _fisica(int(p.pausa_do_final * 60.0) + 3)
	await _golpear(p)
	conferir(tipos == [&"golpe_1", &"golpe_2", &"final_pausado"], "com pausa vira o final pausado: %s" % [tipos])
	conferir(Habitos.acertos(p.nome_do_golpe(&"golpe_1")) == 2, "o hábito conta os acertos do primeiro golpe")


func teste_dash_cancela_o_golpe() -> void:
	var p := await _abrir_sala(SANDBOX)
	p.teleportar(Vector3(10, 0.5, 0))
	await _fisica(20)
	Input.action_press(&"atacar")
	await _fisica(2)
	Input.action_release(&"atacar")
	conferir(p.atacando, "começou a golpear")
	Input.action_press(&"dash")
	await _fisica(2)
	Input.action_release(&"dash")
	conferir(not p.atacando and p.em_dash, "o dash cancela o golpe")


func teste_armas_mudam_o_golpe() -> void:
	var p := await _abrir_sala(SANDBOX)
	conferir(p.nome_do_golpe(&"golpe_1") == "Empurrão", "de mãos vazias o primeiro golpe é o Empurrão")
	p.equipar_arma(load("res://dados/armas/carimbo.tres"))
	conferir(p.nome_do_golpe(&"golpe_1") == "Carimbada", "o carimbo dá nome aos golpes")
	p.equipar_arma(load("res://dados/armas/chave.tres"))
	conferir(p.dano_do_golpe_atual() >= 2, "a chave bate mais forte")


func teste_relogio_bate_atrasado() -> void:
	var p := await _abrir_sala()
	p.quadro_no_final = false
	p.equipar_arma(load("res://dados/armas/relogio.tres"))
	var c: Corretor = _sala.get_node("Inimigos/Corretor")
	c.ia = false
	var vida0 := c.vida
	p.teleportar(Vector3(c.global_position.x - 1.5, 0.1, 0.0))
	await _fisica(10)
	Input.action_press(&"atacar")
	var limite := 60
	while c.vida == vida0 and limite > 0 and not _tem_tic(c):
		await get_tree().physics_frame
		limite -= 1
	Input.action_release(&"atacar")
	conferir(c.vida == vida0, "o relógio não tira vida na hora")
	await _fisica(45)
	conferir(c.vida < vida0, "o dano chega depois do tique (vida %d)" % c.vida)


func teste_sinergia_do_destino_da_dois_dashes() -> void:
	var p := await _abrir_sala(SANDBOX)
	conferir(p._dashes_no_ar() == 1, "sem relíquias, um dash no ar")
	p.alternar_reliquia(load("res://dados/reliquias/bilhete.tres"))
	p.alternar_reliquia(load("res://dados/reliquias/ponteiro.tres"))
	conferir("O Destino" in p.sinergias(), "duas relíquias do Destino ativam a sinergia")
	conferir(p._dashes_no_ar() == 2, "a sinergia dá dois dashes no ar")
	var vida0 := p.vida_maxima
	p.alternar_reliquia(load("res://dados/reliquias/botao.tres"))
	conferir(p.vida_maxima == vida0 + 1, "o botão dá uma vida a mais")
	conferir(not p.alternar_reliquia(load("res://dados/reliquias/sabao.tres")), "só cabem três relíquias")
	p.alternar_reliquia(load("res://dados/reliquias/botao.tres"))
	conferir(p.vida_maxima == vida0, "tirar o botão devolve a vida normal")


func teste_habito_sobe_de_nivel() -> void:
	conferir(Habitos.nivel("Selo") == 0, "começa como gesto")
	Habitos.registrar("Selo", 50)
	conferir(Habitos.nivel("Selo") == 1 and Habitos.dano_extra("Selo") == 1, "50 acertos viram costume")
	Habitos.registrar("Selo", 150)
	conferir(Habitos.nome_do_nivel("Selo") == "Hábito", "200 acertos viram hábito")


func teste_quadro_hq_pausa_e_volta() -> void:
	await _abrir_sala(SANDBOX)
	QuadroHQ.mostrar(get_tree(), "POW!", "teste")
	conferir(get_tree().paused, "o quadro pausa o jogo")
	await _fisica(int(QuadroHQ.DURACAO * 60.0) + 10)
	conferir(not get_tree().paused, "o jogo volta depois do quadro")
	get_tree().paused = false


func teste_apertar_j_seguido_faz_o_combo() -> void:
	var p := await _abrir_sala(SANDBOX)
	p.quadro_no_final = false
	var boneco: Corretor = _sala.get_node("Inimigos/Boneco")
	var tipos: Array = []
	p.golpe_acertou.connect(func(_nome: String, tipo: StringName) -> void: tipos.append(tipo))
	p.teleportar(Vector3(boneco.global_position.x - 1.0, 0.5, 0.0))
	await _fisica(20)
	Input.action_press(&"mover_direita")
	# Aperta J a cada 6 quadros, sem esperar o golpe acabar.
	for i in 6:
		Input.action_press(&"atacar")
		await _fisica(2)
		Input.action_release(&"atacar")
		await _fisica(4)
	await _fisica(40)
	Input.action_release(&"mover_direita")
	conferir(tipos.slice(0, 3) == [&"golpe_1", &"golpe_2", &"final_rapido"], "J apertado seguido completa o combo: %s" % [tipos])


func teste_aviso_do_final_pausado() -> void:
	var p := await _abrir_sala(SANDBOX)
	var avisos := [0]
	p.final_pronto.connect(func() -> void: avisos[0] += 1)
	p.teleportar(Vector3(10, 0.5, 0))
	await _fisica(20)
	await _golpear(p)
	await _golpear(p)
	conferir(not p.final_pausado_pronto(), "logo depois do golpe 2 ainda não é a hora")
	await _fisica(int(p.pausa_do_final * 60.0) + 3)
	conferir(p.final_pausado_pronto() and avisos[0] == 1, "depois da pausa, o ! avisa (avisos %d)" % avisos[0])


func teste_pogo_na_lanterna() -> void:
	var p := await _abrir_sala(SANDBOX)
	var lanterna: Pogavel = null
	for no in _sala.get_node("Estacoes").get_children():
		if no is Pogavel:
			lanterna = no
			break
	conferir(lanterna != null, "o sandbox tem lanternas")
	if lanterna == null:
		return
	p.teleportar(lanterna.global_position + Vector3(0, 1.4, 0))
	await _fisica(2)
	Input.action_press(&"baixo")
	Input.action_press(&"atacar")
	var subiu := false
	for i in 30:
		await get_tree().physics_frame
		if p.velocity.y > 3.0:
			subiu = true
	Input.action_release(&"atacar")
	Input.action_release(&"baixo")
	conferir(lanterna.vezes >= 1, "S + J no ar acerta a lanterna")
	conferir(subiu, "e o protagonista quica para cima")


func teste_grampeador_acerta_de_longe() -> void:
	var p := await _abrir_sala(SANDBOX)
	var boneco: Corretor = _sala.get_node("Inimigos/Boneco")
	p.equipar_arma(load("res://dados/armas/grampeador.tres"))
	var golpes := [0]
	boneco.golpeado.connect(func(_vida: int) -> void: golpes[0] += 1)
	p.teleportar(Vector3(boneco.global_position.x - 6.0, 0.5, 0.0))
	await _fisica(20)
	await _golpear(p)
	await _fisica(30)
	conferir(golpes[0] == 1, "o grampo voa 6 m e acerta o boneco (acertos %d)" % golpes[0])
	conferir(Habitos.acertos("Grampo") == 1, "o acerto de longe conta no hábito")


func _tocar(acao: StringName) -> void:
	Input.action_press(acao)
	await _fisica(3)
	Input.action_release(acao)


func teste_arte_do_gpt_ligada() -> void:
	for nome in ["chave", "carimbo", "relogio"]:
		var arma: Arma = load("res://dados/armas/%s.tres" % nome)
		conferir(arma.modelo != null, "%s tem modelo (A4)" % nome)
		conferir(arma.onomatopeia_imagem != null, "%s tem onomatopeia desenhada (A6)" % nome)
	for nome in ["botao", "bilhete", "ponteiro", "lacre", "luva", "sabao"]:
		var reliquia: Reliquia = load("res://dados/reliquias/%s.tres" % nome)
		conferir(reliquia.modelo != null and reliquia.icone != null, "%s tem modelo e ícone (A5)" % nome)
	var p := await _abrir_sala(SANDBOX)
	conferir(not _sala.find_children("*", "MultiMeshInstance3D", true, false).is_empty(), "o sandbox usa o kit do guichê (A3)")
	p.equipar_arma(load("res://dados/armas/chave.tres"))
	await _fisica(2)
	var mao := p.find_children("*", "BoneAttachment3D", true, false)
	conferir(not mao.is_empty() and not mao[0].find_children("*", "MeshInstance3D", true, false).is_empty(), "a chave aparece na mão")


func _tem_tic(alvo: Node) -> bool:
	for filho in alvo.get_children():
		if filho is Label3D and filho.text.contains("tic"):
			return true
	return false


# ---------- 3D em terceira pessoa (arena) ----------

func _abrir_arena() -> Heroi:
	_sala = ARENA.instantiate()
	add_child(_sala)
	await _fisica(20)
	var h: Heroi = _sala.get_node("Heroi")
	h.quadro_no_final = false
	h.quadros_de_pausa = 0
	return h


func _boneco_da_arena() -> Combatente:
	return _sala.get_node("Inimigos/Boneco")


## Um inimigo de verdade num ponto, olhando para o herói.
func _inimigo_em(ponto: Vector3) -> Combatente:
	var c := Combatente.new()
	c.position = ponto
	_sala.get_node("Inimigos").add_child(c)
	return c


func _segurar(acao: StringName, quadros: int) -> void:
	Input.action_press(acao)
	await _fisica(quadros)
	Input.action_release(acao)


func _golpe_3d(h: Heroi, acao: StringName = &"atacar") -> void:
	Input.action_press(acao)
	await _fisica(2)
	Input.action_release(acao)
	var limite := 120
	while h.atacando and limite > 0:
		await get_tree().physics_frame
		limite -= 1
	await _fisica(2)


func teste_heroi_anda_para_onde_a_camera_olha() -> void:
	var h := await _abrir_arena()
	var camera: CameraOrbita = _sala.get_node("Camera")
	var p0 := h.global_position
	Input.action_press(&"cima")
	await _fisica(30)
	Input.action_release(&"cima")
	var d := h.global_position - p0
	conferir(d.z < -2.0 and absf(d.x) < 0.3, "W anda para longe da câmera (-Z) (andou %s)" % d)
	conferir(h.olhar.dot(Vector3.FORWARD) > 0.9, "o corpo vira para onde anda")
	await _fisica(20)
	camera.giro = PI / 2
	camera.girar(0, 0)
	await _fisica(2)
	p0 = h.global_position
	Input.action_press(&"cima")
	await _fisica(30)
	Input.action_release(&"cima")
	d = h.global_position - p0
	conferir(d.x < -2.0 and absf(d.z) < 0.5, "com a câmera girada, W anda para o novo lado (andou %s)" % d)


func teste_heroi_pula_e_volta_ao_chao() -> void:
	var h := await _abrir_arena()
	var y0 := h.global_position.y
	var maior := y0
	Input.action_press(&"pular")
	for i in 60:
		await get_tree().physics_frame
		maior = maxf(maior, h.global_position.y)
	Input.action_release(&"pular")
	conferir(maior - y0 > 2.2, "o pulo sobe uns 2,6 m (subiu %.2f)" % (maior - y0))
	await _fisica(30)
	conferir(h.is_on_floor(), "volta ao chão")


func teste_heroi_dash_atravessa_o_golpe() -> void:
	var h := await _abrir_arena()
	var p0 := h.global_position
	Input.action_press(&"dash")
	await _fisica(3)
	Input.action_release(&"dash")
	conferir(h.em_dash and h.invulneravel, "no dash fica invulnerável")
	conferir(not h.tomar_dano(1, h.global_position + Vector3.FORWARD), "dano no dash não pega")
	await _fisica(20)
	var andou := (h.global_position - p0).length()
	conferir(andou > 3.0, "o dash leva longe (%.2f m)" % andou)
	conferir(not h.invulneravel, "depois do dash volta a levar dano")


func teste_combo_3d_no_boneco() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	h.teleportar(boneco.global_position + Vector3(0, 0.1, 1.6))
	h.virar_para(Vector3.FORWARD)
	await _fisica(10)
	var nomes: Array = []
	h.golpe_acertou.connect(func(nome: String, tipo: StringName) -> void: nomes.append(tipo))
	await _golpe_3d(h)
	await _golpe_3d(h)
	await _fisica(int(h.pausa_do_final * 60) + 4)
	conferir(h.final_pausado_pronto(), "esperando, o final pausado fica pronto (AGORA!)")
	await _golpe_3d(h)
	conferir(nomes == [&"golpe_1", &"golpe_2", &"final_pausado"], "três golpes em ritmo, o último pausado (%s)" % [nomes])


func teste_mira_automatica_vira_para_o_inimigo() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	# O boneco fica à direita; o herói olha para a frente.
	h.teleportar(boneco.global_position + Vector3(-2.0, 0.1, 0.6))
	h.virar_para(Vector3.FORWARD)
	await _fisica(10)
	var acertos := [0]
	h.acertou.connect(func(_a: Node3D) -> void: acertos[0] += 1)
	await _golpe_3d(h)
	conferir(acertos[0] == 1, "o golpe vira sozinho e acerta o boneco ao lado")
	conferir(h.olhar.dot(Vector3.RIGHT) > 0.8, "o herói ficou olhando para o boneco")


func teste_trava_no_alvo_e_solta() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	h.teleportar(boneco.global_position + Vector3(3.0, 0.1, 6.0))
	await _fisica(5)
	await _tocar(&"travar")
	conferir(h.alvo_travado == boneco, "Tab trava no boneco à frente")
	Input.action_press(&"mover_direita")
	await _fisica(30)
	Input.action_release(&"mover_direita")
	var para := boneco.global_position - h.global_position
	para.y = 0
	conferir(h.olhar.dot(para.normalized()) > 0.95, "andando de lado, segue olhando o alvo")
	await _tocar(&"travar")
	conferir(h.alvo_travado == null, "Tab de novo solta")


func teste_lancador_joga_para_cima() -> void:
	var h := await _abrir_arena()
	var c := _inimigo_em(Vector3(0, 0.2, -2))
	c.ia = false
	h.teleportar(Vector3(0, 0.2, -0.4))
	h.virar_para(Vector3.FORWARD)
	await _fisica(15)
	var y0 := c.global_position.y
	Input.action_press(&"lancar")
	await _fisica(2)
	Input.action_release(&"lancar")
	var maior := y0
	var herói_alto := h.global_position.y
	for i in 30:
		await get_tree().physics_frame
		maior = maxf(maior, c.global_position.y)
		herói_alto = maxf(herói_alto, h.global_position.y)
	conferir(maior - y0 > 1.2, "Q joga o inimigo para cima (%.2f m)" % (maior - y0))
	conferir(herói_alto > 1.0, "o herói sobe junto")


func teste_mergulho_bate_em_volta() -> void:
	var h := await _abrir_arena()
	var a := _inimigo_em(Vector3(1.5, 0.2, 0))
	var b := _inimigo_em(Vector3(-1.5, 0.2, 0.5))
	a.ia = false
	b.ia = false
	h.teleportar(Vector3(0, 4.0, 0))
	await _fisica(3)
	await _tocar(&"abaixar")
	await _fisica(30)
	conferir(a.vida < a.vida_maxima and b.vida < b.vida_maxima, "C no ar desce e acerta os dois em volta")


func teste_arco_acerta_de_longe() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	h.equipar_arma(load("res://dados/armas_rpg/arco.tres"))
	h.teleportar(boneco.global_position + Vector3(0, 0.1, 10.0))
	await _fisica(5)
	h.travar(boneco)
	var acertos := [0]
	h.acertou.connect(func(_a: Node3D) -> void: acertos[0] += 1)
	await _golpe_3d(h)
	await _fisica(30)
	conferir(acertos[0] == 1, "a flecha acerta o alvo travado a 10 m")


func teste_corrente_puxa_o_inimigo() -> void:
	var h := await _abrir_arena()
	var c := _inimigo_em(Vector3(0, 0.2, -6))
	c.ia = false
	h.equipar_arma(load("res://dados/armas_rpg/lanterna.tres"))
	h.teleportar(Vector3(0, 0.2, 3))
	await _fisica(10)
	h.travar(c)
	await _golpe_3d(h)
	await _fisica(60)
	var dist := c.global_position.distance_to(h.global_position)
	conferir(dist < 3.5, "a lanterna puxa o inimigo de 9 m para perto (ficou a %.2f m)" % dist)


func teste_inimigo_avisa_antes_de_bater() -> void:
	var h := await _abrir_arena()
	h.teleportar(Vector3(0, 0.2, 5))
	var c := _inimigo_em(Vector3(0, 0.2, 2))
	c.virar_para(Vector3.BACK)
	await _fisica(30)
	conferir(c.estado == Combatente.Estado.AVISO, "perto, ele para e avisa (estado %d)" % c.estado)
	conferir(h.vida == h.vida_maxima, "o aviso não tira vida")
	await _fisica(40)
	conferir(h.vida < h.vida_maxima, "parado na área vermelha, leva o golpe")


func teste_dash_tira_da_area_do_golpe() -> void:
	var h := await _abrir_arena()
	h.teleportar(Vector3(0, 0.2, 5))
	var c := _inimigo_em(Vector3(0, 0.2, 2))
	c.virar_para(Vector3.BACK)
	await _fisica(30)
	Input.action_press(&"mover_direita")
	await _tocar(&"dash")
	await _fisica(20)
	Input.action_release(&"mover_direita")
	await _fisica(30)
	conferir(h.vida == h.vida_maxima, "o dash para o lado escapa do golpe avisado")
	conferir(c.estado != Combatente.Estado.AVISO, "ele bateu no vazio")


func teste_deslizar_passa_no_tunel() -> void:
	var h := await _abrir_arena()
	h.teleportar(Vector3(10, 0.2, 18))
	h.virar_para(Vector3.FORWARD)
	await _fisica(10)
	Input.action_press(&"cima")
	await _fisica(40)
	conferir(h.global_position.z > 16.0, "em pé, a viga baixa segura (z %.2f)" % h.global_position.z)
	await _tocar(&"abaixar")
	await _fisica(50)
	Input.action_release(&"cima")
	conferir(h.global_position.z < 11.5, "deslizando, passa por baixo (z %.2f)" % h.global_position.z)


func teste_pegar_arma_no_pedestal() -> void:
	var h := await _abrir_arena()
	var botao: Botao = _sala.get_node("Estacoes/Arma_machado")
	h.teleportar(botao.global_position + Vector3(0, 0.2, 0))
	await _fisica(10)
	await _apertar_f()
	conferir(h.arma and h.arma.id == &"machado", "F no pedestal pega o machado")


func teste_lanca_alcanca_mais_e_machado_pega_em_volta() -> void:
	var h := await _abrir_arena()
	h.teleportar(Vector3(0, 0.2, 0))
	h.virar_para(Vector3.FORWARD)
	await _fisica(5)
	h.tipo_golpe = &"golpe_1"
	h.equipar_arma(load("res://dados/armas_rpg/lanca.tres"))
	conferir(h.golpe_pega(Vector3(0, 0, -3.4)), "a lança alcança 3,4 m à frente")
	conferir(not h.golpe_pega(Vector3(2.0, 0, -1.0)), "a lança não pega do lado")
	h.equipar_arma(load("res://dados/armas_rpg/adagas.tres"))
	conferir(not h.golpe_pega(Vector3(0, 0, -3.4)), "as adagas não alcançam tão longe")
	h.equipar_arma(load("res://dados/armas_rpg/machado.tres"))
	conferir(h.golpe_pega(Vector3(2.0, 0, -0.2)), "o machado pega do lado")


func teste_pulo_duplo() -> void:
	var h := await _abrir_arena()
	var y0 := h.global_position.y
	await _segurar(&"pular", 14)
	await _fisica(4)
	var no_topo := h.global_position.y
	await _segurar(&"pular", 14)
	var maior := no_topo
	for i in 40:
		await get_tree().physics_frame
		maior = maxf(maior, h.global_position.y)
	conferir(maior > no_topo + 1.5, "o segundo pulo sobe de novo no ar (%.2f -> %.2f)" % [no_topo, maior])
	await _fisica(60)
	await _segurar(&"pular", 14)
	await _fisica(16)
	var alto := h.global_position.y
	await _segurar(&"pular", 14)
	await _fisica(10)
	await _segurar(&"pular", 14)
	await _fisica(20)
	conferir(h.global_position.y < alto + 3.0, "só um pulo extra por vez no ar")
	conferir(maior - y0 > 3.0, "com o pulo duplo chega mais alto que o pulo simples")


func teste_rasteira_joga_o_inimigo_longe() -> void:
	var h := await _abrir_arena()
	var c := _inimigo_em(Vector3(0, 0.2, 1.5))
	c.ia = false
	h.teleportar(Vector3(0, 0.2, 4))
	h.virar_para(Vector3.FORWARD)
	await _fisica(15)
	var z0 := c.global_position.z
	Input.action_press(&"cima")
	await _fisica(2)
	await _tocar(&"abaixar")
	await _fisica(30)
	Input.action_release(&"cima")
	conferir(c.vida < c.vida_maxima, "a rasteira tira vida")
	conferir(c.global_position.z < z0 - 2.0, "o inimigo voa para longe na direção do deslize (%.2f -> %.2f)" % [z0, c.global_position.z])
	conferir(h.global_position.z < z0, "o herói passa por ele")


func teste_combo_no_ar_depois_do_lancador() -> void:
	var h := await _abrir_arena()
	var c := _inimigo_em(Vector3(0, 0.2, -1.5))
	c.ia = false
	c.vida_maxima = 99
	c.vida = 99
	h.teleportar(Vector3(0, 0.2, 0))
	h.virar_para(Vector3.FORWARD)
	await _fisica(15)
	await _tocar(&"lancar")
	await _fisica(36)
	conferir(c.global_position.y > 2.5 and h.global_position.y > 2.5,
		"os dois sobem juntos (inimigo %.2f, herói %.2f)" % [c.global_position.y, h.global_position.y])
	var acertos := [0]
	h.acertou.connect(func(_a: Node3D) -> void: acertos[0] += 1)
	await _golpe_3d(h)
	await _golpe_3d(h)
	conferir(acertos[0] == 2 and c.global_position.y > 1.8, "dois golpes no ar e ele segue lá em cima (%.2f)" % c.global_position.y)
	await _golpe_3d(h)
	await _fisica(12)
	conferir(c.is_on_floor(), "o final no ar crava ele no chão")


func teste_escudo_ricocheteia_e_volta() -> void:
	var h := await _abrir_arena()
	var inimigos: Array[Combatente] = []
	_boneco_da_arena().queue_free()
	for x in [-2.5, 0.0, 2.5]:
		var c := _inimigo_em(Vector3(x, 0.2, -6))
		c.ia = false
		inimigos.append(c)
	h.equipar_arma(load("res://dados/armas_rpg/escudo.tres"))
	h.teleportar(Vector3(0, 0.2, 2))
	await _fisica(10)
	h.travar(inimigos[1])
	await _golpe_3d(h)
	await _fisica(10)
	conferir(is_instance_valid(h._escudo), "o escudo está no ar")
	var antes := h.passo_do_combo()
	await _golpe_3d(h)
	conferir(h.passo_do_combo() == antes, "com o escudo no ar, não joga outro")
	await _fisica(90)
	var acertados := 0
	for c in inimigos:
		if c.vida < c.vida_maxima:
			acertados += 1
	conferir(acertados == 3, "o escudo pula e acerta os três (%d)" % acertados)
	conferir(not is_instance_valid(h._escudo), "e volta para a mão")


func teste_magia_rebobinar() -> void:
	var h := await _abrir_arena()
	h.equipar_magia(load("res://dados/magias/rebobinar.tres"))
	var p0 := h.global_position
	Input.action_press(&"cima")
	await _fisica(100)
	Input.action_release(&"cima")
	h.tomar_dano(2, h.global_position + Vector3.FORWARD)
	await _fisica(20)
	conferir(h.vida == h.vida_maxima - 2, "levou o golpe")
	await _tocar(&"magia")
	conferir(h.vida == h.vida_maxima, "rebobinar devolve a vida de antes")
	conferir(h.global_position.distance_to(p0) < h.global_position.distance_to(p0 + Vector3.FORWARD * 30.0), "volta para trás no caminho")
	conferir(h.recarga_da_magia() > 0.9, "a magia entra em recarga")


func teste_magia_mao_da_lembranca() -> void:
	var h := await _abrir_arena()
	h.equipar_magia(load("res://dados/magias/mao.tres"))
	var a := _inimigo_em(Vector3(0, 0.2, -6))
	var b := _inimigo_em(Vector3(1.5, 0.2, -6.5))
	a.ia = false
	b.ia = false
	h.teleportar(Vector3(0, 0.2, 2))
	await _fisica(10)
	h.travar(a)
	await _tocar(&"magia")
	var maior := 0.0
	for i in 60:
		await get_tree().physics_frame
		maior = maxf(maior, b.global_position.y)
	conferir(a.vida < a.vida_maxima and b.vida < b.vida_maxima, "a mão acerta os dois no círculo")
	conferir(maior > 1.0, "e joga para cima (%.2f)" % maior)


func teste_magia_sombra_repete_e_troca() -> void:
	var h := await _abrir_arena()
	h.equipar_magia(load("res://dados/magias/sombra.tres"))
	h.teleportar(Vector3(0, 0.2, 4))
	h.virar_para(Vector3.FORWARD)
	await _fisica(10)
	await _tocar(&"magia")
	await _fisica(20)
	conferir(is_instance_valid(h.sombra), "F solta a sombra")
	var la := h.sombra.global_position
	conferir(la.z < -1.0, "a sombra corre para a frente (z %.2f)" % la.z)
	var c := _inimigo_em(la + Vector3(0, 0.2, -1.4))
	c.ia = false
	await _fisica(10)
	h.virar_para(Vector3.FORWARD)
	await _golpe_3d(h)
	conferir(c.vida < c.vida_maxima, "o golpe do herói sai também pela sombra")
	await _tocar(&"magia")
	conferir(h.global_position.distance_to(la) < 0.5, "F de novo troca de lugar com a sombra")


func teste_so_dois_atacam_de_uma_vez() -> void:
	var h := await _abrir_arena()
	h.teleportar(Vector3(0, 0.2, 8))
	var inimigos: Array[Combatente] = []
	for x in [-3.0, -1.0, 1.0, 3.0]:
		var c := _inimigo_em(Vector3(x, 0.2, 5))
		c.virar_para(Vector3.BACK)
		inimigos.append(c)
	var maior := 0
	for i in 120:
		await get_tree().physics_frame
		var atacando := 0
		for c in inimigos:
			if is_instance_valid(c) and c.estado == Combatente.Estado.AVISO:
				atacando += 1
		maior = maxi(maior, atacando)
	conferir(maior >= 1 and maior <= 2, "no máximo dois avisam ao mesmo tempo (%d)" % maior)



# ---------- Itens e projéteis ----------

func _item(id: String) -> Item:
	return load("res://dados/itens/%s.tres" % id)


func teste_itens_mudam_a_ficha_do_heroi() -> void:
	var h := await _abrir_arena()
	var vida0 := h.vida_maxima
	var vel0 := h.velocidade
	h.bolsa.pegar(_item("coracao"))
	conferir(h.vida_maxima == vida0 + 3 and h.vida == h.vida_maxima, "o Coração dá 3 de vida (%d)" % h.vida_maxima)
	h.bolsa.pegar(_item("botas"))
	conferir(h.velocidade > vel0 * 1.15 and h.dashes_seguidos == 2, "as Botas dão velocidade e um dash a mais")
	h.bolsa.pegar(_item("anel"))
	h.bolsa.pegar(_item("dente"))
	conferir(not h.bolsa.tem(&"coracao") and h.bolsa.tem(&"dente"), "com os três espaços cheios, troca o mais antigo")
	conferir(h.vida_maxima == vida0 and h.vida <= h.vida_maxima, "sem o Coração, a vida volta ao normal")
	# Dois dashes seguidos com as Botas.
	await _fisica(40)
	await _tocar(&"dash")
	await _fisica(14)
	var dashes := [0]
	h.dash_comecou.connect(func() -> void: dashes[0] += 1)
	await _tocar(&"dash")
	conferir(dashes[0] == 1, "o segundo dash sai logo depois do primeiro")


func teste_frasco_cura() -> void:
	var h := await _abrir_arena()
	await _fisica(5)
	h.bolsa.pegar(_item("frasco"))
	conferir(h.bolsa.tem(&"frasco"), "leva o frasco")
	h.tomar_dano(4, h.global_position + Vector3.FORWARD)
	await _fisica(70)
	var antes := h.vida
	var espaco := h.bolsa.espaco_de(&"frasco")
	await _tocar(Bolsa.ACOES[espaco])
	conferir(h.vida == antes + 3, "o frasco cura 3 (%d -> %d)" % [antes, h.vida])
	conferir(h.bolsa.cargas(espaco) == 1, "e gasta uma carga")


func teste_ampulheta_vira_estatua() -> void:
	var h := await _abrir_arena()
	h.bolsa.pegar(_item("ampulheta"))
	h.teleportar(Vector3(0, 0.2, 5))
	var c := _inimigo_em(Vector3(0, 0.2, 3.2))
	c.virar_para(Vector3.BACK)
	await _fisica(20)
	conferir(h.bolsa.usar(0), "usa a ampulheta")
	conferir(h.estatua() and h.escondido, "o herói vira estátua")
	await _fisica(100)
	conferir(h.vida == h.vida_maxima, "nada o atinge enquanto é estátua")
	await _fisica(40)
	conferir(not h.estatua() and not h.invulneravel, "depois de 2 s volta ao normal")
	conferir(not h.bolsa.usar(0), "e a ampulheta fica em recarga")


func teste_espelho_chama_os_inimigos() -> void:
	var h := await _abrir_arena()
	h.bolsa.pegar(_item("espelho"))
	h.teleportar(Vector3(0, 0.2, 6))
	h.virar_para(Vector3.FORWARD)
	var c := _inimigo_em(Vector3(-4, 0.2, -2))
	await _fisica(10)
	h.bolsa.usar(0)
	var reflexo := get_tree().get_first_node_in_group(&"isca") as Node3D
	conferir(reflexo != null, "o espelho solta um reflexo")
	await _fisica(1)
	conferir(c._heroi() == reflexo, "o inimigo mira no reflexo")
	await _fisica(200)
	conferir(get_tree().get_first_node_in_group(&"isca") == null, "o reflexo se parte")


func teste_pedra_trovao_pula_nos_inimigos() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	h.bolsa.pegar(_item("pedra_trovao"))
	var outros: Array[Combatente] = []
	for x in [-2.0, 2.0]:
		var c := _inimigo_em(boneco.global_position + Vector3(x, 0.1, -1.0))
		c.ia = false
		outros.append(c)
	h.teleportar(boneco.global_position + Vector3(0, 0.1, 1.6))
	await _fisica(10)
	h.travar(boneco)
	for i in 4:
		await _golpe_3d(h)
		await _fisica(30)
	var feridos := 0
	for c in outros:
		if c.vida < c.vida_maxima:
			feridos += 1
	conferir(feridos == 2, "no 4º golpe o raio pula nos outros dois (%d)" % feridos)


func teste_lamina_eco_depois_da_magia() -> void:
	var h := await _abrir_arena()
	h.bolsa.pegar(_item("lamina_eco"))
	h.equipar_magia(load("res://dados/magias/rebobinar.tres"))
	await _fisica(20)
	h.tomar_dano(1, h.global_position + Vector3.FORWARD)
	await _fisica(70)
	await _tocar(&"magia")
	conferir(h.bonus_proximo_golpe == 3, "a magia carrega a lâmina")
	var c := _inimigo_em(h.global_position + Vector3(0, 0, -1.6))
	c.ia = false
	c.vida_maxima = 20
	c.vida = 20
	await _fisica(5)
	h.travar(c)
	await _golpe_3d(h)
	await _fisica(20)
	conferir(c.vida_maxima - c.vida >= 4, "o golpe seguinte tira 3 a mais (%d)" % (c.vida_maxima - c.vida))
	conferir(h.bonus_proximo_golpe == 0, "e só o primeiro")


func teste_projeteis_tem_cara_propria() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	h.teleportar(boneco.global_position + Vector3(0, 0.1, 9.0))
	await _fisica(5)
	h.travar(boneco)
	var estilos := {}
	_sala.child_entered_tree.connect(func(no: Node) -> void:
		if no is Projetil:
			(func() -> void: estilos[(no as Projetil).estilo] = true).call_deferred())
	for nome in ["arco", "lanterna", "escudo"]:
		h.equipar_arma(load("res://dados/armas_rpg/%s.tres" % nome))
		await _fisica(40)
		await _golpe_3d(h)
		await _fisica(80)
	conferir(estilos.has(&"flecha") and estilos.has(&"lanterna") and estilos.has(&"escudo"), "flecha, lanterna e escudo voam com cara própria (%s)" % str(estilos.keys()))
	var rastros := 0
	for no in _sala.get_children():
		if no is Rastro3D:
			rastros += 1
	conferir(rastros == 0, "os rastros somem depois (%d)" % rastros)



# ---------- Troca de arma ----------

func teste_pedestal_guarda_a_arma_nas_costas() -> void:
	var h := await _abrir_arena()
	var espada := h.arma
	var botao: Botao = _sala.get_node("Estacoes/Arma_machado")
	h.teleportar(botao.global_position + Vector3(0, 0.2, 0))
	await _fisica(10)
	await _apertar_f()
	conferir(h.arma.id == &"machado" and h.arma_reserva() == espada, "pega o machado e guarda a espada nas costas")
	await _tocar(&"trocar_arma")
	conferir(h.arma == espada and h.arma_reserva().id == &"machado", "X troca para a espada")
	botao = _sala.get_node("Estacoes/Arma_lanca")
	h.teleportar(botao.global_position + Vector3(0, 0.2, 0))
	await _fisica(10)
	await _apertar_f()
	conferir(h.arma.id == &"lanca" and h.arma_reserva().id == &"machado", "com as duas cheias, troca a da mão")


func teste_dash_desfaz_o_corpo_em_sombra() -> void:
	var h := await _abrir_arena()
	h.teleportar(Vector3(-6, 0.2, 10))
	await _fisica(10)
	var material: ShaderMaterial = h._materiais_corpo[0]
	conferir(material.next_pass != null, "o corpo tem contorno antes do dash")
	Input.action_press(&"mover_direita")
	await _tocar(&"dash")
	await _fisica(3)
	conferir(h.em_dash and h._desfeito > 0.9, "no dash o corpo some (vira sombra)")
	conferir(material.next_pass == null, "sem contorno durante a sombra (não deixa silhueta)")
	conferir(is_instance_valid(h._folha_sombra), "a sombra desenhada (A14) corre no lugar do corpo")
	var folhas := _sala.find_children("*", "Sprite3D", true, false).filter(
		func(n: Node) -> bool: return (n as Sprite3D).texture == FolhaEfeito.textura("dash_sombra_rastro"))
	conferir(folhas.size() >= 2, "e deixa pedaços de sombra no caminho (%d)" % folhas.size())
	Input.action_release(&"mover_direita")
	await _fisica(40)
	conferir(not h.em_dash and h._desfeito < 0.01, "depois do dash o corpo volta inteiro")
	conferir(not is_instance_valid(h._folha_sombra), "e a sombra desenhada some")
	conferir(material.next_pass != null, "o contorno volta")


func teste_arma_reserva_aparece_nas_costas() -> void:
	var h := await _abrir_arena()
	var espada := h.arma
	conferir(not is_instance_valid(h._arma_costas), "com uma arma só, as costas ficam vazias")
	h.pegar_arma(load("res://dados/armas_rpg/lanca.tres"))
	await _fisica(2)
	conferir(is_instance_valid(h._arma_costas) and h._arma_costas is BoneAttachment3D
		and (h._arma_costas as BoneAttachment3D).bone_name == "tronco", "a espada vai para as costas")
	conferir(not h._arma_costas.find_children("*", "MeshInstance3D", true, false).is_empty(), "e aparece lá")
	var mao: CartaoArma = _sala._cartao_mao
	var costas: CartaoArma = _sala._cartao_costas
	conferir(mao._nome.text == "Lança" and costas._nome.text == espada.nome, "os cartões do HUD mostram as duas")
	h.trocar_arma()
	await _fisica(2)
	conferir(mao._nome.text == espada.nome and costas._nome.text == "Lança", "a troca vira os cartões")
	conferir(is_instance_valid(h._arma_costas), "a lança foi para as costas")


func teste_corpo_vivo_balanca_na_corrida() -> void:
	var h := await _abrir_arena()
	h.teleportar(Vector3(-6, 0.2, 10))
	conferir(h.corpo_vivo != null, "o herói tem o corpo vivo")
	var esqueleto := h.corpo_vivo.get_skeleton()
	var tronco := esqueleto.find_bone("tronco")
	Input.action_press(&"mover_direita")
	var giros: Array[float] = []
	for i in 40:
		await _fisica(2)
		giros.append(esqueleto.get_bone_global_pose(tronco).basis.get_euler().y)
	Input.action_release(&"mover_direita")
	var menor: float = giros.min()
	var maior: float = giros.max()
	conferir(maior - menor > 0.15, "o tronco torce com o passo (%.2f rad)" % (maior - menor))
	await _golpe_3d(h)
	conferir(h.corpo_vivo.livre < 1.0, "no golpe o corpo vivo larga os braços")


func teste_teclas_do_jeito_valorant() -> void:
	var esperado := {&"lancar": KEY_C, &"habilidade": KEY_Q, &"assinatura": KEY_E, &"suprema": KEY_X,
		&"abaixar": KEY_V, &"interagir": KEY_F, &"magia": KEY_F, &"arma_1": KEY_1, &"arma_2": KEY_2,
		&"item_1": KEY_3, &"item_2": KEY_4, &"item_3": KEY_5}
	for acao in esperado:
		var achou := false
		for e in InputMap.action_get_events(acao):
			if e is InputEventKey and (e as InputEventKey).physical_keycode == esperado[acao]:
				achou = true
		conferir(achou, "%s na tecla %s" % [acao, OS.get_keycode_string(esperado[acao])])


func teste_teclas_1_e_2_trocam_a_arma() -> void:
	var h := await _abrir_arena()
	var espada := h.arma
	h.pegar_arma(load("res://dados/armas_rpg/arco.tres"))
	conferir(h.arma.id == &"arco" and h.armas[1] == espada, "o arco vai para a mão (espaço 1), a espada para as costas (espaço 2)")
	await _tocar(&"arma_2")
	conferir(h.arma == espada, "2 põe a espada na mão")
	await _tocar(&"arma_2")
	conferir(h.arma == espada, "2 de novo não troca")
	await _tocar(&"arma_1")
	conferir(h.arma.id == &"arco", "1 põe o arco na mão")


func teste_f_perto_do_altar_nao_solta_magia() -> void:
	var h := await _abrir_arena()
	h.equipar_magia(load("res://dados/magias/nevoa.tres"))
	var botao: Botao = _sala.get_node("Estacoes/Arma_machado")
	h.teleportar(botao.global_position + Vector3(0, 0.2, 0))
	await _fisica(10)
	await _apertar_f()
	conferir(h.arma.id == &"machado", "F pega a arma")
	conferir(h.recarga_da_magia() == 0.0, "e não gasta a magia")


func teste_espada_corte_em_linha() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	h.teleportar(boneco.global_position + Vector3(0, 0.1, 4.0))
	h.virar_para(Vector3.FORWARD)
	await _fisica(10)
	var antes := boneco.vida
	var z0 := h.global_position.z
	await _tocar(&"habilidade")
	await _fisica(20)
	conferir(boneco.vida < antes or boneco.imortal, "o corte acerta o boneco")
	conferir(h.habilidades._cortados.has(boneco), "o boneco estava no caminho")
	conferir(z0 - h.global_position.z > 3.5, "avança uns 5 m (%.1f)" % (z0 - h.global_position.z))
	conferir(not h.habilidades.pronta(&"q"), "o Q entra em recarga")
	conferir(h.habilidades.lembranca > 0.0, "o acerto enche a Lembrança")
	conferir(not h.invulneravel, "acabou o corte, o herói pode ser atingido de novo")


func teste_espada_aparar_devolve_o_golpe() -> void:
	var h := await _abrir_arena()
	h.teleportar(Vector3(-6, 0.2, 10))
	var inimigo := _inimigo_em(Vector3(-6, 0.2, 8.5))
	await _fisica(5)
	var vida_inimigo := inimigo.vida
	await _tocar(&"assinatura")
	conferir(h.habilidades.aparando(), "E: o herói apara")
	var tomou := h.tomar_dano(1, inimigo.global_position)
	conferir(not tomou and h.vida == h.vida_maxima, "aparando, não toma dano")
	await _fisica(2)
	conferir(not is_instance_valid(inimigo) or inimigo.vida < vida_inimigo, "e devolve o golpe")
	conferir(is_instance_valid(inimigo) and inimigo.esta_preso() or not is_instance_valid(inimigo), "quem bateu fica preso")
	conferir(h.habilidades.segundos(&"e") <= 2.0, "aparar certo recarrega rápido")
	await _fisica(40)
	conferir(h.tomar_dano(1, Vector3(-6, 0.2, 8.5)), "fora do aparar, toma dano normal")


func teste_espada_suprema_mil_cortes() -> void:
	var h := await _abrir_arena()
	h.teleportar(Vector3(-6, 0.2, 10))
	await _fisica(5)
	await _tocar(&"suprema")
	conferir(not h.habilidades.em_suprema(), "sem a Lembrança cheia, a X não sai")
	var a := _inimigo_em(Vector3(-6, 0.2, 6.5))
	var b := _inimigo_em(Vector3(-3, 0.2, 9))
	a.vida = 50
	b.vida = 50
	await _fisica(2)
	h.habilidades.ganhar(Habilidades.LEMBRANCA_MAX)
	var cortes: Array[String] = []
	h.golpe_acertou.connect(func(n: String, _t: StringName) -> void: cortes.append(n))
	await _tocar(&"suprema")
	conferir(h.habilidades.em_suprema() and h.habilidades.lembranca == 0.0, "cheia, a X sai e gasta tudo")
	var onde := h.global_position
	await _fisica(4)
	conferir(h.invulneravel and h._desfeito > 0.5, "o herói vira sombra e não pode ser atingido")
	await _fisica(90)
	conferir(not h.habilidades.em_suprema(), "a suprema acaba")
	conferir(cortes.count("Mil cortes") == Habilidades.SUPREMA_GOLPES, "%d cortes" % cortes.count("Mil cortes"))
	conferir(a.vida < 50 and b.vida < 50, "os dois inimigos levaram cortes")
	conferir(not h.invulneravel and h._desfeito < 0.1, "o herói volta inteiro")
	conferir(h.global_position.distance_to(onde) < 0.3, "sem pular de um lado para o outro (a câmera fica firme)")
	conferir(not h.escondido, "e volta a ser visto")
	conferir(h.habilidades.lembranca == 0.0, "os cortes da suprema não enchem a Lembrança")


## Arena com o herói em (-6, 0.2, 10) olhando para -Z, com a arma dada na mão.
func _kit(arma: String) -> Heroi:
	var h := await _abrir_arena()
	h.equipar_arma(load("res://dados/armas_rpg/%s.tres" % arma))
	h.teleportar(Vector3(-6, 0.2, 10))
	h.virar_para(Vector3.FORWARD)
	await _fisica(5)
	return h


## Um inimigo parado (sem IA) a `d` metros à frente do herói do _kit.
func _parado_a(d: float, lado := 0.0) -> Combatente:
	var c := _inimigo_em(Vector3(-6 + lado, 0.2, 10 - d))
	c.ia = false
	c.vida = 50
	return c


func teste_inimigo_e_o_corretor_animado() -> void:
	var h := await _kit("escudo")
	var c := _parado_a(3.0)
	await _fisica(5)
	conferir(c._corpo_3d != null and c._anim != null, "o inimigo é o Corretor do A12, com animações")
	conferir(_sala.get_node("Inimigos/Boneco")._corpo_3d == null, "o boneco de treino segue de cápsula")
	c.prender(1.0)
	await _fisica(3)
	conferir(c._anim.current_animation == &"atordoado", "preso, toca a animação de atordoado")
	c.lancar(8.0)
	c._timer_preso = 0.0
	await _fisica(3)
	conferir(c._anim.current_animation in [&"lancado", &"no_ar"], "no ar, toca lançado (%s)" % c._anim.current_animation)


func teste_toda_habilidade_tem_icone() -> void:
	var faltam: Array[String] = []
	for id in Habilidades.KITS:
		for tecla in Habilidades.KITS[id]:
			var nome: String = Habilidades.KITS[id][tecla]["nome"]
			if BarraHabilidades.icone_de(nome) == null:
				faltam.append(nome)
	conferir(faltam.is_empty(), "todas as habilidades têm ícone (faltam: %s)" % ", ".join(faltam))


func teste_c_de_cada_arma() -> void:
	# Adagas: a lâmina quica de um no outro.
	var h := await _kit("adagas")
	conferir(h.habilidades.c_proprio(), "as adagas têm C próprio")
	var a := _parado_a(5.0)
	var b := _parado_a(6.0, 3.0)
	await _fisica(3)
	conferir(h.habilidades.usar(&"c"), "C: lâmina que quica")
	await _fisica(60)
	conferir(a.vida < 50 and b.vida < 50, "a lâmina pega os dois (%d, %d)" % [a.vida, b.vida])
	conferir(not h.habilidades.pronta(&"c") and h.habilidades.segundos(&"c") > 2.0, "e o C recarrega")
	a.queue_free()
	b.queue_free()
	# Machado: o giro bate mais na ponta e cura.
	h.equipar_arma(load("res://dados/armas_rpg/machado.tres"))
	h.tomar_dano(2, h.global_position + Vector3.FORWARD)
	await _fisica(70)
	h.teleportar(Vector3(-6, 0.2, 10))
	h.virar_para(Vector3.FORWARD)
	var perto := _parado_a(1.0)
	var ponta := _parado_a(2.6)
	await _fisica(3)
	var vida := h.vida
	conferir(h.habilidades.usar(&"c"), "C: giro")
	await _fisica(30)
	conferir(50 - ponta.vida == 2 and 50 - perto.vida == 1, "a ponta leva 2, o meio 1 (%d, %d)" % [50 - ponta.vida, 50 - perto.vida])
	conferir(h.vida == vida + 1, "e a ponta cura o herói")
	perto.queue_free()
	ponta.queue_free()
	# Lança: estocada reta atravessa.
	h.equipar_arma(load("res://dados/armas_rpg/lanca.tres"))
	h.teleportar(Vector3(-6, 0.2, 10))
	h.virar_para(Vector3.FORWARD)
	var l1 := _parado_a(2.0)
	var l2 := _parado_a(5.0)
	await _fisica(3)
	conferir(h.habilidades.usar(&"c"), "C: estocada")
	conferir(l1.vida < 50 and l2.vida < 50, "atravessa e pega os dois")
	l1.queue_free()
	l2.queue_free()
	# Arco: leque deixa lento.
	h.equipar_arma(load("res://dados/armas_rpg/arco.tres"))
	var f := _parado_a(6.0, 1.5)
	await _fisica(3)
	conferir(h.habilidades.usar(&"c"), "C: leque")
	await _fisica(30)
	conferir(f.vida == 49 and f.esta_lento(), "uma flecha só e fica lento (%d)" % f.vida)
	f.queue_free()
	# Lanterna: o açoite joga quem está atrás para a frente.
	h.equipar_arma(load("res://dados/armas_rpg/lanterna.tres"))
	var atras := _parado_a(-2.5)
	await _fisica(3)
	conferir(h.habilidades.usar(&"c"), "C: açoite")
	await _fisica(30)
	conferir(atras.vida < 50 and atras.global_position.z < 10.0, "quem estava atrás vem para a frente (z %.1f)" % atras.global_position.z)
	atras.queue_free()
	# Escudo: o próximo golpe atordoa.
	h.equipar_arma(load("res://dados/armas_rpg/escudo.tres"))
	var e := _parado_a(2.0)
	await _fisica(3)
	conferir(h.habilidades.usar(&"c") and h.habilidades.golpe_forte(), "C: golpe do escudo")
	conferir(h.habilidades.dano_do_golpe(e, 1) == 2 and e.atordoado(), "o próximo golpe bate +1 e atordoa")
	await _fisica(2)
	conferir(e._estrelas.visible, "e aparecem as estrelas de atordoado")
	# A espada segue com o lançador.
	h.equipar_arma(load("res://dados/armas_rpg/espada.tres"))
	conferir(not h.habilidades.c_proprio(), "a espada usa o lançador no C")


func teste_aparar_sem_golpe_estoca_e_deixa_lento() -> void:
	var h := await _kit("espada")
	var c := _parado_a(3.5)
	await _fisica(3)
	conferir(h.habilidades.usar(&"e"), "E: aparar")
	await _fisica(45)
	conferir(not h.habilidades.aparando() and c.vida < 50, "no fim, estoca na frente")
	conferir(c.esta_lento() and not c.atordoado(), "sem aparar nada, só deixa lento")


func teste_kit_adagas() -> void:
	var h := await _kit("adagas")
	var c := _parado_a(6.0)
	await _fisica(3)
	conferir(h.habilidades.usar(&"q"), "Q: passo das sombras")
	conferir(h.global_position.distance_to(c.global_position) < 2.0, "aparece junto do alvo")
	conferir(h.bonus_proximo_golpe >= 2, "o próximo golpe bate +2")
	conferir(h.habilidades.usar(&"e") and h.habilidades.marcado() == c, "E marca o alvo")
	conferir(h.habilidades.dano_do_golpe(c, 2) == 4 and h.habilidades.marcado() == null, "o golpe no marcado dobra e gasta a marca")
	var caçador := _inimigo_em(Vector3(-6, 0.2, 5))
	caçador.vida = 50
	await _fisica(20)
	h.habilidades.ganhar(100.0)
	conferir(h.habilidades.usar(&"x"), "X: some na sombra")
	conferir(h.escondido and h.habilidades.sumido(), "fica invisível")
	await _fisica(30)
	conferir(caçador._heroi() == null, "o inimigo perde o herói de vista")
	conferir(h.habilidades.dano_do_golpe(c, 1) == 3 and not h.habilidades.sumido(), "o primeiro golpe bate triplo e revela")
	conferir(not h.escondido, "volta a ser visto")


func teste_kit_machado() -> void:
	var h := await _kit("machado")
	var c := _parado_a(2.0)
	await _fisica(3)
	conferir(h.habilidades.usar(&"q"), "Q: golpe no chão")
	await _fisica(30)
	conferir(c.vida < 50, "o chão racha embaixo do inimigo")
	conferir(h.habilidades.usar(&"e") and h.habilidades.em_furia(), "E: fúria")
	conferir(h.habilidades.dano_do_golpe(c, 2) == 3, "na fúria o golpe bate +1")
	conferir(h.tomar_dano(1, c.global_position) and h._timer_empurrado <= 0.0, "apanha, mas não para")
	var longe := _parado_a(8.0)
	await _fisica(60)
	h.habilidades.ganhar(100.0)
	conferir(h.habilidades.usar(&"x"), "X: racha o chão")
	await _fisica(60)
	conferir(longe.vida < 50, "a rachadura chega a 8 m")


func teste_kit_lanca() -> void:
	var h := await _kit("lanca")
	var c := _parado_a(7.0)
	await _fisica(3)
	var y0 := h.global_position.y
	conferir(h.habilidades.usar(&"q"), "Q: salto com a lança")
	var maior := y0
	for i in 150:
		await _fisica(1)
		maior = maxf(maior, h.global_position.y)
		if not h.habilidades.controla_corpo():
			break
	conferir(maior > y0 + 2.0, "salta alto (%.1f m)" % (maior - y0))
	conferir(not h.habilidades.controla_corpo() and h.is_on_floor(), "e pousa")
	await _fisica(90)  # o salto prendeu e derrubou o alvo
	h.teleportar(Vector3(-6, 0.2, 10))
	h.virar_para(Vector3.FORWARD)
	c.global_position = Vector3(-6, 0.2, 3)
	await _fisica(5)
	conferir(h.habilidades.usar(&"e"), "E: puxão")
	await _fisica(40)
	conferir(c.global_position.distance_to(h.global_position) < 5.0, "o alvo vem até a ponta (%.1f m)" % c.global_position.distance_to(h.global_position))
	h.habilidades.ganhar(100.0)
	conferir(h.habilidades.usar(&"x"), "X: chuva de lanças")
	await _fisica(120)
	conferir(c.vida < 49, "as lanças caem no alvo (%d)" % c.vida)


func teste_kit_arco() -> void:
	var h := await _kit("arco")
	var c := _parado_a(8.0)
	await _fisica(3)
	var z0 := h.global_position.z
	conferir(h.habilidades.usar(&"q"), "Q: recuo")
	await _fisica(50)
	conferir(h.global_position.z > z0 + 1.5, "salta para trás (%.1f m)" % (h.global_position.z - z0))
	conferir(c.vida < 50, "e a flecha acerta")
	var antes := c.vida
	conferir(h.habilidades.usar(&"e"), "E: flecha marcada")
	await _fisica(80)
	var marcado: Node3D = h.habilidades.marcado()
	conferir(marcado != null and marcado.vida < 50, "a flecha persegue e marca quem estiver na mira")
	var alcance := h._alcance()
	h.habilidades.ganhar(100.0)
	conferir(h.habilidades.usar(&"x"), "X: olho de águia")
	conferir(is_equal_approx(h._alcance(), alcance * 2.0), "a flecha vai o dobro de longe (%.0f m)" % h._alcance())
	conferir(h.habilidades.dano_do_golpe(c, 1) == 2, "e bate +1")
	conferir(h.habilidades.durando(&"x") > 7.0, "o HUD mostra o tempo que falta")
	await _fisica(500)
	conferir(not h.habilidades.olho_de_aguia(), "acaba em 8 s")


func teste_kit_lanterna() -> void:
	var h := await _kit("lanterna")
	var c := _parado_a(3.0)
	await _fisica(3)
	conferir(h.habilidades.usar(&"q"), "Q: luz que cega")
	conferir(c.esta_lento() and c._timer_esquecido > 0.0, "quem está na frente fica lento e esquece")
	var d := _parado_a(1.5, 1.0)
	d.global_position = h.global_position + Vector3(1.5, 0, 0)
	await _fisica(2)
	conferir(h.habilidades.usar(&"e"), "E: lanterna no chão")
	await _fisica(70)
	conferir(d.vida < 50 and d.esta_lento(), "perto da lanterna queima e fica lento")
	var e := _parado_a(9.0)
	await _fisica(2)
	h.habilidades.ganhar(100.0)
	conferir(h.habilidades.usar(&"x"), "X: corrente em todos")
	await _fisica(40)
	conferir(e.esta_preso(), "todos ficam presos")
	conferir(e.global_position.distance_to(h.global_position) < 8.0, "e são puxados")


func teste_kit_escudo() -> void:
	var h := await _kit("escudo")
	var c := _parado_a(3.0)
	await _fisica(3)
	var z0 := c.global_position.z
	conferir(h.habilidades.usar(&"q"), "Q: investida")
	await _fisica(20)
	conferir(c.vida < 50 and c.global_position.z < z0 - 2.0, "a investida acerta e empurra longe")
	await _fisica(60)
	conferir(h.habilidades.usar(&"e") and h.habilidades.aparando(), "E: bloqueio")
	conferir(not h.tomar_dano(1, c.global_position), "o bloqueio segura o golpe")
	await _fisica(40)
	h.habilidades.ganhar(100.0)
	conferir(h.habilidades.usar(&"x") and h.habilidades.protegido(), "X: parede de escudos")
	conferir(not h.tomar_dano(1, c.global_position), "nada atravessa a parede")
	c._timer_preso = 0.0  # o bloqueio tinha prendido
	c.global_position = h.global_position + Vector3(0, 0, -1.2)
	await _fisica(20)
	conferir(c.global_position.distance_to(h.global_position) > 1.5, "quem chega perto é empurrado")
	await _fisica(400)
	conferir(not h.habilidades.protegido(), "a parede acaba")


func teste_troca_no_meio_do_combo() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	h.pegar_arma(load("res://dados/armas_rpg/machado.tres"))
	h.trocar_arma()
	await _fisica(70)
	h.teleportar(boneco.global_position + Vector3(0, 0.1, 1.6))
	await _fisica(10)
	h.travar(boneco)
	var nomes: Array[String] = []
	h.golpe_acertou.connect(func(n: String, _t: StringName) -> void: nomes.append(n))
	await _golpe_3d(h)
	conferir(h.passo_do_combo() == 1, "golpe 1 com a espada")
	conferir(h.trocar_arma(), "troca no meio do combo")
	conferir(h.arma.id == &"machado" and h.passo_do_combo() == 1, "o combo continua com o machado")
	await _golpe_3d(h)
	await _fisica(5)
	conferir(nomes.size() == 2 and nomes[1].begins_with("Troca!"), "o golpe seguinte é golpe de troca (%s)" % str(nomes))
	conferir(not h.golpe_de_troca_pronto(), "e o bônus é só no primeiro")



# ---------- Magias novas ----------

func teste_magia_nevoa_negra() -> void:
	var h := await _abrir_arena()
	h.equipar_magia(load("res://dados/magias/nevoa.tres"))
	h.teleportar(Vector3(0, 0.2, 6))
	var perto := _inimigo_em(Vector3(2, 0.2, 3))
	var longe := _inimigo_em(Vector3(0, 0.2, -10))
	await _fisica(20)
	await _tocar(&"magia")
	conferir(perto.esta_lento() and perto._heroi() == null, "quem está perto fica lento e esquece o herói")
	conferir(not longe.esta_lento(), "quem está longe não")
	await _fisica(60)
	conferir(h.vida == h.vida_maxima, "esquecido, ele não bate")
	await _fisica(140)
	conferir(perto._heroi() == h, "depois ele lembra de novo")


func teste_magia_correntes_prendem() -> void:
	var h := await _abrir_arena()
	h.equipar_magia(load("res://dados/magias/correntes.tres"))
	h.teleportar(Vector3(0, 0.2, 6))
	var a := _inimigo_em(Vector3(0, 0.2, 0))
	var b := _inimigo_em(Vector3(1.5, 0.2, -0.5))
	await _fisica(10)
	h.travar(a)
	var pa := a.global_position
	await _tocar(&"magia")
	conferir(a.esta_preso() and b.esta_preso(), "as correntes prendem os dois")
	conferir(a.vida < a.vida_maxima, "e machucam")
	await _fisica(60)
	conferir(a.global_position.distance_to(pa) < 0.3, "preso, não anda (%.2f)" % a.global_position.distance_to(pa))
	await _fisica(80)
	conferir(not a.esta_preso(), "depois de 2 s solta")


func teste_magia_portal_leva_de_um_lado_ao_outro() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	h.equipar_magia(load("res://dados/magias/portal.tres"))
	h.teleportar(Vector3(0, 0.2, 10))
	h.virar_para(Vector3.FORWARD)
	await _fisica(10)
	await _tocar(&"magia")
	conferir(is_instance_valid(h._portal_a) and h.recarga_da_magia() == 0.0, "o primeiro F abre um portal, sem gastar a recarga")
	h.teleportar(Vector3(10, 0.2, 2))
	h.virar_para(Vector3.LEFT)
	await _fisica(10)
	await _tocar(&"magia")
	conferir(is_instance_valid(h._portal_b) and h.recarga_da_magia() > 0.9, "o segundo F abre o par e gasta a recarga")
	# Anda para dentro do portal B (à esquerda) e sai no A, perto do boneco.
	Input.action_press(&"mover_esquerda")
	var saiu := false
	for i in 90:
		await get_tree().physics_frame
		if h.global_position.distance_to(h._portal_a.global_position) < 2.5:
			saiu = true
			break
	Input.action_release(&"mover_esquerda")
	conferir(saiu, "entra num portal e sai no outro")
	# Um tiro também passa.
	h.equipar_arma(load("res://dados/armas_rpg/arco.tres"))
	h.teleportar(Vector3(10, 0.2, 2))
	h.virar_para(Vector3.LEFT)
	await _fisica(60)
	var acertos := [0]
	h.acertou.connect(func(_a: Node3D) -> void: acertos[0] += 1)
	h.travar(null)
	var tiro := Projetil.new()
	tiro.dono = h
	tiro.rumo = Vector3.LEFT
	tiro.alcance = 30.0
	tiro.velocidade = 20.0
	tiro.estilo = &"flecha"
	_sala.add_child(tiro)
	tiro.comecar(h._portal_b.global_position + Vector3.UP * 1.15 + Vector3.RIGHT * 1.0)
	var passou := false
	for i in 40:
		await get_tree().physics_frame
		if is_instance_valid(tiro) and tiro.global_position.distance_to(h._portal_a.global_position + Vector3.UP * 1.15) < 2.0:
			passou = true
			break
	conferir(passou, "a flecha entra num portal e sai no outro")



# ---------- Cancelar e emendar (combos) ----------

func teste_deslizar_e_lancar_em_combo() -> void:
	var h := await _abrir_arena()
	_boneco_da_arena().queue_free()
	h.teleportar(Vector3(0, 0.2, 4))
	h.virar_para(Vector3.FORWARD)
	var c := _inimigo_em(Vector3(0, 0.2, 0))
	c.ia = false
	c.vida_maxima = 20
	c.vida = 20
	await _fisica(10)
	Input.action_press(&"cima")
	await _tocar(&"abaixar")
	Input.action_release(&"cima")
	await _fisica(8)
	conferir(h.deslizando, "está deslizando")
	await _tocar(&"lancar")
	conferir(not h.deslizando and h.tipo_golpe == &"cima", "o Q corta o deslize e sai o lançador")
	var mais_alto := 0.0
	var heroi_alto := 0.0
	for i in 50:
		await get_tree().physics_frame
		mais_alto = maxf(mais_alto, c.global_position.y)
		heroi_alto = maxf(heroi_alto, h.global_position.y)
	conferir(mais_alto > 2.5, "rasteira, Q e o inimigo vai lá para cima (%.2f)" % mais_alto)
	conferir(heroi_alto > 2.0, "e o herói sobe junto (%.2f)" % heroi_alto)


func teste_dash_cancela_em_golpe_com_investida() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	h.teleportar(boneco.global_position + Vector3(0, 0.1, 8.5))
	h.virar_para(Vector3.FORWARD)
	await _fisica(10)
	var acertos := [0]
	h.acertou.connect(func(_a: Node3D) -> void: acertos[0] += 1)
	Input.action_press(&"cima")
	await _tocar(&"dash")
	Input.action_release(&"cima")
	await _fisica(4)
	await _tocar(&"atacar")
	conferir(not h.em_dash and h.atacando, "J no meio do dash vira golpe")
	await _fisica(30)
	conferir(acertos[0] == 1, "o golpe avança e alcança o boneco a uns 5 m")


func teste_q_corta_o_golpe() -> void:
	var h := await _abrir_arena()
	var boneco := _boneco_da_arena()
	h.teleportar(boneco.global_position + Vector3(0, 0.1, 1.6))
	await _fisica(10)
	h.travar(boneco)
	await _tocar(&"atacar")
	await _fisica(4)
	conferir(h.atacando and h.tipo_golpe == &"golpe_1", "golpe 1 saindo")
	await _tocar(&"lancar")
	conferir(h.tipo_golpe == &"cima", "o Q corta o golpe e vira lançador")


func teste_espada_lanca_e_arco_atira_do_alto() -> void:
	var h := await _abrir_arena()
	_boneco_da_arena().queue_free()
	var c := _inimigo_em(Vector3(0, 0.2, 0))
	c.ia = false
	c.vida_maxima = 30
	c.vida = 30
	h.pegar_arma(load("res://dados/armas_rpg/arco.tres"))
	h.trocar_arma()
	conferir(h.arma.id == &"espada" and h.arma_reserva().id == &"arco", "espada na mão, arco nas costas")
	h.teleportar(Vector3(0, 0.2, 1.6))
	await _fisica(10)
	h.travar(c)
	await _golpe_3d(h, &"lancar")
	await _fisica(25)
	conferir(not h.is_on_floor() and c.global_position.y > 2.0, "o lançador leva os dois para cima")
	h.trocar_arma()
	var acertos := [0]
	h.acertou.connect(func(_a: Node3D) -> void: acertos[0] += 1)
	for i in 3:
		await _golpe_3d(h)
		await _fisica(4)
	await _fisica(20)
	conferir(acertos[0] >= 3, "no ar, troca para o arco e acerta as flechas (%d)" % acertos[0])


func conferir(condicao: bool, descricao: String) -> void:
	if not condicao:
		_falhas.append("%s: %s" % [_teste_atual, descricao])


func _abrir_sala(cena: PackedScene = SALA) -> Protagonista:
	_sala = cena.instantiate()
	add_child(_sala)
	await _fisica(30)
	return _sala.get_node("Protagonista")


func _fisica(quadros: int) -> void:
	for i in quadros:
		await get_tree().physics_frame


func _altura_do_pulo(p: Protagonista, quadros_segurando: int) -> float:
	await _fisica(30)
	var y0 := p.global_position.y
	var maior := y0
	Input.action_press(&"pular")
	for i in 90:
		await get_tree().physics_frame
		if i == quadros_segurando:
			Input.action_release(&"pular")
		maior = maxf(maior, p.global_position.y)
	Input.action_release(&"pular")
	return maior - y0


## Aperta e solta a tecla F (interagir) de verdade, como um teclado.
func _apertar_f() -> void:
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_F
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await _fisica(3)
	tecla = tecla.duplicate()
	tecla.pressed = false
	Input.parse_input_event(tecla)
	await _fisica(3)


## Aperta golpear e espera o golpe acabar.
func _golpear(p: Protagonista) -> void:
	Input.action_press(&"atacar")
	await _fisica(2)
	Input.action_release(&"atacar")
	var limite := 120
	while p.atacando and limite > 0:
		await get_tree().physics_frame
		limite -= 1
	await _fisica(2)


func _soltar_controles() -> void:
	for acao in [&"mover_esquerda", &"mover_direita", &"pular", &"dash", &"atacar", &"interagir", &"cima", &"baixo",
			&"travar", &"lancar", &"abaixar", &"magia"]:
		Input.action_release(acao)

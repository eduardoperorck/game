class_name Heroi
extends CharacterBody3D
## O herói em 3D, terceira pessoa (câmera atrás, como WoW, Zelda e Fortnite).
##
## WASD anda para onde a câmera olha; o corpo vira para onde anda.
## Espaço pula (com coiote e buffer), Shift faz dash (atravessa golpes),
## C desliza no chão ou desce batendo do ar. J ou clique golpeia: combo de três
## por ritmo (o terceiro com pausa vira quadro de HQ). Q joga o inimigo para o
## alto e o herói sobe junto. Tab trava num alvo (a câmera e os golpes seguem ele).
## Sem trava, o golpe mira sozinho no inimigo mais perto à frente.
##
## As armas (Arma) dão os números: dano, alcance, abertura, avanço, tiro.

const RISCO := preload("res://visual/efeitos/risco_golpe.png")
const IMPACTOS := [
	preload("res://visual/efeitos/impacto_1.png"),
	preload("res://visual/efeitos/impacto_2.png"),
	preload("res://visual/efeitos/impacto_3.png"),
]
## O osso da mão: +Y corre pelos dedos, +X aponta para a frente. As armas apontam +X.
const GIRO_NA_MAO := Basis(Vector3.BACK, PI / 2)
## O herói 3D do GPT (A8): os três estados de cor e o dash novo.
const SHADER_MEMORIA := preload("res://visual/heroi_memoria.gdshader")
const COR_VAZIO := preload("res://personagens/heroi/cores/heroi_vazio.png")
const COR_VESTIGIO := preload("res://personagens/heroi/cores/heroi_vestigio.png")
const COR_LEMBRANCA := preload("res://personagens/heroi/cores/heroi_lembranca.png")
## Animações que repetem.
const LACOS := [&"parado", &"andar", &"correr", &"andar_lado_e", &"andar_lado_d", &"andar_tras"]

signal pulou
signal pousou
signal dash_comecou
signal atacou
signal acertou(alvo: Node3D)
signal golpe_acertou(nome: String, tipo: StringName)
signal vida_mudou(vida: int)
signal morreu
signal arma_mudou(arma: Arma)
## O combo está no ponto do final pausado: o próximo golpe vira quadro de HQ.
signal final_pronto
signal alvo_mudou(alvo: Node3D)
signal magia_mudou(magia: Magia)
signal magia_usada(magia: Magia)

@export_group("Andar")
@export var velocidade := 7.5
@export var aceleracao_chao := 42.0
@export var aceleracao_ar := 22.0
@export var frenagem_chao := 38.0
## Quão rápido o corpo vira para onde anda.
@export var rapidez_de_virar := 11.0

@export_group("Pulo")
@export var altura_pulo := 2.6
@export var tempo_ate_o_topo := 0.36
@export var gravidade_na_queda := 1.6
@export_range(0.0, 1.0) var corte_do_pulo := 0.45
@export var queda_maxima := 30.0
@export var tempo_coiote := 0.12
@export var tempo_buffer := 0.12
## Pulos extras no ar (o pulo duplo).
@export var pulos_no_ar := 1

@export_group("Dash")
@export var velocidade_dash := 20.0
@export var duracao_dash := 0.18
@export var recarga_dash := 0.5

@export_group("Deslizar")
@export var velocidade_deslize := 12.0
@export var duracao_deslize := 0.55

@export_group("Combate")
@export var vida_maxima := 6
@export var janela_combo := 0.7
@export var pausa_do_final := 0.25
@export var forca_lancamento := 11.0
@export var quadros_de_pausa := 3
@export var empurrao := Vector2(7.0, 5.0)
@export var tempo_empurrado := 0.25
@export var invulneravel_dano := 1.0
## Até onde o golpe procura um inimigo para virar sozinho (além do alcance).
@export var folga_da_mira := 2.5
## Até onde a trava (Tab) pega um alvo.
@export var alcance_trava := 18.0
@export var quadro_no_final := true
@export var arma: Arma
@export var magia: Magia
## Dashes seguidos antes da recarga (as Botas dão mais um).
@export var dashes_seguidos := 1
## Segundos depois da troca de arma em que o golpe sai mais forte.
@export var janela_da_troca := 1.0
## Quanto o herói lembra de si: 0 vazio, 1 vestígio, 2 lembrança (a cor volta).
@export_range(0.0, 2.0) var memoria := 1.0:
	set(valor):
		memoria = valor
		for m in _materiais_corpo:
			m.set_shader_parameter(&"memoria", valor)

var vida := 6
var invulneravel := false
var em_dash := false
var deslizando := false
var mergulhando := false
var atacando := false
var tipo_golpe: StringName = &""
## Para onde o herói olha, no chão (vetor de tamanho 1).
var olhar := Vector3.FORWARD
var alvo_travado: Node3D

var _gravidade: float
var _velocidade_pulo: float
var _timer_coiote := 0.0
var _timer_buffer := 0.0
var _segurando_pulo := false
## Soltar o pulo cedo corta a subida (só no pulo, não no lançador).
var _corte_vale := false
var _pulos_no_ar := 1
## O lançador acertou: o herói sobe junto com o inimigo, na mesma velocidade.
var _seguindo: CharacterBody3D
var _timer_seguir := 0.0
## No alto depois do lançador: cai devagar para emendar o combo no ar.
var _timer_pairar := 0.0
var _estava_no_chao := false
var _timer_dash := 0.0
var _timer_recarga_dash := 0.0
var _dash_no_ar := 1
var _timer_deslize := 0.0
var _timer_golpe := 0.0
var _timer_recarga_golpe := 0.0
var _passo_combo := 0
var _timer_combo := 0.0
var _timer_golpe_guardado := 0.0
var _avisou_final := false
var _disparou := false
var _atingidos: Array[Node3D] = []
var _mirado: Node3D
var _timer_empurrado := 0.0
var _timer_dano := 0.0
var _quadros_pausa := 0
var _anim: AnimationPlayer
## Movimento secundário (tronco, braços, cachecol) por cima das animações.
var corpo_vivo: CorpoVivo
## O kit da arma (C, Q, E, X) e a barra de Lembrança.
var habilidades: Habilidades
var _arma_costas: Node3D
var _anim_travada := 0.0
var _arma_visual: Node3D
var _marcador: MeshInstance3D
var _altura_normal := 1.8
## O escudo no ar (arma que volta): não joga outro até ele voltar.
var _escudo: Projetil
## Os três itens (teclas 3, 4 e 5).
var bolsa: Bolsa
## Multiplica a recarga da magia (o Anel).
var mult_recarga_magia := 1.0
## Dano a mais no próximo golpe (a Lâmina-eco).
var bonus_proximo_golpe := 0
## Estátua da Ampulheta: os inimigos não veem o herói.
var escondido := false
var _timer_estatua := 0.0
var _cargas_dash := 1
## A magia Portal: o primeiro F abre um, o segundo F abre o par.
var _portal_a: Portal
## O corpo inclina na curva e na arrancada (mais vivo que virar duro).
var _vel_antes := Vector3.ZERO
var _inclina := Vector2.ZERO
var _timer_sombra_dash := 0.0
var _tween_sombra: Tween
## A sombra desenhada (A14) que corre no lugar do corpo durante o dash.
var _folha_sombra: Sprite3D
var _timer_rastro := 0.0
## A velocidade de queda no último quadro no ar (pouso leve ou pesado).
var _vel_queda := 0.0
var _desfeito := 0.0
var _contornos_corpo := {}
var _olhos: Node3D
const COR_SOMBRA := Color(0.045, 0.045, 0.05)
## Golpe que sai cancelando o dash ou o deslize: avança até o alvo (até 7 m).
var _investida := false
const ALCANCE_DA_INVESTIDA := 7.0
const TEMPO_DA_INVESTIDA := 0.12
var _portal_b: Portal
## Duas armas: a da mão e a das costas (tecla X).
var armas: Array[Arma] = [null, null]
var arma_ativa := 0
var _timer_troca := 0.0
var _arma_do_tiro: Arma
signal trocou_arma(arma: Arma)
## O tiro que levou a arma da mão (escudo, lanterna): esconde a da mão.
var _tiro_na_mao: Projetil
var _materiais_corpo: Array[ShaderMaterial] = []
var _timer_magia := 0.0
## Rebobinar: onde o herói esteve (posição e vida), um registro por quadro.
var _historico: Array = []
## A sombra (magia): fica parada e repete os golpes do herói.
var sombra: Node3D
var _timer_sombra := 0.0

@onready var _forma: CollisionShape3D = $Forma
@onready var _visual: Node3D = $Visual
@onready var _pose: Node3D = $Visual/Pose


func _ready() -> void:
	add_to_group(&"heroi")
	_tirar_ctrl_no_navegador()
	_forma.shape = _forma.shape.duplicate()
	# O modelo foi feito de lado, olhando para +X; aqui a frente é -Z.
	_pose.rotation.y = PI / 2
	vida = vida_maxima
	_calcular_pulo()
	_preparar_modelo()
	_criar_marcador()
	olhar = -global_basis.z
	olhar.y = 0.0
	olhar = olhar.normalized() if olhar.length() > 0.1 else Vector3.FORWARD
	_visual.rotation.y = _angulo(olhar)
	if arma:
		equipar_arma(arma)
	bolsa = Bolsa.new()
	bolsa.name = "Bolsa"
	add_child(bolsa)
	habilidades = Habilidades.new()
	habilidades.name = "Habilidades"
	add_child(habilidades)


## No navegador, Ctrl + W fecha a aba: lá o deslize fica só no V.
static func _tirar_ctrl_no_navegador() -> void:
	if not OS.has_feature("web"):
		return
	for e in InputMap.action_get_events(&"abaixar"):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_CTRL:
			InputMap.action_erase_event(&"abaixar", e)


func _calcular_pulo() -> void:
	_gravidade = 2.0 * altura_pulo / (tempo_ate_o_topo * tempo_ate_o_topo)
	_velocidade_pulo = _gravidade * tempo_ate_o_topo


func _physics_process(delta: float) -> void:
	var no_chao := is_on_floor()
	if _timer_estatua > 0.0:
		_continuar_estatua(delta, no_chao)
		return
	if no_chao:
		_timer_coiote = tempo_coiote
		_dash_no_ar = dashes_seguidos
		_pulos_no_ar = pulos_no_ar
		_timer_pairar = 0.0
		if not _estava_no_chao:
			_ao_pousar()
	else:
		_timer_coiote -= delta
		_vel_queda = velocity.y
	_estava_no_chao = no_chao

	_timer_buffer -= delta
	_timer_recarga_dash -= delta
	if _timer_recarga_dash <= 0.0 and not em_dash:
		_cargas_dash = dashes_seguidos
	_timer_recarga_golpe -= delta
	_timer_troca -= delta
	if Input.is_action_just_pressed(&"trocar_arma"):
		trocar_arma()
	elif Input.is_action_just_pressed(&"arma_1"):
		selecionar_arma(0)
	elif Input.is_action_just_pressed(&"arma_2"):
		selecionar_arma(1)
	_timer_combo -= delta
	_timer_golpe_guardado -= delta
	_avisar_final()
	if Input.is_action_just_pressed(&"pular"):
		_timer_buffer = tempo_buffer
	if Input.is_action_just_pressed(&"travar"):
		alternar_trava()
	_conferir_trava()

	var entrada := direcao_da_entrada()
	if habilidades and habilidades.controla_corpo():
		habilidades.mover(delta)
	elif em_dash:
		_continuar_dash(delta)
		if em_dash:
			_rastro_de_sombra()
		# Cancelar: da metade do dash em diante, o golpe sai e avança no alvo.
		if em_dash and _timer_dash < duracao_dash * 0.6:
			_cancelar_em_golpe(no_chao, entrada, _acabar_dash)
	elif deslizando:
		_continuar_deslize(delta)
		# Cancelar: deslizando, J ou Q sai em golpe (deslize, rasteira, Q, lá em cima).
		if deslizando and _timer_deslize < duracao_deslize - 0.08 and not _teto_baixo():
			_cancelar_em_golpe(no_chao, entrada, _acabar_deslize)
	elif mergulhando:
		_continuar_mergulho(no_chao)
	elif _timer_empurrado > 0.0:
		_timer_empurrado -= delta
		_frear(delta, 12.0)
		_cair(delta, no_chao)
	else:
		_andar(delta, entrada, no_chao)
		_cair(delta, no_chao)
		_tentar_pular(no_chao)
		if Input.is_action_just_pressed(&"dash"):
			_tentar_dash(entrada)
		elif Input.is_action_just_pressed(&"abaixar"):
			if no_chao:
				_tentar_deslizar(entrada)
			else:
				_comecar_mergulho()
		elif Input.is_action_just_pressed(&"magia") and not _perto_de_botao():
			# F perto de um altar é "pegar"; longe, é a magia.
			usar_magia()
		elif Input.is_action_just_pressed(&"lancar") and habilidades and habilidades.c_proprio():
			# O C das outras armas é uma habilidade (a da espada é o lançador do combo).
			habilidades.usar(&"c")
		elif Input.is_action_just_pressed(&"lancar") and (not atacando or _timer_golpe >= _inicio()):
			# O C corta o golpe que estava saindo (depois que ele já valeu).
			_parar_golpe()
			_tentar_golpear(no_chao, entrada, &"cima")
		elif Input.is_action_just_pressed(&"atacar") and not atacando:
			_tentar_golpear(no_chao, entrada)
		elif Input.is_action_just_pressed(&"atacar"):
			_timer_golpe_guardado = 0.3
		elif _timer_golpe_guardado > 0.0 and not atacando:
			_timer_golpe_guardado = 0.0
			_tentar_golpear(no_chao, entrada)

	if atacando:
		_continuar_golpe(delta)
	_physics_magia(delta)
	_atualizar_invulnerabilidade(delta)
	_atualizar_olhar(delta)
	move_and_slide()


func _process(delta: float) -> void:
	if _arma_visual:
		_arma_visual.visible = not (is_instance_valid(_tiro_na_mao) and _arma_do_tiro == arma) \
				and not em_dash and _desfeito < 0.3
	if is_instance_valid(_arma_costas):
		_arma_costas.visible = _desfeito < 0.3
	_visual.scale = _visual.scale.lerp(Vector3.ONE, 1.0 - exp(-14.0 * delta))
	_visual.visible = _timer_dano <= 0.0 or fmod(_timer_dano, 0.12) > 0.05
	if _quadros_pausa > 0:
		_quadros_pausa -= 1
		if _quadros_pausa == 0:
			Engine.time_scale = 1.0
	_atualizar_marcador(delta)
	_atualizar_animacao(delta)
	_inclinar(delta)
	if corpo_vivo:
		var solto := not (atacando or em_dash or deslizando or mergulhando or estatua())
		corpo_vivo.livre = move_toward(corpo_vivo.livre, 1.0 if solto else 0.0, delta * (3.0 if solto else 12.0))


## Inclina o corpo para o lado da curva e para a frente na arrancada.
func _inclinar(delta: float) -> void:
	if delta <= 0.0:
		return
	var plano := Vector3(velocity.x, 0, velocity.z)
	var acel := (plano - _vel_antes) / delta
	_vel_antes = plano
	var lado := olhar.cross(Vector3.UP)
	var querido := Vector2.ZERO
	if is_on_floor() and not em_dash and not deslizando and not atacando:
		# Na curva, a velocidade gira: a aceleração aponta para dentro.
		querido.x = clampf(acel.dot(lado) * 0.012, -0.22, 0.22)
		querido.y = clampf(acel.dot(olhar) * 0.006, -0.12, 0.15)
	_inclina = _inclina.lerp(querido, 1.0 - exp(-8.0 * delta))
	# O modelo olha para +X: o eixo X dele é a frente (rolar), o Z é o lado (arfar).
	_pose.rotation.x = -_inclina.x
	_pose.rotation.z = -_inclina.y


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(_marcador):
		_marcador.queue_free()


# ---------- Andar e pular ----------

## WASD (ou o analógico) virado para onde a câmera olha. Tamanho 0 a 1.
func direcao_da_entrada() -> Vector3:
	var e := Input.get_vector(&"mover_esquerda", &"mover_direita", &"cima", &"baixo")
	if e == Vector2.ZERO:
		return Vector3.ZERO
	var frente := Vector3.FORWARD
	var direita := Vector3.RIGHT
	var camera := get_viewport().get_camera_3d()
	if camera:
		frente = -camera.global_basis.z
		frente.y = 0.0
		if frente.length() < 0.01:
			frente = camera.global_basis.y
			frente.y = 0.0
		frente = frente.normalized()
		direita = frente.cross(Vector3.UP).normalized()
	return (direita * e.x - frente * e.y).limit_length(1.0)


func _andar(delta: float, entrada: Vector3, no_chao: bool) -> void:
	var plano := Vector3(velocity.x, 0, velocity.z)
	if atacando and no_chao and _timer_golpe < 0.0:
		pass  # A investida: segue reto até o alvo.
	elif atacando and no_chao:
		# Golpe no chão: o corpo para (o avanço do golpe já foi dado no começo).
		plano = plano.move_toward(Vector3.ZERO, 26.0 * delta)
	elif entrada != Vector3.ZERO:
		var taxa := aceleracao_chao if no_chao else aceleracao_ar
		plano = plano.move_toward(entrada * velocidade, taxa * delta)
	elif no_chao:
		plano = plano.move_toward(Vector3.ZERO, frenagem_chao * delta)
	else:
		plano = plano.move_toward(Vector3.ZERO, 6.0 * delta)
	velocity.x = plano.x
	velocity.z = plano.z


func _frear(delta: float, taxa: float) -> void:
	var plano := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, taxa * delta)
	velocity.x = plano.x
	velocity.z = plano.z


func _cair(delta: float, no_chao: bool) -> void:
	if no_chao and velocity.y <= 0.0:
		return
	_timer_pairar -= delta
	if _timer_seguir > 0.0:
		_timer_seguir -= delta
		if is_instance_valid(_seguindo) and _seguindo.is_inside_tree() and _seguindo.velocity.y > 0.0:
			velocity.y = _seguindo.velocity.y
			return
		_timer_seguir = 0.0
		_timer_pairar = 0.8
	var g := _gravidade
	if velocity.y < 0.0:
		g *= gravidade_na_queda
	elif not _segurando_pulo and _corte_vale:
		g /= maxf(corte_do_pulo, 0.05)
	# Golpeando no ar o corpo fica quase parado: dá para emendar golpes no alto.
	if (atacando or _timer_pairar > 0.0) and not no_chao and velocity.y < 3.0:
		g *= 0.12
		velocity.y = maxf(velocity.y, -1.5)
	velocity.y = maxf(velocity.y - g * delta, -queda_maxima)
	if _segurando_pulo and (not Input.is_action_pressed(&"pular") or velocity.y <= 0.0):
		_segurando_pulo = false


func _tentar_pular(no_chao: bool) -> void:
	if _timer_buffer <= 0.0:
		return
	if _timer_coiote <= 0.0:
		if not no_chao and _pulos_no_ar > 0 and Input.is_action_just_pressed(&"pular"):
			_pulo_no_ar()
		return
	_timer_buffer = 0.0
	_timer_coiote = 0.0
	velocity.y = _velocidade_pulo
	_segurando_pulo = true
	_corte_vale = true
	_esticar(Vector3(0.8, 1.25, 0.8))
	_tocar(&"pulo_subindo", 0.1)
	FolhaEfeito.tocar(get_parent(), "pulo_chao", global_position + Vector3.UP * 0.04, 1.8, FolhaEfeito.CHAO, olhar)
	pulou.emit()


## O pulo duplo: sobe de novo no ar, com uma cambalhota e um sopro embaixo.
func _pulo_no_ar() -> void:
	_timer_buffer = 0.0
	_pulos_no_ar -= 1
	_timer_pairar = 0.0
	_timer_seguir = 0.0
	velocity.y = _velocidade_pulo * 0.9
	_segurando_pulo = true
	_corte_vale = true
	_visual.scale = Vector3(0.85, 1.15, 0.85)
	if _anim and _anim.has_animation(&"pulo_duplo"):
		# A13: o mortal já vem na animação, girando pelo quadril.
		_tocar(&"pulo_duplo", 0.4)
	else:
		# Mortal para a frente girando pelo meio do corpo (não pelos pés).
		var giro := create_tween()
		giro.tween_method(_girar_mortal, 0.0, 1.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		giro.tween_callback(func() -> void: _girar_mortal(0.0))
		_tocar(&"pulo_subindo", 0.2)
	# O impulso (A14): um degrau de sombra que se parte e a tinta que desce em leque.
	FolhaEfeito.tocar(get_parent(), "pulo_duplo_sopro", global_position, 1.9, FolhaEfeito.FRENTE,
		olhar, false, false, 1.0)
	FolhaEfeito.tocar(get_parent(), "pulo_duplo_degrau", global_position + Vector3.UP * 0.02, 1.6,
		FolhaEfeito.CHAO, olhar)
	pulou.emit()


## O mortal do pulo duplo: t vai de 0 a 1 (uma volta).
func _girar_mortal(t: float) -> void:
	var angulo := -TAU * t
	_visual.rotation.x = angulo
	# Gira em volta do quadril (0,9 m): corrige a posição para o centro ficar parado.
	var centro := Vector3.UP * 0.9
	var giro := Basis(Vector3.UP, _visual.rotation.y) * Basis(Vector3.RIGHT, angulo)
	var reto := Basis(Vector3.UP, _visual.rotation.y)
	_visual.position = reto * centro - giro * centro


func _ao_pousar() -> void:
	_esticar(Vector3(1.12, 0.9, 1.12))
	# A14: pouso leve ou pesado, conforme a queda.
	var pesado := _vel_queda < -14.0
	if _vel_queda < -4.0:
		FolhaEfeito.tocar(get_parent(), "pousar_pesado" if pesado else "pousar_leve", global_position,
			2.6 if pesado else 1.8, FolhaEfeito.EM_PE, olhar, false, false, 0.0)
	_vel_queda = 0.0
	if corpo_vivo:
		corpo_vivo.tranco(2.2)
	if not atacando and not em_dash:
		# A13: pouso leve ou pesado, como o efeito do A14.
		_tocar(&"pousar_pesado" if pesado else (&"pousar_leve" if _anim and _anim.has_animation(&"pousar_leve") else &"pousar"),
			0.3 if pesado else 0.12)
	pousou.emit()


# ---------- Dash, deslizar, mergulho ----------

func _tentar_dash(entrada: Vector3) -> void:
	if _cargas_dash <= 0:
		return
	if not is_on_floor():
		if _dash_no_ar <= 0:
			return
		_dash_no_ar -= 1
	_cargas_dash -= 1
	var rumo := entrada.normalized() if entrada != Vector3.ZERO else olhar
	_parar_golpe()
	_passo_combo = 0
	em_dash = true
	invulneravel = true
	_timer_dash = duracao_dash
	_timer_recarga_dash = recarga_dash
	olhar = rumo
	_visual.rotation.y = _angulo(rumo)
	velocity = rumo * velocidade_dash
	# Atravessa os inimigos durante o dash.
	set_collision_mask_value(3, false)
	_virar_sombra(rumo)
	_tocar(&"dash", duracao_dash)
	dash_comecou.emit()


## Se J ou Q foi apertado agora, encerra o movimento (dash, deslize) e golpeia.
func _cancelar_em_golpe(no_chao: bool, entrada: Vector3, encerrar: Callable) -> void:
	var tipo := &""
	if Input.is_action_just_pressed(&"lancar") and habilidades and habilidades.c_proprio():
		encerrar.call()
		habilidades.usar(&"c")
		return
	if Input.is_action_just_pressed(&"lancar"):
		tipo = &"cima"
	elif not Input.is_action_just_pressed(&"atacar"):
		return
	encerrar.call()
	_investida = true
	_tentar_golpear(no_chao, entrada, tipo)
	_investida = false


func _acabar_dash() -> void:
	_timer_dash = 0.0
	_continuar_dash(0.0)


func _acabar_deslize() -> void:
	deslizando = false
	_timer_deslize = 0.0
	_mudar_altura(_altura_normal)
	set_collision_mask_value(3, true)


func _continuar_dash(delta: float) -> void:
	_timer_dash -= delta
	velocity.y = 0.0
	if _timer_dash <= 0.0 and em_dash:
		em_dash = false
		set_collision_mask_value(3, true)
		var plano := Vector3(velocity.x, 0, velocity.z).limit_length(velocidade)
		velocity = Vector3(plano.x, 0, plano.z)
		if _timer_dano <= 0.0:
			invulneravel = false
		_voltar_da_sombra()


## O dash: o corpo derrete em sombra (some dos pés para cima, borda negra)
## e vira uma nuvem escura com dois olhos, que deixa fumaça pelo caminho.
func _virar_sombra(rumo: Vector3, desenhada := true) -> void:
	if _tween_sombra and _tween_sombra.is_valid():
		_tween_sombra.kill()
	_criar_olhos()
	_tween_sombra = create_tween().set_parallel()
	_tween_sombra.tween_method(_desfazer_corpo, _desfeito, 1.0, 0.07)
	_tween_sombra.tween_method(_pintar_sombra, 0.6, 1.0, 0.05)
	_contorno_do_corpo(0.0)
	_visual.scale = Vector3(0.9, 0.95, 1.2)
	var aqui := global_position
	if desenhada:
		# A14: a sombra desenhada à mão sai do corpo e corre (os olhos já vêm no desenho).
		_olhos.visible = false
		var virar := _para_a_esquerda_na_tela(rumo)
		_soltar_folha_sombra()
		_folha_sombra = FolhaEfeito.tocar(self, "dash_sombra_entrar", aqui + Vector3.UP * 1.0, 2.6,
			FolhaEfeito.FRENTE, rumo, false, virar, 0.5, 40.0)
		var folha := _folha_sombra
		get_tree().create_timer(FolhaEfeito.duracao("dash_sombra_entrar", 40.0) - 0.02, false).timeout.connect(func() -> void:
			if is_instance_valid(folha) and folha == _folha_sombra and em_dash:
				folha.queue_free()
				_folha_sombra = FolhaEfeito.tocar(self, "dash_sombra_corpo", global_position + Vector3.UP * 1.0, 2.6,
					FolhaEfeito.FRENTE, rumo, true, virar))
		FolhaEfeito.tocar(get_parent(), "dash_riscos", aqui + Vector3.UP * 1.0 - rumo * 0.6, 2.2,
			FolhaEfeito.FRENTE, rumo, false, virar)
		if is_on_floor():
			FolhaEfeito.tocar(get_parent(), "dash_chao", aqui + Vector3.UP * 0.04, 2.4, FolhaEfeito.CHAO, rumo)
		_timer_rastro = 0.0
		return
	_olhos.visible = true
	# A cabeça da sombra: nuvens presas no corpo, que andam junto com ele.
	for altura in [0.6, 1.0, 1.35]:
		FumacaToon.nuvem(self, Vector3(randf_range(-0.1, 0.1), altura, randf_range(-0.1, 0.1)), COR_SOMBRA,
			randf_range(1.3, 1.6), duracao_dash + 0.12, Vector3.UP * 0.1, FumacaToon.BORDA_SOMBRA, 0.0, true)
	for i in 6:
		var lado := Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 1.5), randf_range(-0.6, 0.6))
		FumacaToon.nuvem(get_parent(), aqui + lado, COR_SOMBRA, randf_range(0.6, 1.0), randf_range(0.3, 0.45),
			-rumo * randf_range(0.4, 1.2) + Vector3.UP * 0.3)


## O desenho da sombra corre para a direita: vira quando o herói vai para a esquerda da tela.
func _para_a_esquerda_na_tela(rumo: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	return rumo.dot(camera.global_basis.x) < -0.05


func _soltar_folha_sombra() -> void:
	if is_instance_valid(_folha_sombra):
		_folha_sombra.queue_free()
	_folha_sombra = null


## Durante o dash: a nuvem de sombra vai deixando pedaços pelo caminho.
func _rastro_de_sombra() -> void:
	var rumo := Vector3(velocity.x, 0, velocity.z).normalized()
	_timer_rastro -= get_physics_process_delta_time()
	if _timer_rastro > 0.0:
		return
	_timer_rastro = 0.045
	# A14: pedaços de sombra desenhados ficam no caminho e se desfazem.
	FolhaEfeito.tocar(get_parent(), "dash_sombra_rastro", global_position + Vector3.UP * 1.0 - rumo * 0.5, 2.2,
		FolhaEfeito.FRENTE, rumo, false, _para_a_esquerda_na_tela(rumo))


## Fim do dash: a fumaça se junta e o corpo volta da cabeça para os pés.
func _voltar_da_sombra() -> void:
	if _tween_sombra and _tween_sombra.is_valid():
		_tween_sombra.kill()
	if _olhos:
		_olhos.visible = false
	if is_instance_valid(_folha_sombra):
		var rumo := Vector3(velocity.x, 0, velocity.z)
		_soltar_folha_sombra()
		FolhaEfeito.tocar(get_parent(), "dash_sombra_sair", global_position + Vector3.UP * 1.0, 2.6,
			FolhaEfeito.FRENTE, rumo, false, _para_a_esquerda_na_tela(rumo if rumo.length() > 0.1 else olhar), 0.5, 36.0)
	_tween_sombra = create_tween().set_parallel()
	_tween_sombra.tween_method(_desfazer_corpo, _desfeito, 0.0, 0.2).set_ease(Tween.EASE_OUT)
	_tween_sombra.tween_method(_pintar_sombra, 1.0, 0.0, 0.28)
	_tween_sombra.chain().tween_callback(_contorno_do_corpo.bind(1.4))
	_visual.scale = Vector3(1.1, 0.92, 1.1)
	for i in 4:
		var lado := Vector3(randf_range(-0.4, 0.4), randf_range(0.3, 1.4), randf_range(-0.4, 0.4))
		FumacaToon.nuvem(get_parent(), global_position + lado, COR_SOMBRA, randf_range(0.4, 0.7), 0.22, -lado * 0.5)


func _pintar_sombra(quanto: float) -> void:
	for m in _materiais_corpo:
		m.set_shader_parameter(&"sombra", quanto)


func _desfazer_corpo(quanto: float) -> void:
	_desfeito = quanto
	for m in _materiais_corpo:
		m.set_shader_parameter(&"desfeito", quanto)


## Tira (0) ou devolve o contorno preto do corpo: sem isso a sombra deixa uma silhueta.
func _contorno_do_corpo(espessura: float) -> void:
	for m in _materiais_corpo:
		if m.next_pass is ShaderMaterial:
			_contornos_corpo[m] = m.next_pass
		if espessura <= 0.0:
			m.next_pass = null
		elif _contornos_corpo.has(m):
			m.next_pass = _contornos_corpo[m]


## Dois olhos claros na altura da cabeça: o que sobra do herói dentro da sombra.
func _criar_olhos() -> void:
	if _olhos:
		return
	_olhos = Node3D.new()
	_olhos.position = Vector3(0, 1.3, -0.3)
	_visual.add_child(_olhos)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.85, 0.85, 0.82)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	m.render_priority = 3
	for x in [-0.11, 0.11]:
		var olho := MeshInstance3D.new()
		var q := SphereMesh.new()
		q.radius = 0.06
		q.height = 0.08
		q.radial_segments = 8
		q.rings = 4
		olho.mesh = q
		olho.material_override = m
		olho.position = Vector3(x, 0, 0)
		olho.scale = Vector3(1.4, 0.6, 0.6)
		_olhos.add_child(olho)
	_olhos.visible = false


func _tentar_deslizar(entrada: Vector3) -> void:
	var rumo := entrada.normalized() if entrada != Vector3.ZERO else olhar
	_parar_golpe()
	deslizando = true
	_timer_deslize = duracao_deslize
	olhar = rumo
	_visual.rotation.y = _angulo(rumo)
	velocity = rumo * velocidade_deslize
	_mudar_altura(0.9)
	_atingidos.clear()
	# Passa por entre os inimigos (e os derruba: a rasteira).
	set_collision_mask_value(3, false)
	_tocar(&"deslizar", duracao_deslize)


func _continuar_deslize(delta: float) -> void:
	_timer_deslize -= delta
	velocity.y = -2.0
	var plano := olhar * lerpf(velocidade, velocidade_deslize, clampf(_timer_deslize / duracao_deslize, 0.0, 1.0))
	velocity.x = plano.x
	velocity.z = plano.z
	_rasteira()
	# Não levanta embaixo de um teto baixo: segue deslizando.
	if _timer_deslize <= 0.0 and not _teto_baixo():
		deslizando = false
		_mudar_altura(_altura_normal)
		set_collision_mask_value(3, true)


## Deslizando, quem está na frente leva uma rasteira: voa para longe e para o alto.
func _rasteira() -> void:
	var antes := tipo_golpe
	tipo_golpe = &"rasteira"
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or alvo in _atingidos or not alvo.is_inside_tree():
			continue
		var d := alvo.global_position - global_position
		if absf(d.y) > 1.0:
			continue
		d.y = 0.0
		if d.length() < 1.3 and (d.length() < 0.5 or olhar.angle_to(d) < deg_to_rad(80.0)):
			_atingidos.append(alvo)
			_acertar(alvo)
	tipo_golpe = antes


func _teto_baixo() -> bool:
	var de := global_position + Vector3.UP * 0.5
	var consulta := PhysicsRayQueryParameters3D.create(de, de + Vector3.UP * 1.4, 1)
	consulta.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(consulta).is_empty()


func _mudar_altura(altura: float) -> void:
	var capsula := _forma.shape as CapsuleShape3D
	capsula.height = altura
	_forma.position.y = altura * 0.5


## C no ar: desce reto e bate em volta ao chegar no chão.
func _comecar_mergulho() -> void:
	_parar_golpe()
	_passo_combo = 0
	mergulhando = true
	velocity = Vector3(0, -24.0, 0)
	_esticar(Vector3(0.8, 1.2, 0.8))
	_tocar(&"mergulho", 0.6)


func _continuar_mergulho(no_chao: bool) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	velocity.y = -24.0
	if not no_chao:
		return
	mergulhando = false
	velocity.y = 0.0
	tipo_golpe = &"baixo"
	_atingidos.clear()
	var raio := clampf((arma.alcance if arma else 2.0) * 1.1, 2.4, 3.6)
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or not alvo.is_inside_tree():
			continue
		var d := alvo.global_position - global_position
		var dy := d.y
		d.y = 0.0
		if d.length() <= raio + 0.45 and dy > -1.2 and dy < 1.6:
			_atingidos.append(alvo)
			_acertar(alvo)
	_onda_no_chao(raio)
	_esticar(Vector3(1.4, 0.7, 1.4))
	_tocar(&"pousar", 0.2)
	_timer_recarga_golpe = 0.25
	tipo_golpe = &""


func _atualizar_invulnerabilidade(delta: float) -> void:
	if _timer_dano > 0.0:
		_timer_dano -= delta
		if _timer_dano <= 0.0 and not em_dash:
			invulneravel = false


# ---------- Olhar e trava ----------

func _atualizar_olhar(delta: float) -> void:
	var alvo := _alvo_valido(alvo_travado)
	if alvo and not em_dash and not deslizando:
		var para := alvo.global_position - global_position
		para.y = 0.0
		if para.length() > 0.2:
			olhar = para.normalized()
	elif not atacando and not em_dash and not deslizando:
		var plano := Vector3(velocity.x, 0, velocity.z)
		if plano.length() > 0.8:
			olhar = plano.normalized()
	_visual.rotation.y = lerp_angle(_visual.rotation.y, _angulo(olhar), 1.0 - exp(-rapidez_de_virar * delta))


## Tab: trava no inimigo mais à frente da câmera; de novo, solta.
func alternar_trava() -> void:
	if _alvo_valido(alvo_travado):
		travar(null)
		return
	travar(_melhor_alvo(_frente_da_camera(), alcance_trava, 80.0))


func travar(alvo: Node3D) -> void:
	alvo_travado = alvo
	alvo_mudou.emit(alvo)


func _conferir_trava() -> void:
	if alvo_travado == null:
		return
	if _alvo_valido(alvo_travado) and alvo_travado.global_position.distance_to(global_position) < alcance_trava * 1.3:
		return
	# O alvo caiu: passa para o mais perto, se houver.
	var antes: Node3D = alvo_travado if is_instance_valid(alvo_travado) else null
	alvo_travado = null
	var proximo := _melhor_alvo(olhar, 10.0, 180.0, antes)
	travar(proximo)


## Aceita qualquer coisa: o alvo pode ter sido apagado nesse meio tempo.
func _alvo_valido(alvo: Variant) -> Node3D:
	if is_instance_valid(alvo) and alvo is Node3D and alvo.is_inside_tree() and alvo.is_in_group(&"atingivel"):
		return alvo
	return null


## O inimigo que melhor combina com uma direção: perto e à frente.
func _melhor_alvo(direcao: Vector3, alcance: float, angulo_max: float, ignorar: Node3D = null) -> Node3D:
	var melhor: Node3D = null
	var nota := INF
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or alvo == ignorar or not alvo.is_inside_tree():
			continue
		var d := alvo.global_position - global_position
		if absf(d.y) > 4.0:
			continue
		d.y = 0.0
		var dist := d.length()
		if dist > alcance:
			continue
		var angulo := 0.0 if dist < 0.5 else rad_to_deg(direcao.angle_to(d))
		if angulo > angulo_max:
			continue
		var n := dist / alcance + angulo / 90.0
		if n < nota:
			nota = n
			melhor = alvo
	return melhor


func _frente_da_camera() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return olhar
	var f := -camera.global_basis.z
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else olhar


func _criar_marcador() -> void:
	_marcador = MeshInstance3D.new()
	var losango := PrismMesh.new()
	losango.size = Vector3(0.35, 0.35, 0.08)
	_marcador.mesh = losango
	_marcador.rotation.z = PI
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.88, 0.69, 0.29)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	_marcador.material_override = material
	_marcador.top_level = true
	_marcador.visible = false
	add_child(_marcador)


func _atualizar_marcador(delta: float) -> void:
	var alvo := _alvo_valido(alvo_travado)
	_marcador.visible = alvo != null
	if alvo:
		_marcador.global_position = alvo.global_position + Vector3.UP * 2.5
		_marcador.rotate_y(delta * 3.0)


# ---------- Golpes ----------

func _tentar_golpear(no_chao: bool, entrada: Vector3, forcado: StringName = &"") -> void:
	if _timer_recarga_golpe > 0.0:
		return
	if arma and arma.volta and is_instance_valid(_escudo):
		return
	var tipo := forcado
	if tipo == &"":
		if _passo_combo == 1 and _timer_combo > 0.0:
			tipo = &"golpe_2"
		elif _passo_combo == 2 and _timer_combo > 0.0:
			var esperou := janela_combo - _timer_combo
			tipo = &"final_pausado" if esperou >= pausa_do_final else &"final_rapido"
		else:
			tipo = &"golpe_1"
	_mirar(entrada)
	_comecar_golpe(tipo, no_chao)


## Vira para o alvo travado, ou para o inimigo mais perto à frente.
## Com arma de longe e sem alvo, vira para onde a câmera olha.
func _mirar(entrada: Vector3) -> void:
	_mirado = _alvo_valido(alvo_travado)
	var de_longe := arma != null and arma.projetil
	if _mirado == null:
		var rumo := entrada.normalized() if entrada != Vector3.ZERO else olhar
		if de_longe:
			rumo = _frente_da_camera()
		var alcance := _alcance() + folga_da_mira
		if _investida and not de_longe:
			alcance = maxf(alcance, ALCANCE_DA_INVESTIDA)
		var angulo := 70.0 if entrada != Vector3.ZERO else 100.0
		_mirado = _melhor_alvo(rumo, alcance, 25.0 if de_longe else angulo)
		if _mirado == null:
			olhar = rumo
	if _mirado:
		var para := _mirado.global_position - global_position
		para.y = 0.0
		if para.length() > 0.1:
			olhar = para.normalized()
	_visual.rotation.y = _angulo(olhar)


func _comecar_golpe(tipo: StringName, no_chao: bool) -> void:
	tipo_golpe = tipo
	atacando = true
	_avisou_final = false
	_disparou = false
	_timer_golpe = 0.0
	_timer_combo = 0.0
	_atingidos.clear()
	match tipo:
		&"golpe_1": _passo_combo = 1
		&"golpe_2": _passo_combo = 2
		_: _passo_combo = 0
	# O avanço: um passo para a frente, menos se o alvo já está colado.
	var avanco := arma.avanco if arma else 3.0
	if _e_final():
		avanco *= 1.5
	if _mirado:
		var dist := Vector3(_mirado.global_position.x - global_position.x, 0, _mirado.global_position.z - global_position.z).length()
		avanco *= clampf((dist - 1.0) / 2.0, 0.0, 1.0)
		if _investida and not (arma and arma.projetil):
			# Investida: o herói voa até o alvo em 0,12 s e só então o golpe começa.
			var falta := clampf(dist - 1.3, 0.0, ALCANCE_DA_INVESTIDA)
			if falta > 0.5:
				avanco = falta / TEMPO_DA_INVESTIDA
				_timer_golpe = -TEMPO_DA_INVESTIDA
	velocity.x = olhar.x * avanco
	velocity.z = olhar.z * avanco
	if not no_chao:
		# Cada golpe no ar segura o herói lá em cima mais um pouco.
		_timer_pairar = maxf(_timer_pairar, 0.45)
	_tocar(_animacao_do_golpe(tipo, no_chao), 0.32)
	atacou.emit()


func _continuar_golpe(delta: float) -> void:
	var chegando := _timer_golpe < 0.0
	_timer_golpe += delta
	if chegando:
		if _timer_golpe >= 0.0:
			# Chegou da investida: para colado no alvo.
			velocity.x *= 0.1
			velocity.z *= 0.1
		else:
			return
	var valendo := _timer_golpe >= _inicio() and _timer_golpe <= _fim()
	if arma and arma.projetil:
		if valendo and not _disparou:
			_disparou = true
			_disparar()
	elif valendo:
		if _atingidos.is_empty() and _timer_golpe - delta < _inicio():
			if arma and arma.risco:
				_risco_desenhado()
			else:
				_risco()
		_procurar_alvos()
	if _timer_golpe > _fim():
		_acabar_golpe()


func _acabar_golpe() -> void:
	var era := tipo_golpe
	_parar_golpe()
	if era == &"golpe_1" or era == &"golpe_2":
		_timer_combo = janela_combo
	else:
		_passo_combo = 0
		_timer_recarga_golpe = _recarga() if _e_final_tipo(era) else 0.12


func _parar_golpe() -> void:
	atacando = false


## O passo do combo agora: 0 nada, 1 depois do golpe 1, 2 depois do golpe 2, 3 no final.
func passo_do_combo() -> int:
	if atacando:
		match tipo_golpe:
			&"golpe_1": return 1
			&"golpe_2": return 2
		return 3 if _e_final() else 0
	return _passo_combo if _timer_combo > 0.0 else 0


func final_pausado_pronto() -> bool:
	return _passo_combo == 2 and _timer_combo > 0.0 and janela_combo - _timer_combo >= pausa_do_final


func _avisar_final() -> void:
	if _avisou_final or not final_pausado_pronto():
		return
	_avisou_final = true
	_esticar(Vector3(1.15, 0.9, 1.15))
	final_pronto.emit()


func _e_final() -> bool:
	return _e_final_tipo(tipo_golpe)


func _e_final_tipo(tipo: StringName) -> bool:
	return tipo == &"final_rapido" or tipo == &"final_pausado"


func _procurar_alvos() -> void:
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or alvo in _atingidos or not alvo.is_inside_tree():
			continue
		var pega := golpe_pega(alvo.global_position)
		var pela_sombra := not pega and is_instance_valid(sombra) and _pega_de(sombra.global_position, alvo.global_position)
		if not pega and not pela_sombra:
			continue
		_atingidos.append(alvo)
		_acertar(alvo)
		if pela_sombra:
			_estrela_de_impacto(alvo)


## O ponto (os pés de alguém) está dentro do golpe em curso?
func golpe_pega(ponto: Vector3) -> bool:
	return _pega_de(global_position, ponto)


func _pega_de(origem: Vector3, ponto: Vector3) -> bool:
	var d := ponto - origem
	var dy := d.y
	d.y = 0.0
	var dist := d.length()
	if dist > _alcance() + 0.45:
		return false
	var em_altura := dy > -1.4 and dy < 1.8
	if tipo_golpe == &"cima":
		em_altura = dy > -1.0 and dy < 3.0
	if not em_altura:
		return false
	if dist < 0.7:
		return true
	return rad_to_deg(olhar.angle_to(d)) <= _abertura() * 0.5


func _alcance() -> float:
	var base := arma.alcance if arma else 1.8
	if arma and arma.projetil and habilidades and habilidades.olho_de_aguia():
		base *= 2.0
	return base + (0.6 if _e_final() and not (arma and arma.projetil) else 0.0)


func _abertura() -> float:
	var base := arma.abertura if arma else 120.0
	return minf(base + (40.0 if _e_final() else 0.0), 360.0)


func _inicio() -> float:
	return arma.inicio if arma else 0.05


func _fim() -> float:
	return arma.fim if arma else 0.14


func _recarga() -> float:
	return arma.recarga if arma else 0.32


func dano_do_golpe_atual() -> int:
	if tipo_golpe == &"rasteira":
		return 1
	var dano := arma.dano if arma else 1
	dano += Habitos.dano_extra(nome_do_golpe(tipo_golpe))
	if tipo_golpe == &"final_pausado":
		dano += 1
	return dano


func nome_do_golpe(tipo: StringName) -> String:
	if arma:
		return arma.nome_do_golpe(tipo)
	match tipo:
		&"golpe_1": return "Soco"
		&"golpe_2": return "Soco de volta"
		&"final_rapido": return "Chute"
		&"final_pausado": return "Chute firme"
		&"cima": return "Gancho"
		&"baixo": return "Pisão"
		&"rasteira": return "Rasteira"
	return "Golpe"


## Arma de longe: solta uma flecha para o alvo, ou para a mira da câmera.
func _disparar() -> void:
	var origem := global_position + Vector3.UP * 1.4 + olhar * 0.5
	var ponto: Vector3
	if _mirado and is_instance_valid(_mirado):
		ponto = _mirado.global_position + Vector3.UP * 1.0
	else:
		var camera := get_viewport().get_camera_3d()
		if camera and camera.get_parent() is SpringArm3D:
			var orbita := camera.get_parent().get_parent().get_parent() as CameraOrbita
			ponto = orbita.ponto_na_mira(_alcance(), [get_rid()]) if orbita else origem + olhar * _alcance()
		else:
			ponto = origem + olhar * _alcance()
	var rumo := (ponto - origem).normalized()
	if tipo_golpe == &"cima":
		rumo = (rumo + Vector3.UP * 0.5).normalized()
	var rumos: Array[Vector3] = [rumo]
	if tipo_golpe == &"final_rapido":
		rumos = [rumo.rotated(Vector3.UP, 0.08), rumo.rotated(Vector3.UP, -0.08)]
	for r in rumos:
		var tiro := Projetil.new()
		tiro.dono = self
		tiro.tipo = tipo_golpe
		tiro.rumo = r
		tiro.alcance = _alcance()
		tiro.velocidade = arma.velocidade_projetil
		tiro.cor = arma.cor
		if habilidades and habilidades.olho_de_aguia():
			tiro.velocidade *= 1.5
			tiro.cor = Efeitos3D.OURO
		tiro.estilo = arma.estilo_do_tiro()
		if tiro.estilo == &"lanterna":
			# A lanterna vai na corrente e volta para a mão.
			tiro.modelo = arma.modelo
			tiro.volta = true
			_tiro_na_mao = tiro
			_arma_do_tiro = arma
		if arma.volta or arma.ricocheteia > 0:
			tiro.modelo = arma.modelo
			_tiro_na_mao = tiro
			_arma_do_tiro = arma
			tiro.ricocheteia = arma.ricocheteia
			tiro.volta = arma.volta
			var disco := CylinderMesh.new()
			disco.top_radius = 0.36
			disco.bottom_radius = 0.36
			disco.height = 0.07
			disco.material = ModeloHQ.material(arma.cor, true, 2.0)
			tiro.malha = disco
			_escudo = tiro
		get_parent().add_child(tiro)
		tiro.comecar(origem)
	Efeitos3D.saida(get_parent(), arma.estilo_do_tiro(), origem, rumo, arma.cor)


## Onde a arma está agora (a mão direita), para a corrente da lanterna.
func ponto_da_mao() -> Vector3:
	if _arma_visual and is_instance_valid(_arma_visual) and _arma_visual.is_inside_tree():
		return _arma_visual.global_position
	return global_position + Vector3.UP * 1.3


## Uma flecha acertou: conta como o golpe que a soltou.
func acertar_de_longe(alvo: Node3D, tipo: StringName) -> void:
	var antes := tipo_golpe
	tipo_golpe = tipo
	_acertar(alvo)
	tipo_golpe = antes


func _acertar(alvo: Node3D) -> void:
	var nome := nome_do_golpe(tipo_golpe)
	var dano := dano_do_golpe_atual()
	var de_troca := false
	# As adagas marcam; o golpe seguinte no marcado dá +1 e limpa a marca.
	if bonus_proximo_golpe > 0 and not (arma and arma.projetil and tipo_golpe == &"rasteira"):
		dano += bonus_proximo_golpe
		bonus_proximo_golpe = 0
	if _timer_troca > 0.0:
		# O golpe de troca: o primeiro acerto da arma nova bate mais forte.
		_timer_troca = 0.0
		dano += 1
		de_troca = true
		Efeitos3D.anel(get_parent(), alvo.global_position + Vector3.UP, Efeitos3D.OURO, 1.3, olhar, 0.25)
	if _cobrar_marca(alvo):
		dano += 1
	elif arma and arma.marca_pendente:
		_marcar(alvo)
	if habilidades:
		dano = habilidades.dano_do_golpe(alvo, dano)
	_entregar(alvo, dano, tipo_golpe)
	_pausar_no_impacto()
	_estrela_de_impacto(alvo)
	if arma and not arma.projetil:
		var no_corpo := alvo.global_position + Vector3.UP * 1.0
		var lado := no_corpo - global_position
		lado.y = 0.0
		Efeitos3D.golpe(get_parent(), no_corpo, lado.normalized() if lado.length() > 0.1 else olhar,
			arma.cor, _e_final_tipo(tipo_golpe) or tipo_golpe == &"cima")
	_numero_de_dano(alvo, dano)
	Habitos.registrar(nome)
	acertou.emit(alvo)
	golpe_acertou.emit(("Troca! " + nome) if de_troca else nome, tipo_golpe)
	if tipo_golpe == &"final_pausado" and quadro_no_final:
		var nivel := Habitos.nome_do_nivel(nome)
		var desenho: Texture2D = QuadroHQ.POW
		if arma and arma.onomatopeia_imagem:
			desenho = arma.onomatopeia_imagem
		elif arma:
			desenho = null
		QuadroHQ.mostrar(get_tree(), arma.onomatopeia if arma else "POW!", "%s · %s" % [nome, nivel], desenho)


func _entregar(alvo: Node3D, dano: int, tipo: StringName) -> void:
	if not is_instance_valid(alvo) or not alvo.is_inside_tree():
		return
	alvo.call(&"receber_golpe", dano, global_position)
	if not is_instance_valid(alvo) or not alvo.is_inside_tree():
		return
	if tipo == &"cima" and alvo.has_method(&"lancar"):
		alvo.call(&"lancar", forca_lancamento)
		# O herói sobe junto (só com golpe de perto e saindo do chão).
		if alvo is CharacterBody3D and not (arma and arma.projetil) and _timer_seguir <= 0.0 and is_on_floor():
			_seguindo = alvo
			_timer_seguir = 0.9
			_corte_vale = false
			velocity.y = forca_lancamento
	elif tipo == &"rasteira" and alvo.has_method(&"empurrar"):
		alvo.call(&"empurrar", olhar * 13.0)
		if alvo.has_method(&"lancar"):
			alvo.call(&"lancar", 5.0)
	elif _e_final_tipo(tipo) and not is_on_floor() and alvo.has_method(&"derrubar") \
			and not (alvo is CharacterBody3D and (alvo as CharacterBody3D).is_on_floor()):
		# O final do combo no ar crava o inimigo no chão.
		alvo.call(&"derrubar")
	elif arma and arma.puxa and alvo.has_method(&"empurrar"):
		# A corrente: puxa o inimigo até ficar na frente do herói.
		var para := global_position - alvo.global_position
		para.y = 0.0
		var dist := maxf(para.length() - 1.6, 0.0)
		if dist > 0.0:
			alvo.call(&"empurrar", para.normalized() * sqrt(60.0 * dist))
	elif alvo.has_method(&"empurrar"):
		var lado := alvo.global_position - global_position
		lado.y = 0.0
		lado = lado.normalized() if lado.length() > 0.1 else olhar
		var forca := arma.empurrao if arma else 5.0
		if _e_final_tipo(tipo):
			forca *= 1.6
		if tipo == &"baixo":
			forca *= 0.7
		alvo.call(&"empurrar", lado * forca)


func _pausar_no_impacto() -> void:
	if quadros_de_pausa <= 0:
		return
	Engine.time_scale = 0.05
	_quadros_pausa = quadros_de_pausa


func _marcar(alvo: Node3D) -> void:
	if alvo.has_node(^"Marca"):
		return
	var selo := Label3D.new()
	selo.name = "Marca"
	selo.text = "MARCA"
	selo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	selo.modulate = Color(0.75, 0.3, 0.28)
	selo.outline_modulate = Color(0.05, 0.05, 0.07)
	selo.font_size = 40
	selo.position = Vector3(0, 2.3, 0)
	alvo.add_child(selo)


func _cobrar_marca(alvo: Node3D) -> bool:
	var selo := alvo.get_node_or_null(^"Marca")
	if selo == null:
		return false
	alvo.remove_child(selo)
	selo.queue_free()
	return true


# ---------- Levar dano ----------

func tomar_dano(quanto: int, origem: Vector3) -> bool:
	if invulneravel or vida <= 0:
		return false
	if habilidades and habilidades.aparar_golpe(origem):
		return false
	vida = maxi(vida - quanto, 0)
	vida_mudou.emit(vida)
	if habilidades and habilidades.em_furia():
		# Na fúria do machado o golpe dói, mas não para o herói.
		_timer_dano = invulneravel_dano
		invulneravel = true
		_piscar_corpo()
		if vida == 0:
			morreu.emit()
		return true
	_parar_golpe()
	_passo_combo = 0
	em_dash = false
	mergulhando = false
	_timer_seguir = 0.0
	_timer_pairar = 0.0
	if deslizando:
		deslizando = false
		_mudar_altura(_altura_normal)
		set_collision_mask_value(3, true)
	var lado := global_position - origem
	lado.y = 0.0
	lado = lado.normalized() if lado.length() > 0.1 else -olhar
	velocity = lado * empurrao.x + Vector3.UP * empurrao.y
	_timer_empurrado = tempo_empurrado
	_timer_dano = invulneravel_dano
	invulneravel = true
	_esticar(Vector3(0.8, 1.15, 0.8))
	_tocar(&"dano", 0.25)
	_piscar_corpo()
	if vida == 0:
		morreu.emit()
	return true


func curar(quanto: int) -> void:
	if vida <= 0 or quanto <= 0:
		return
	vida = mini(vida + quanto, vida_maxima)
	vida_mudou.emit(vida)
	_numero_flutuante("+%d" % quanto, Color(0.55, 0.85, 0.6))


## A Ampulheta: vira estátua de vidro. Nada atinge, ninguém vê.
func virar_estatua(segundos: float) -> bool:
	if _timer_estatua > 0.0 or vida <= 0:
		return false
	_parar_golpe()
	em_dash = false
	_timer_estatua = segundos
	invulneravel = true
	escondido = true
	velocity = Vector3(0.0, minf(velocity.y, 0.0), 0.0)
	if _anim:
		_anim.pause()
	for m in _materiais_corpo:
		m.set_shader_parameter(&"clarao", 0.45)
	Efeitos3D.anel(get_parent(), global_position + Vector3.UP * 0.1, Color(0.7, 0.8, 0.9), 1.6, Vector3.UP, 0.3)
	Efeitos3D.estrela(get_parent(), global_position + Vector3.UP, Color(0.8, 0.9, 1.0), 1.0, 10, 0.2)
	return true


func _continuar_estatua(delta: float, no_chao: bool) -> void:
	_timer_estatua -= delta
	velocity.x = 0.0
	velocity.z = 0.0
	if not no_chao:
		velocity.y -= _gravidade * delta
	move_and_slide()
	if _timer_estatua <= 0.0:
		_timer_estatua = 0.0
		escondido = false
		if _timer_dano <= 0.0:
			invulneravel = false
		if _anim:
			_anim.play()
		for m in _materiais_corpo:
			m.set_shader_parameter(&"clarao", 0.0)
		var centro := global_position + Vector3.UP
		Efeitos3D.faiscas(get_parent(), centro, Vector3.UP, Color(0.75, 0.85, 0.95), 14, 6.0, -12.0, 0.45)


func estatua() -> bool:
	return _timer_estatua > 0.0


func _numero_flutuante(texto: String, cor: Color) -> void:
	var numero := Label3D.new()
	numero.text = texto
	numero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	numero.no_depth_test = true
	numero.font_size = 72
	numero.outline_size = 14
	numero.modulate = cor
	numero.outline_modulate = Color(0.05, 0.05, 0.07)
	get_parent().add_child(numero)
	numero.global_position = global_position + Vector3(0, 2.2, 0)
	var t := numero.create_tween().set_parallel()
	t.tween_property(numero, "position:y", numero.position.y + 0.8, 0.6)
	t.tween_property(numero, "modulate:a", 0.0, 0.6).set_delay(0.25)
	t.chain().tween_callback(numero.queue_free)


func restaurar_vida() -> void:
	vida = vida_maxima
	_timer_dano = 0.0
	_timer_empurrado = 0.0
	invulneravel = false
	vida_mudou.emit(vida)


## Leva o herói a um ponto, parado.
func teleportar(ponto: Vector3) -> void:
	global_position = ponto
	_historico.clear()
	velocity = Vector3.ZERO
	em_dash = false
	mergulhando = false
	_segurando_pulo = false
	_timer_empurrado = 0.0
	_timer_seguir = 0.0
	_timer_pairar = 0.0
	_passo_combo = 0
	set_collision_mask_value(3, true)
	if deslizando:
		deslizando = false
		_mudar_altura(_altura_normal)
	_parar_golpe()


## Vira o herói para uma direção na hora (testes e começo de sala).
func virar_para(direcao: Vector3) -> void:
	direcao.y = 0.0
	if direcao.length() < 0.01:
		return
	olhar = direcao.normalized()
	_visual.rotation.y = _angulo(olhar)


# ---------- Armas ----------

## Põe a arma na mão (troca a que estava na mão).
func equipar_arma(nova: Arma) -> void:
	armas[arma_ativa] = nova
	arma = nova
	_passo_combo = 0
	_montar_arma_visual()
	arma_mudou.emit(arma)


## Pegar no pedestal: com a outra mão livre, guarda a de agora nas costas.
func pegar_arma(nova: Arma) -> void:
	if arma == nova:
		return
	var outra := 1 - arma_ativa
	if armas[outra] == nova:
		trocar_arma()
		return
	if armas[outra] == null and arma != null:
		armas[outra] = arma
	equipar_arma(nova)


## Teclas 1 e 2: põe na mão a arma daquele espaço (se for a outra, troca).
func selecionar_arma(espaco: int) -> bool:
	if espaco == arma_ativa or armas[espaco] == null:
		return false
	return trocar_arma()


## A rodinha do mouse troca de arma (a rodinha não segura o botão, por isso vem por evento).
func _unhandled_input(evento: InputEvent) -> void:
	var b := evento as InputEventMouseButton
	if b and b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		trocar_arma()


func _perto_de_botao() -> bool:
	for no in get_tree().get_nodes_in_group(&"botao"):
		if (no as Botao).perto:
			return true
	return false


## A arma das costas, ou null.
func arma_reserva() -> Arma:
	return armas[1 - arma_ativa]


## Troca a arma da mão pela das costas. No meio do combo, o combo continua
## com a arma nova, e o próximo golpe sai mais forte (golpe de troca).
func trocar_arma() -> bool:
	var outra := arma_reserva()
	if outra == null or em_dash or _timer_estatua > 0.0:
		return false
	var passo := passo_do_combo()
	var no_meio := atacando or passo > 0
	arma_ativa = 1 - arma_ativa
	arma = outra
	if atacando:
		_acabar_golpe()
	if no_meio and passo in [1, 2]:
		_passo_combo = passo
		_timer_combo = janela_combo
	_timer_recarga_golpe = 0.0
	_timer_troca = janela_da_troca
	_montar_arma_visual()
	_estourar_arma(_arma_visual)
	_estourar_arma(_arma_costas)
	if corpo_vivo:
		corpo_vivo.sacar()
	if not no_meio and is_on_floor():
		# A13: o gesto de puxar a arma das costas.
		_tocar(&"trocar_arma", 0.25)
	var mao := ponto_da_mao()
	Efeitos3D.estrela(get_parent(), mao, arma.cor.lerp(Efeitos3D.OURO, 0.4), 0.5, 8, 0.16)
	Efeitos3D.faiscas(get_parent(), mao, Vector3.UP, arma.cor.lerp(Efeitos3D.OSSO, 0.4), 6, 4.0, -8.0, 0.25)
	arma_mudou.emit(arma)
	trocou_arma.emit(arma)
	return true


## O próximo golpe ainda ganha o bônus da troca?
func golpe_de_troca_pronto() -> bool:
	return _timer_troca > 0.0


func _montar_arma_visual() -> void:
	_montar_arma_na_mao()
	_montar_arma_costas()


func _montar_arma_na_mao() -> void:
	if _arma_visual:
		_arma_visual.queue_free()
		_arma_visual = null
	if arma == null:
		return
	var esqueleto := _pose.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto == null:
		return
	var mao := BoneAttachment3D.new()
	mao.bone_name = "mao_d"
	esqueleto.add_child(mao)
	_arma_visual = mao
	var modelo := ModeloHQ.da_arma(arma)
	modelo.basis = GIRO_NA_MAO
	mao.add_child(modelo)
	if arma.id == &"adagas" and arma.modelo:
		# A segunda adaga, na mão esquerda.
		var esquerda := BoneAttachment3D.new()
		esquerda.bone_name = "mao_e"
		esqueleto.add_child(esquerda)
		var outra := ModeloHQ.da_arma(arma)
		outra.basis = GIRO_NA_MAO
		esquerda.add_child(outra)
		mao.tree_exiting.connect(esquerda.queue_free)


## A arma reserva fica presa nas costas, na diagonal (cabo no ombro direito):
## assim dá para ver que o herói carrega as duas.
func _montar_arma_costas() -> void:
	if is_instance_valid(_arma_costas):
		_arma_costas.queue_free()
	_arma_costas = null
	var a := arma_reserva()
	if a == null:
		return
	var esqueleto := _pose.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto == null or esqueleto.find_bone("tronco") < 0:
		return
	var anexo := BoneAttachment3D.new()
	anexo.bone_name = "tronco"
	esqueleto.add_child(anexo)
	var modelo := ModeloHQ.da_arma(a)
	var caixa := ModeloHQ.caixa(modelo)
	# O eixo mais comprido vai na diagonal das costas; o mais fino aponta para fora delas.
	var base := ModeloHQ.deitar(caixa.size, Vector3(0, -0.85, -0.53).normalized(), Vector3.LEFT)
	var fino := minf(caixa.size.x, minf(caixa.size.y, caixa.size.z))
	var costas := Vector3(-0.22 - fino * 0.5, 1.22, 0.0)
	var no_esqueleto := Transform3D(base, costas - base * caixa.get_center())
	var osso := esqueleto.get_bone_global_rest(esqueleto.find_bone("tronco"))
	modelo.transform = osso.affine_inverse() * no_esqueleto
	anexo.add_child(modelo)
	_arma_costas = anexo


## A arma nova cresce na mão (troca): um "pop" curto.
func _estourar_arma(no: Node3D) -> void:
	if not is_instance_valid(no) or no.get_child_count() == 0:
		return
	var modelo := no.get_child(0) as Node3D
	var final := modelo.scale
	modelo.scale = final * 0.2
	var t := modelo.create_tween()
	t.tween_property(modelo, "scale", final * 1.15, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(modelo, "scale", final, 0.06)


# ---------- Efeitos ----------

## O risco do golpe: um leque claro na altura do peito, da largura do golpe.
func _risco() -> void:
	var raio := _alcance() + 0.2
	var abertura := deg_to_rad(_abertura())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var partes := maxi(int(abertura / 0.15), 3)
	var dentro := raio * 0.45
	# O leque é desenhado em XZ, apontando para -Z; a textura vai de fora (forte) para dentro.
	for i in partes:
		var a0 := -abertura * 0.5 + abertura * i / partes
		var a1 := -abertura * 0.5 + abertura * (i + 1) / partes
		var u0 := float(i) / partes
		var u1 := float(i + 1) / partes
		var p := [
			Vector3(sin(a0), 0, -cos(a0)) * dentro, Vector3(sin(a0), 0, -cos(a0)) * raio,
			Vector3(sin(a1), 0, -cos(a1)) * raio, Vector3(sin(a1), 0, -cos(a1)) * dentro,
		]
		var uv := [Vector2(u0, 1), Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1)]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_uv(uv[k])
			st.add_vertex(p[k])
	var malha := MeshInstance3D.new()
	malha.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.albedo_texture = RISCO
	material.albedo_color = Color(0.95, 0.93, 0.88, 0.9)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	malha.material_override = material
	get_parent().add_child(malha)
	var base := Basis(Vector3.UP, _angulo(olhar))
	var altura := 1.0
	if tipo_golpe == &"cima":
		# Para cima: o leque fica de pé, subindo à frente.
		base = base * Basis(Vector3.RIGHT, PI / 2)
		altura = 0.4
	elif tipo_golpe == &"golpe_2":
		base = base * Basis(Vector3.FORWARD, 0.35)
	elif tipo_golpe == &"golpe_1":
		base = base * Basis(Vector3.FORWARD, -0.3)
	malha.global_transform = Transform3D(base, global_position + Vector3.UP * altura)
	var t := malha.create_tween()
	t.tween_property(material, "albedo_color:a", 0.0, 0.18).set_delay(0.06)
	t.tween_callback(malha.queue_free)


## O mergulho: uma onda clara no chão.
func _onda_no_chao(raio: float, onde: Vector3 = Vector3.INF) -> void:
	var anel := MeshInstance3D.new()
	var malha := TorusMesh.new()
	malha.inner_radius = 0.85
	malha.outer_radius = 1.0
	anel.mesh = malha
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.93, 0.88, 0.85)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	anel.material_override = material
	get_parent().add_child(anel)
	anel.global_position = (global_position + Vector3.UP * 0.1) if onde == Vector3.INF else onde
	anel.scale = Vector3(0.3, 0.2, 0.3)
	var t := anel.create_tween().set_parallel()
	t.tween_property(anel, "scale", Vector3(raio, 0.2, raio), 0.18)
	t.tween_property(material, "albedo_color:a", 0.0, 0.25)
	t.chain().tween_callback(anel.queue_free)


## O rastro de grafite do dash (arte do GPT, A2), deitado no caminho do dash.
func _estrela_de_impacto(alvo: Node3D) -> void:
	var estrela := Sprite3D.new()
	estrela.texture = IMPACTOS[randi() % IMPACTOS.size()]
	estrela.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	estrela.shaded = false
	estrela.no_depth_test = true
	estrela.pixel_size = 0.005
	estrela.rotation.z = randf_range(-0.5, 0.5)
	get_parent().add_child(estrela)
	var no_corpo := alvo.global_position + Vector3.UP * 1.0
	estrela.global_position = no_corpo.lerp(global_position + Vector3.UP * 1.0, 0.25)
	estrela.scale = Vector3.ONE * 0.5
	var t := estrela.create_tween()
	t.tween_property(estrela, "scale", Vector3.ONE * 1.1, 0.06)
	t.tween_property(estrela, "modulate:a", 0.0, 0.16)
	t.tween_callback(estrela.queue_free)


## O número do dano sobe do alvo e some.
func _numero_de_dano(alvo: Node3D, dano: int) -> void:
	var numero := Label3D.new()
	numero.text = str(dano)
	numero.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	numero.no_depth_test = true
	numero.font_size = 64 + dano * 10
	numero.outline_size = 14
	numero.modulate = Color(0.95, 0.93, 0.88) if dano < 3 else Color(0.88, 0.69, 0.29)
	numero.outline_modulate = Color(0.05, 0.05, 0.07)
	get_parent().add_child(numero)
	numero.global_position = alvo.global_position + Vector3(randf_range(-0.4, 0.4), 2.0, 0)
	var t := numero.create_tween().set_parallel()
	t.tween_property(numero, "position:y", numero.position.y + 0.8, 0.5)
	t.tween_property(numero, "modulate:a", 0.0, 0.5).set_delay(0.2)
	t.chain().tween_callback(numero.queue_free)


func _esticar(escala: Vector3) -> void:
	_visual.scale = escala


func _angulo(direcao: Vector3) -> float:
	return atan2(-direcao.x, -direcao.z)


# ---------- Animação ----------

func _preparar_modelo() -> void:
	_anim = _pose.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var esqueleto := _pose.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto and esqueleto.find_bone("tronco") >= 0:
		corpo_vivo = CorpoVivo.new()
		corpo_vivo.heroi = self
		esqueleto.add_child(corpo_vivo)
	if _anim:
		for nome in LACOS:
			if _anim.has_animation(nome):
				_anim.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	# O modelo do A8 tem textura pintada: vai no shader de memória (três estados de cor).
	var tem_textura := false
	for no in _pose.find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		if malha.mesh and malha.mesh.surface_get_material(0) is BaseMaterial3D \
				and (malha.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture:
			tem_textura = true
	if tem_textura:
		_preparar_modelo_pintado()
		return
	var base := load("res://visual/materiais/protagonista.tres") as ShaderMaterial
	for no in _pose.find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		if malha.mesh == null:
			continue
		for i in malha.mesh.get_surface_count():
			var original := malha.mesh.surface_get_material(i)
			var cor := Color(0.21, 0.27, 0.31)
			if original is BaseMaterial3D:
				cor = (original as BaseMaterial3D).albedo_color
			var material := base.duplicate() as ShaderMaterial
			material.set_shader_parameter(&"cor", cor)
			material.set_shader_parameter(&"cor_sombra", cor.darkened(0.55))
			if material.next_pass is ShaderMaterial:
				material.next_pass = material.next_pass.duplicate()
			malha.set_surface_override_material(i, material)


func _preparar_modelo_pintado() -> void:
	for no in _pose.find_children("*", "MeshInstance3D", true, false):
		var malha := no as MeshInstance3D
		if malha.mesh == null:
			continue
		for i in malha.mesh.get_surface_count():
			var m := ShaderMaterial.new()
			m.shader = SHADER_MEMORIA
			m.set_shader_parameter(&"vazio", COR_VAZIO)
			m.set_shader_parameter(&"vestigio", COR_VESTIGIO)
			m.set_shader_parameter(&"lembranca", COR_LEMBRANCA)
			m.set_shader_parameter(&"memoria", memoria)
			var borda := ShaderMaterial.new()
			borda.shader = ModeloHQ.CONTORNO
			borda.set_shader_parameter(&"espessura", 1.4)
			borda.set_shader_parameter(&"caixa", false)
			borda.set_shader_parameter(&"lembrado", 1.0)
			m.next_pass = borda
			_materiais_corpo.append(m)
			malha.set_surface_override_material(i, m)


## A animação do golpe: o combo da família da arma, o lançador, o golpe no ar.
func _animacao_do_golpe(tipo: StringName, no_chao: bool) -> StringName:
	var familia := arma.familia if arma else ""
	var base: String
	match tipo:
		&"cima": return &"golpe_cima"
		&"golpe_1": base = "golpe_1"
		&"golpe_2": base = "golpe_2"
		_: base = "golpe_3"
	if not no_chao and familia != "arco" and familia != "corrente":
		# A13: um golpe de ar para cada passo do combo.
		var no_ar := StringName("golpe_ar_" + base.right(1))
		if _anim and _anim.has_animation(no_ar):
			return no_ar
		return &"golpe_ar" if base != "golpe_3" else &"golpe_3"
	var nome := StringName(base + ("_" + familia if familia != "" else ""))
	if _anim and _anim.has_animation(nome):
		return nome
	return StringName(base) if _anim and _anim.has_animation(StringName(base)) else &"atacar"


## O risco desenhado da arma (A8): 4 quadros virados para a câmera, na frente do peito.
func _risco_desenhado() -> void:
	var risco := Sprite3D.new()
	risco.texture = arma.risco
	risco.hframes = 4
	risco.pixel_size = 0.0035 * clampf(_alcance() / 2.2, 0.8, 1.6)
	risco.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	risco.shaded = false
	risco.no_depth_test = true
	risco.render_priority = 2
	risco.flip_h = tipo_golpe == &"golpe_2"
	if tipo_golpe == &"cima":
		risco.rotation.z = PI / 2
	get_parent().add_child(risco)
	risco.global_position = global_position + Vector3.UP * 1.1 + olhar * minf(_alcance() * 0.5, 1.6)
	var duracao := maxf(_fim() - _inicio(), 0.1) + 0.08
	var t := risco.create_tween()
	for quadro in [1, 2, 3]:
		t.tween_interval(duracao / 4.0)
		t.tween_callback(func() -> void: risco.frame = quadro)
	t.tween_property(risco, "modulate:a", 0.0, 0.08)
	t.tween_callback(risco.queue_free)


func _tocar(nome: StringName, segurar: float) -> void:
	if _anim == null or not _anim.has_animation(nome):
		return
	# Um fio de mistura entre as animações: tira o "pulo" de uma pose para outra.
	_anim.play(nome, 0.06)
	_anim.seek(0.0, true)
	_anim_travada = segurar


func _atualizar_animacao(delta: float) -> void:
	if _anim == null:
		return
	_anim_travada -= delta
	if _anim_travada > 0.0 or deslizando or mergulhando:
		return
	var plano := Vector2(velocity.x, velocity.z).length()
	var nome: StringName
	if not is_on_floor():
		if velocity.y > 1.5:
			nome = &"pulo_subindo"
		elif velocity.y > -1.5:
			nome = &"pulo_topo"
		else:
			nome = &"pulo_caindo"
	elif plano > 0.5:
		nome = _animacao_de_andar(plano)
	else:
		nome = &"parado"
	match nome:
		&"andar", &"andar_lado_e", &"andar_lado_d", &"andar_tras":
			_anim.speed_scale = clampf(plano / 3.5, 0.8, 1.6)
		&"correr":
			_anim.speed_scale = clampf(plano / 7.0, 0.8, 1.4)
		_:
			_anim.speed_scale = 1.0
	if _anim.current_animation != nome:
		_anim.play(nome, 0.1)


## Com alvo travado, o herói anda de lado ou de costas olhando o alvo.
func _animacao_de_andar(plano: float) -> StringName:
	if _alvo_valido(alvo_travado) and _anim.has_animation(&"andar_lado_e"):
		var mov := Vector3(velocity.x, 0, velocity.z).normalized()
		var frente := mov.dot(olhar)
		var lado := mov.dot(olhar.cross(Vector3.UP))
		if frente < -0.5:
			return &"andar_tras"
		if absf(lado) > 0.6:
			return &"andar_lado_d" if lado > 0.0 else &"andar_lado_e"
	if plano > 5.5 and _anim.has_animation(&"correr"):
		return &"correr"
	return &"andar"


# ---------- Magia (F) ----------

func equipar_magia(nova: Magia) -> void:
	magia = nova
	_timer_magia = 0.0
	magia_mudou.emit(magia)


## Quanto falta para a magia voltar, de 0 (pronta) a 1 (acabou de usar).
func recarga_da_magia() -> float:
	if magia == null or magia.recarga <= 0.0:
		return 0.0
	return clampf(_timer_magia / (magia.recarga * mult_recarga_magia), 0.0, 1.0)


func usar_magia() -> void:
	if magia == null:
		return
	# A sombra no chão: F de novo troca de lugar com ela (não gasta a recarga).
	if magia.id == &"sombra" and is_instance_valid(sombra):
		_trocar_com_a_sombra()
		return
	# O segundo portal sai sem esperar a recarga.
	if magia.id == &"portal" and is_instance_valid(_portal_a) and not is_instance_valid(_portal_b):
		_portal_b = _abrir_portal()
		_portal_a.par = _portal_b
		_portal_b.par = _portal_a
		_portal_b.duracao = _portal_a.duracao
		_timer_magia = magia.recarga * mult_recarga_magia
		magia_usada.emit(magia)
		return
	if _timer_magia > 0.0:
		return
	match magia.id:
		&"rebobinar":
			if not _rebobinar():
				return
		&"mao":
			_mao_da_lembranca()
		&"sombra":
			_soltar_sombra()
		&"nevoa":
			_nevoa_negra()
		&"correntes":
			if not _correntes_do_registro():
				return
		&"portal":
			for p in [_portal_a, _portal_b]:
				if is_instance_valid(p):
					p.fechar()
			_portal_b = null
			_portal_a = _abrir_portal()
			# Só o par gasta a recarga; um portal sozinho some se ninguém abrir o outro.
			return
	_timer_magia = magia.recarga * mult_recarga_magia
	magia_usada.emit(magia)


func _physics_magia(delta: float) -> void:
	_timer_magia = maxf(_timer_magia - delta, 0.0)
	_historico.append([global_position, vida])
	var maximo := int((magia.duracao if magia else 2.5) * Engine.physics_ticks_per_second)
	while _historico.size() > maximo:
		_historico.pop_front()
	if is_instance_valid(sombra):
		_timer_sombra -= delta
		if _timer_sombra <= 0.0:
			sombra.queue_free()
			sombra = null


## Névoa negra: uma onda de névoa que deixa os inimigos lentos e esquecidos.
func _nevoa_negra() -> void:
	var raio := magia.alcance
	var centro := global_position
	FumacaToon.campo(get_parent(), centro, raio, magia.cor, magia.duracao)
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or not alvo.is_inside_tree():
			continue
		var d := alvo.global_position - centro
		d.y = 0.0
		if d.length() > raio:
			continue
		if alvo.has_method(&"desacelerar"):
			alvo.call(&"desacelerar", magia.duracao, 0.35)
		if alvo.has_method(&"esquecer"):
			alvo.call(&"esquecer", magia.duracao * 0.6)
		# Uma coroa de névoa na cabeça de quem esqueceu.
		for i in 3:
			FumacaToon.nuvem(get_parent(), alvo.global_position + Vector3(randf_range(-0.3, 0.3), 2.0, randf_range(-0.3, 0.3)),
				magia.cor, 0.5, magia.duracao * 0.6, Vector3.UP * 0.3, FumacaToon.BORDA_SOMBRA, 0.15 + i * 0.1)
	# Os inimigos esquecem o herói; a trava dele continua.


## Correntes do registro: prende no lugar quem estiver em volta do ponto.
func _correntes_do_registro() -> bool:
	var ponto := ponto_da_magia()
	var raio := 3.5
	var presos := 0
	Efeitos3D.anel(get_parent(), ponto + Vector3.UP * 0.1, Efeitos3D.OURO, raio, Vector3.UP, 0.4)
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or not alvo.is_inside_tree():
			continue
		var d := alvo.global_position - ponto
		d.y = 0.0
		if d.length() > raio:
			continue
		presos += 1
		if alvo.has_method(&"prender"):
			alvo.call(&"prender", magia.duracao)
		for i in 3:
			var a := TAU * i / 3.0 + randf() * 0.5
			var chao := alvo.global_position + Vector3(cos(a), 0.02, sin(a)) * 1.3
			Efeitos3D.corrente(get_parent(), chao, alvo, magia.duracao)
		alvo.call(&"receber_golpe", magia.dano, ponto)
	if presos == 0:
		return false
	return true


func _abrir_portal() -> Portal:
	var portal := Portal.new()
	portal.cor = magia.cor
	portal.duracao = magia.duracao
	get_parent().add_child(portal)
	var frente := olhar
	frente.y = 0.0
	frente = frente.normalized() if frente.length() > 0.1 else Vector3.FORWARD
	portal.global_position = global_position + frente * 2.2
	portal.global_position.y = global_position.y
	# O portal olha para longe do herói: entrar andando para a frente.
	portal.look_at(portal.global_position + frente, Vector3.UP)
	return portal


## Volta para onde estava há uns segundos, com a vida de então (se era mais).
func _rebobinar() -> bool:
	if _historico.size() < 10:
		return false
	var caminho: Array[Vector3] = []
	for registro in _historico:
		caminho.append(registro[0] + Vector3.UP)
	var antigo: Array = _historico[0]
	_rastro_do_tempo(caminho)
	teleportar(antigo[0])
	if antigo[1] > vida:
		vida = antigo[1]
		vida_mudou.emit(vida)
	_historico.clear()
	_timer_dano = 0.4
	invulneravel = true
	_esticar(Vector3(0.7, 1.3, 0.7))
	return true


func _rastro_do_tempo(caminho: Array[Vector3]) -> void:
	var linha := MeshInstance3D.new()
	var malha := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = magia.cor if magia else Color.WHITE
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	malha.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, material)
	for ponto in caminho:
		malha.surface_add_vertex(ponto)
	malha.surface_end()
	linha.mesh = malha
	get_parent().add_child(linha)
	var t := linha.create_tween()
	t.tween_property(material, "albedo_color:a", 0.0, 0.6)
	t.tween_callback(linha.queue_free)


## Onde a magia mira: o alvo travado, o inimigo mais à frente da câmera, ou um ponto à frente.
func ponto_da_magia() -> Vector3:
	var alvo := _alvo_valido(alvo_travado)
	if alvo == null:
		alvo = _melhor_alvo(_frente_da_camera(), magia.alcance, 35.0)
	if alvo:
		return alvo.global_position
	return global_position + _frente_da_camera() * 5.0


## Uma mão enorme cai do alto no ponto: aviso no chão, depois o tapa.
func _mao_da_lembranca() -> void:
	var ponto := ponto_da_magia()
	var raio := 2.6
	var aviso := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = raio
	disco.bottom_radius = raio
	disco.height = 0.02
	aviso.mesh = disco
	var claro := StandardMaterial3D.new()
	claro.albedo_color = Color(magia.cor, 0.3)
	claro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	claro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aviso.material_override = claro
	get_parent().add_child(aviso)
	aviso.global_position = ponto + Vector3.UP * 0.05
	var mao := _montar_mao(ModeloHQ.material(magia.cor, true, 3.0))
	get_parent().add_child(mao)
	mao.global_position = ponto + Vector3.UP * 7.0
	var t := mao.create_tween()
	t.tween_property(mao, "global_position", ponto + Vector3.UP * 0.3, magia.duracao) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void: _tapa_da_mao(ponto, raio))
	t.tween_property(mao, "scale", Vector3(1.2, 0.3, 1.2), 0.08)
	t.tween_interval(0.2)
	t.tween_property(mao, "scale", Vector3.ZERO, 0.15)
	t.tween_callback(mao.queue_free)
	t.tween_callback(aviso.queue_free)


## A mão aberta, de palma para baixo, com os dedos para longe do herói.
func _montar_mao(material: Material) -> Node3D:
	var mao := Node3D.new()
	var partes := [
		[Vector3(2.2, 0.45, 2.0), Vector3(0, 0, 0)],
		[Vector3(0.42, 0.38, 1.5), Vector3(-0.8, 0, -1.7)],
		[Vector3(0.42, 0.38, 1.8), Vector3(-0.27, 0, -1.85)],
		[Vector3(0.42, 0.38, 1.7), Vector3(0.27, 0, -1.8)],
		[Vector3(0.42, 0.38, 1.3), Vector3(0.8, 0, -1.6)],
		[Vector3(1.3, 0.38, 0.45), Vector3(1.5, 0, 0.4)],
	]
	for parte in partes:
		var peca := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = parte[0]
		peca.mesh = caixa
		peca.position = parte[1]
		peca.material_override = material
		mao.add_child(peca)
	mao.rotation.y = _angulo(olhar)
	return mao


func _tapa_da_mao(ponto: Vector3, raio: float) -> void:
	var antes := tipo_golpe
	tipo_golpe = &"magia"
	for no in get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or not alvo.is_inside_tree():
			continue
		var d := alvo.global_position - ponto
		if absf(d.y) > 2.0:
			continue
		d.y = 0.0
		if d.length() <= raio + 0.4:
			alvo.call(&"receber_golpe", magia.dano, ponto)
			if is_instance_valid(alvo) and alvo.is_inside_tree() and alvo.has_method(&"lancar"):
				alvo.call(&"lancar", 9.0)
			_numero_de_dano(alvo, magia.dano)
			_estrela_de_impacto(alvo)
			acertou.emit(alvo)
	tipo_golpe = antes
	_onda_no_chao(raio, ponto + Vector3.UP * 0.1)


## A sombra corre à frente e fica lá, repetindo os golpes.
func _soltar_sombra() -> void:
	sombra = Node3D.new()
	var corpo := MeshInstance3D.new()
	var capsula := CapsuleMesh.new()
	capsula.radius = 0.35
	capsula.height = 1.8
	corpo.mesh = capsula
	corpo.position.y = 0.9
	var escuro := StandardMaterial3D.new()
	escuro.albedo_color = Color(magia.cor, 0.65)
	escuro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	escuro.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	corpo.material_override = escuro
	sombra.add_child(corpo)
	get_parent().add_child(sombra)
	sombra.global_position = global_position
	_timer_sombra = magia.duracao
	# Corre até o alcance, ou até a parede.
	var destino := global_position + olhar * magia.alcance
	var consulta := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP, destino + Vector3.UP, 1)
	var bateu := get_world_3d().direct_space_state.intersect_ray(consulta)
	if bateu:
		destino = bateu.position - olhar * 0.6 - Vector3.UP
	sombra.create_tween().tween_property(sombra, "global_position", destino, 0.22)


func _trocar_com_a_sombra() -> void:
	var la := sombra.global_position
	sombra.global_position = global_position
	var aqui := velocity
	teleportar(la)
	velocity = aqui
	_esticar(Vector3(0.7, 1.3, 0.7))
	_timer_sombra = minf(_timer_sombra, 0.6)


func _piscar_corpo() -> void:
	for m in _materiais_corpo:
		m.set_shader_parameter(&"clarao", 0.8)
	get_tree().create_timer(0.08).timeout.connect(func() -> void:
		for m in _materiais_corpo:
			m.set_shader_parameter(&"clarao", 0.0))

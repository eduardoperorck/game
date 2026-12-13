class_name Habilidades
extends Node
## O kit da arma da mão, no jeito do Valorant:
## C, Q e E (habilidades com recarga; o C da espada é o lançador do combo)
## e X (suprema, gasta a barra de Lembrança cheia). Cada arma lembra um
## campeão do LoL (ver docs/sistema-de-combate.md).
## A Lembrança enche acertando golpes; a suprema esvazia tudo.
##
## As habilidades são montadas com poucos blocos: um movimento com golpe no caminho
## (`_mover`), uma janela de defesa (`_defender`), golpes numa área ou num cone,
## tiros (`TiroHabilidade`) e sequências no tempo (chuvas, rachaduras).

signal lembranca_mudou(valor: float)
signal usou(tecla: StringName, nome: String)

const LEMBRANCA_MAX := 100.0
const LANCADOR := {"nome": "Lançador", "jeito": "joga o inimigo para cima (e você sobe junto)"}
const KITS := {
	&"espada": {
		&"c": LANCADOR,
		&"q": {"nome": "Corte em linha", "jeito": "avança 5 m cortando tudo no caminho", "recarga": 6.0},
		&"e": {"nome": "Aparar", "jeito": "segura o golpe e estoca: quem bateu fica atordoado", "recarga": 8.0},
		&"x": {"nome": "Mil cortes", "jeito": "vira sombra e corta todos em volta"},
	},
	&"adagas": {
		&"c": {"nome": "Lâmina que quica", "jeito": "a adaga pula de inimigo em inimigo (até 3)", "recarga": 4.0},
		&"q": {"nome": "Passo das sombras", "jeito": "aparece atrás do alvo; o próximo golpe bate +2", "recarga": 7.0},
		&"e": {"nome": "Marca", "jeito": "marca o alvo: o próximo golpe nele dobra", "recarga": 9.0},
		&"x": {"nome": "Some na sombra", "jeito": "fica invisível por 6 s; o primeiro golpe bate triplo"},
	},
	&"machado": {
		&"c": {"nome": "Giro", "jeito": "gira o machado: a ponta bate mais e cura", "recarga": 5.0},
		&"q": {"nome": "Golpe no chão", "jeito": "racha o chão na frente e joga todos para cima", "recarga": 7.0},
		&"e": {"nome": "Fúria", "jeito": "por 5 s, +1 de dano e não para quando apanha", "recarga": 14.0},
		&"x": {"nome": "Racha o chão", "jeito": "uma rachadura de 12 m que lança tudo no caminho"},
	},
	&"lanca": {
		&"c": {"nome": "Estocada", "jeito": "fura em linha reta até 6 m", "recarga": 3.5},
		&"q": {"nome": "Salto com a lança", "jeito": "salta alto e cai cravando a lança", "recarga": 6.0},
		&"e": {"nome": "Puxão", "jeito": "puxa o alvo até a ponta da lança", "recarga": 8.0},
		&"x": {"nome": "Chuva de lanças", "jeito": "lanças caem do alto em volta do alvo"},
	},
	&"arco": {
		&"c": {"nome": "Leque", "jeito": "7 flechas em leque que deixam lento", "recarga": 5.0},
		&"q": {"nome": "Recuo", "jeito": "salta para trás e atira", "recarga": 6.0},
		&"e": {"nome": "Flecha marcada", "jeito": "uma flecha que persegue o alvo e o marca", "recarga": 9.0},
		&"x": {"nome": "Olho de águia", "jeito": "por 8 s as flechas vão o dobro de longe e batem +1"},
	},
	&"lanterna": {
		&"c": {"nome": "Açoite", "jeito": "a corrente varre a linha: joga todos para a frente", "recarga": 5.0},
		&"q": {"nome": "Luz que cega", "jeito": "um clarão à frente: esquecem você e ficam lentos", "recarga": 8.0},
		&"e": {"nome": "Lanterna no chão", "jeito": "deixa a lanterna acesa: quem chega perto queima e fica lento", "recarga": 12.0},
		&"x": {"nome": "Corrente em todos", "jeito": "acorrenta e puxa todos em volta"},
	},
	&"escudo": {
		&"c": {"nome": "Golpe do escudo", "jeito": "o próximo golpe atordoa e bate +1", "recarga": 5.0},
		&"q": {"nome": "Investida", "jeito": "avança com o escudo e empurra longe", "recarga": 6.0},
		&"e": {"nome": "Bloqueio perfeito", "jeito": "segura qualquer golpe por 0,8 s e atordoa quem bateu", "recarga": 6.0},
		&"x": {"nome": "Parede de escudos", "jeito": "escudos giram em volta: nada atravessa por 6 s"},
	},
}
const KIT_PADRAO := {&"c": LANCADOR}

const CORTE_DISTANCIA := 5.0
const CORTE_TEMPO := 0.15
const CORTE_DANO := 2
const APARAR_TEMPO := 0.5
const APARAR_DANO := 3
const SUPREMA_RAIO := 9.0
const SUPREMA_GOLPES := 8
const SUPREMA_INTERVALO := 0.13

var heroi: Heroi
var lembranca := 0.0
## Recarga de cada arma e tecla ("espada:q"): trocar de arma não zera nem divide.
var _recargas := {}
var _total := {}

# Movimento com golpe no caminho (corte, investida, recuo, salto).
var _timer_mov := 0.0
var _mov_tempo := 0.0
var _mov_vel := Vector3.ZERO
var _mov_gravidade := false
var _mov_ate_o_chao := false
var _mov_de := Vector3.ZERO
var _mov_raio := 0.0
var _mov_bate: Callable
var _mov_fim: Callable
var _cortados: Array[Node3D] = []

# Janela de defesa (aparar, bloqueio).
var _timer_defesa := 0.0
var _defesa_dano := 0
var _defesa_prende := 0.0
var _defesa_nome := ""
## A espada estoca no fim do aparar (o W da Fiora).
var _estocar := false

# Espada X.
var _suprema := false
var _alvos: Array[Node3D] = []
var _golpes := 0
var _timer_proximo := 0.0

# Efeitos que duram.
var _timer_furia := 0.0
var _timer_parede := 0.0
var _parede: Node3D
var _marcado: Node3D
var _timer_marca := 0.0
var _timer_aguia := 0.0
var _timer_sumido := 0.0
var _timer_golpe_forte := 0.0
var _luz_aguia: OmniLight3D

const ATORDOAR_APARAR := 1.5
const ATORDOAR_ESCUDO := 1.2


func _ready() -> void:
	heroi = get_parent() as Heroi
	heroi.golpe_acertou.connect(_ao_acertar)


# ---------- Consultas (HUD e testes) ----------

func kit() -> Dictionary:
	var a := heroi.arma
	return KITS.get(a.id, KIT_PADRAO) if a else KIT_PADRAO


func _chave(tecla: StringName) -> String:
	return "%s:%s" % [heroi.arma.id if heroi.arma else &"", tecla]


func info(tecla: StringName) -> Dictionary:
	return kit().get(tecla, {})


## Quanto falta da recarga, de 0 (pronta) a 1.
func recarga(tecla: StringName) -> float:
	if tecla == &"x":
		return 1.0 - lembranca / LEMBRANCA_MAX
	return clampf(_recargas.get(_chave(tecla), 0.0) / _total.get(_chave(tecla), 1.0), 0.0, 1.0)


func segundos(tecla: StringName) -> float:
	return maxf(_recargas.get(_chave(tecla), 0.0), 0.0)


func pronta(tecla: StringName) -> bool:
	if info(tecla).is_empty():
		return false
	if tecla == &"x":
		return lembranca >= LEMBRANCA_MAX
	return _recargas.get(_chave(tecla), 0.0) <= 0.0


func ganhar(valor: float) -> void:
	lembranca = clampf(lembranca + valor, 0.0, LEMBRANCA_MAX)
	lembranca_mudou.emit(lembranca)


## Durante o movimento, a defesa e a suprema da espada, quem move o corpo são as habilidades.
func controla_corpo() -> bool:
	return _timer_mov > 0.0 or _timer_defesa > 0.0 or _suprema


func aparando() -> bool:
	return _timer_defesa > 0.0


func em_suprema() -> bool:
	return _suprema


func em_furia() -> bool:
	return _timer_furia > 0.0


## A parede de escudos: nada atinge o herói.
func protegido() -> bool:
	return _timer_parede > 0.0


## O C da arma é uma habilidade própria (a espada usa o lançador do combo).
func c_proprio() -> bool:
	var a := heroi.arma
	return a != null and has_method("_%s_c" % a.id)


## Quanto falta de um efeito ligado pela tecla (0 se nenhum), para o HUD.
func durando(tecla: StringName) -> float:
	var id: StringName = heroi.arma.id if heroi.arma else &""
	match [id, tecla]:
		[&"machado", &"e"]: return maxf(_timer_furia, 0.0)
		[&"arco", &"x"]: return maxf(_timer_aguia, 0.0)
		[&"adagas", &"x"]: return maxf(_timer_sumido, 0.0)
		[&"escudo", &"c"]: return maxf(_timer_golpe_forte, 0.0)
		[&"escudo", &"x"]: return maxf(_timer_parede, 0.0)
	return 0.0


func olho_de_aguia() -> bool:
	return _timer_aguia > 0.0


func sumido() -> bool:
	return _timer_sumido > 0.0


func golpe_forte() -> bool:
	return _timer_golpe_forte > 0.0


func marcado() -> Node3D:
	return _marcado if _timer_marca > 0.0 and is_instance_valid(_marcado) else null


## O herói pergunta isto antes de entregar um golpe: a fúria e a marca mudam o dano.
func dano_do_golpe(alvo: Node3D, dano: int) -> int:
	if em_furia():
		dano += 1
	if olho_de_aguia() and heroi.arma and heroi.arma.projetil:
		dano += 1
	if golpe_forte():
		_timer_golpe_forte = 0.0
		dano += 1
		_atordoar(alvo, ATORDOAR_ESCUDO)
		heroi._numero_flutuante("Atordoou!", Efeitos3D.OURO)
	if sumido():
		dano *= 3
		heroi._numero_flutuante("Pelas costas!", Efeitos3D.OURO)
		Efeitos3D.estrela(heroi.get_parent(), alvo.global_position + Vector3.UP * 1.2, Efeitos3D.OSSO, 1.3, 12, 0.25)
		_revelar()
	if alvo == marcado():
		dano *= 2
		_marcado = null
		_timer_marca = 0.0
		heroi._numero_flutuante("Marca!", Efeitos3D.OURO)
		Efeitos3D.estrela(heroi.get_parent(), alvo.global_position + Vector3.UP * 1.2, Efeitos3D.OURO, 1.0, 10, 0.2)
	return dano


# ---------- Entrada ----------

func _physics_process(delta: float) -> void:
	for t in _recargas:
		_recargas[t] = _recargas[t] - delta
	_timer_furia -= delta
	_timer_marca -= delta
	_timer_golpe_forte -= delta
	if _timer_aguia > 0.0:
		_timer_aguia -= delta
		if _timer_aguia <= 0.0 and is_instance_valid(_luz_aguia):
			_luz_aguia.queue_free()
	if _timer_sumido > 0.0:
		_timer_sumido -= delta
		if _timer_sumido <= 0.0:
			_revelar()
		elif not heroi.em_dash:
			_vestir_sombra()
	if _timer_parede > 0.0:
		_continuar_parede(delta)
	if heroi.estatua() or heroi.vida <= 0 or controla_corpo():
		return
	if Input.is_action_just_pressed(&"habilidade"):
		usar(&"q")
	elif Input.is_action_just_pressed(&"assinatura"):
		usar(&"e")
	elif Input.is_action_just_pressed(&"suprema"):
		usar(&"x")


func usar(tecla: StringName) -> bool:
	if not pronta(tecla) or controla_corpo() or heroi.em_dash:
		if tecla == &"x" and not info(&"x").is_empty() and lembranca < LEMBRANCA_MAX:
			heroi._numero_flutuante("Lembrança %d%%" % roundi(lembranca), Efeitos3D.OSSO)
		return false
	var id: StringName = heroi.arma.id if heroi.arma else &""
	var nome_funcao := "_%s_%s" % [id, tecla]
	if not has_method(nome_funcao):
		return false
	heroi._parar_golpe()
	var feito: bool = call(nome_funcao)
	if not feito:
		return false
	var t: float = info(tecla).get("recarga", 0.0)
	if t > 0.0:
		_recargas[_chave(tecla)] = t
		_total[_chave(tecla)] = t
	if tecla == &"x":
		lembranca = 0.0
		lembranca_mudou.emit(lembranca)
		heroi._numero_flutuante(String(info(&"x").get("nome", "")).to_upper(), Efeitos3D.OURO)
	usou.emit(tecla, info(tecla).get("nome", ""))
	return true


## Chamado pelo herói no lugar do andar, enquanto controla_corpo().
func mover(delta: float) -> void:
	if _suprema:
		_continuar_suprema(delta)
	elif _timer_mov > 0.0:
		_continuar_mov(delta)
	elif _timer_defesa > 0.0:
		_timer_defesa -= delta
		heroi.velocity = Vector3(0, minf(heroi.velocity.y, 0.0) * 0.5, 0)
		if _timer_defesa <= 0.0 and _estocar:
			# Ninguém bateu: estoca do mesmo jeito, mas só deixa lento.
			_estocar = false
			_estocada(false)


func _ao_acertar(_nome: String, tipo: StringName) -> void:
	match tipo:
		&"suprema":
			pass
		&"aparar":
			ganhar(15.0)
		_:
			ganhar(5.0)


# ---------- Blocos ----------

## Move o herói por `tempo` com velocidade `vel`, batendo (com `bate`) em quem
## passar até `raio` do caminho. Com `ate_o_chao`, só acaba ao pousar.
func _mover(vel: Vector3, tempo: float, raio: float, bate: Callable, gravidade := false,
		ate_o_chao := false, fim := Callable()) -> void:
	_timer_mov = tempo
	_mov_tempo = 0.0
	_mov_vel = vel
	_mov_gravidade = gravidade
	_mov_ate_o_chao = ate_o_chao
	_mov_raio = raio
	_mov_bate = bate
	_mov_fim = fim
	_mov_de = heroi.global_position
	_cortados.clear()
	heroi.invulneravel = true
	heroi.set_collision_mask_value(3, false)
	heroi.velocity = vel


func _continuar_mov(delta: float) -> void:
	_mov_tempo += delta
	if _mov_gravidade:
		_mov_vel.y -= heroi._gravidade * delta
	heroi.velocity = _mov_vel
	if _mov_raio > 0.0 and _mov_bate.is_valid():
		var aqui := heroi.global_position
		var plano := Vector3(_mov_vel.x, 0, _mov_vel.z).normalized()
		for alvo in _atingiveis():
			if alvo in _cortados:
				continue
			if _distancia_ao_trecho(alvo.global_position, _mov_de, aqui + plano * 0.8) <= _mov_raio:
				_cortados.append(alvo)
				_mov_bate.call(alvo)
	var acabou: bool
	if _mov_ate_o_chao:
		acabou = (_mov_tempo > 0.15 and heroi.is_on_floor()) or _mov_tempo > 2.0
	else:
		_timer_mov -= delta
		acabou = _timer_mov <= 0.0
	if acabou:
		_timer_mov = 0.0
		heroi.velocity = Vector3(_mov_vel.x, 0, _mov_vel.z).limit_length(2.0)
		heroi.set_collision_mask_value(3, true)
		if heroi._timer_dano <= 0.0:
			heroi.invulneravel = false
		if _mov_fim.is_valid():
			_mov_fim.call()


## Abre uma janela de defesa: o golpe que chegar não tira vida e é devolvido.
func _defender(tempo: float, dano: int, prende: float, nome: String) -> void:
	_timer_defesa = tempo
	_defesa_dano = dano
	_defesa_prende = prende
	_defesa_nome = nome
	_estocar = false
	heroi._tocar(&"golpe_1", tempo)
	Efeitos3D.anel(heroi.get_parent(), heroi.global_position + Vector3.UP * 1.1 + heroi.olhar * 0.6,
		Efeitos3D.OSSO, 0.7, heroi.olhar, tempo)


## O herói chama isto ao levar um golpe. Defendendo: não toma dano e devolve.
func aparar_golpe(origem: Vector3) -> bool:
	if protegido():
		Efeitos3D.faiscas(heroi.get_parent(), origem + Vector3.UP, Vector3.UP, Efeitos3D.OSSO, 5, 4.0, -8.0, 0.2)
		return true
	if _timer_defesa <= 0.0:
		return false
	_timer_defesa = 0.0
	var quem: Node3D = null
	var perto := 3.5
	for alvo in _atingiveis():
		var d := alvo.global_position.distance_to(origem)
		if d < perto:
			perto = d
			quem = alvo
	heroi._numero_flutuante(_defesa_nome + "!", Efeitos3D.OURO)
	Efeitos3D.estrela(heroi.get_parent(), heroi.ponto_da_mao(), Efeitos3D.OURO, 0.9, 10, 0.2)
	# Defendeu certo: a assinatura volta mais rápido.
	_recargas[_chave(&"e")] = 2.0
	_total[_chave(&"e")] = 2.0
	if quem:
		heroi.virar_para(quem.global_position - heroi.global_position)
	if _estocar:
		_estocar = false
		_estocada(true)
	elif quem:
		_bater(quem, _defesa_dano, &"aparar", _defesa_nome)
		_atordoar(quem, _defesa_prende)
	heroi._pausar_no_impacto()
	return true


## O fim do aparar da espada: uma estocada reta de 5 m. Se aparou, atordoa
## todos na linha; se não, só deixa lento.
func _estocada(aparou: bool) -> void:
	var de := heroi.global_position
	var ate := de + heroi.olhar * 5.0
	heroi._tocar(&"golpe_3", 0.3)
	_risco_no_ar(de + heroi.olhar * 0.6 + Vector3.UP * 1.1, ate + Vector3.UP * 1.1)
	for alvo in _atingiveis():
		if _distancia_ao_trecho(alvo.global_position, de, ate) > 1.0:
			continue
		if aparou:
			_bater(alvo, APARAR_DANO, &"aparar", "Aparou")
			_atordoar(alvo, ATORDOAR_APARAR)
		else:
			_bater(alvo, 1, &"habilidade", "Estocada")
			_chamar(alvo, &"desacelerar", [1.5, 0.5])


## Atordoado: não anda nem bate (as estrelas em volta da cabeça mostram).
func _atordoar(alvo: Node3D, segundos: float) -> void:
	_chamar(alvo, &"prender", [segundos])


## Adagas X: o corpo vira sombra rala, só os olhos aparecem.
func _vestir_sombra() -> void:
	if heroi._tween_sombra and heroi._tween_sombra.is_valid():
		heroi._tween_sombra.kill()
	heroi._criar_olhos()
	heroi._olhos.visible = true
	heroi._contorno_do_corpo(0.0)
	heroi._desfazer_corpo(0.62)
	heroi._pintar_sombra(1.0)
	heroi.escondido = true


func _revelar() -> void:
	if _timer_sumido <= 0.0 and not heroi.escondido:
		return
	_timer_sumido = 0.0
	heroi.escondido = heroi.estatua()
	heroi._voltar_da_sombra()


func _atingiveis() -> Array[Node3D]:
	var lista: Array[Node3D] = []
	for no in heroi.get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo and alvo.is_inside_tree():
			lista.append(alvo)
	return lista


func _em_volta(centro: Vector3, raio: float) -> Array[Node3D]:
	return _atingiveis().filter(func(a: Node3D) -> bool:
		var d := a.global_position - centro
		d.y = 0.0
		return d.length() <= raio)


## Quem está num cone à frente do herói.
func _no_cone(alcance: float, graus: float) -> Array[Node3D]:
	var aqui := heroi.global_position
	return _atingiveis().filter(func(a: Node3D) -> bool:
		var d := a.global_position - aqui
		d.y = 0.0
		if d.length() > alcance:
			return false
		return d.length() < 1.0 or rad_to_deg(heroi.olhar.angle_to(d.normalized())) <= graus * 0.5)


## O alvo travado, ou o melhor à frente.
func _alvo(alcance: float) -> Node3D:
	var a := heroi._alvo_valido(heroi.alvo_travado)
	if a and a.global_position.distance_to(heroi.global_position) <= alcance:
		return a
	var na_frente := heroi._melhor_alvo(heroi.olhar, alcance, 70.0)
	return na_frente if na_frente else heroi._melhor_alvo(heroi.olhar, alcance, 180.0)


func _rumo_ao(alvo: Node3D) -> Vector3:
	if alvo == null:
		return heroi.olhar
	var r := alvo.global_position - heroi.global_position
	r.y = 0.0
	return r.normalized() if r.length() > 0.1 else heroi.olhar


func _bater(alvo: Node3D, dano: int, tipo: StringName, nome: String) -> void:
	if not is_instance_valid(alvo) or not alvo.is_inside_tree():
		return
	var no_corpo := alvo.global_position + Vector3.UP
	heroi._entregar(alvo, dano, tipo)
	Efeitos3D.golpe(heroi.get_parent(), no_corpo, heroi.olhar, heroi.arma.cor if heroi.arma else Efeitos3D.OSSO, true)
	if is_instance_valid(alvo):
		heroi._numero_de_dano(alvo, dano)
	heroi.acertou.emit(alvo)
	heroi.golpe_acertou.emit(nome, tipo)


func _chamar(alvo: Node3D, metodo: StringName, args: Array) -> void:
	if is_instance_valid(alvo) and alvo.has_method(metodo):
		alvo.callv(metodo, args)


## Faz `acao` em cada momento de `momentos` (segundos), presa ao herói.
func _sequencia(momentos: Array, acao: Callable) -> void:
	var t := heroi.create_tween()
	var antes := 0.0
	for i in momentos.size():
		t.tween_interval(maxf(float(momentos[i]) - antes, 0.0))
		t.tween_callback(acao.bind(i))
		antes = float(momentos[i])


func _tiro(origem: Vector3, rumo: Vector3, ao_acertar: Callable, seguir: Node3D = null,
		atravessa := false) -> TiroHabilidade:
	var t := TiroHabilidade.new()
	t.rumo = rumo.normalized()
	t.seguir = seguir
	t.atravessa = atravessa
	t.ao_acertar = ao_acertar
	heroi.get_parent().add_child(t)
	t.global_position = origem
	return t


static func _distancia_ao_trecho(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := Vector3(b.x - a.x, 0, b.z - a.z)
	var ap := Vector3(p.x - a.x, 0, p.z - a.z)
	var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (ap - ab * t).length()


## Um risco reto no ar (o rastro do corte): branco-osso no meio, negro por fora.
func _risco_no_ar(de: Vector3, ate: Vector3) -> void:
	var comprimento := de.distance_to(ate)
	if comprimento < 0.3:
		return
	var onde := heroi.get_parent()
	for camada in [[0.16, Color(0.03, 0.03, 0.035)], [0.06, Efeitos3D.OSSO]]:
		var no := MeshInstance3D.new()
		var caixa := BoxMesh.new()
		caixa.size = Vector3(camada[0], camada[0], comprimento)
		no.mesh = caixa
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = camada[1]
		no.material_override = m
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		onde.add_child(no)
		no.global_position = (de + ate) * 0.5
		no.look_at(ate, Vector3.UP if absf((ate - de).normalized().y) < 0.99 else Vector3.RIGHT)
		var t := no.create_tween()
		t.tween_property(no, "scale", Vector3(0.0, 0.0, 1.0), 0.25).set_delay(0.08)
		t.tween_callback(no.queue_free)


## Uma rachadura no chão num ponto: onda, poeira e quem estiver perto vai para cima.
func _rachar(ponto: Vector3, raio: float, dano: int, nome: String, forca: float) -> void:
	heroi._onda_no_chao(raio, ponto)
	FumacaToon.sopro(heroi.get_parent(), ponto, Color(0.3, 0.29, 0.28), 2, raio, 0.35, FumacaToon.BORDA_POEIRA, 0.6)
	for alvo in _em_volta(ponto, raio):
		_bater(alvo, dano, &"habilidade", nome)
		_chamar(alvo, &"lancar", [forca])


## Uma peça (a lança, a flecha) que cai do alto num ponto e crava.
func _cair_do_alto(ponto: Vector3, raio: float, dano: int, nome: String) -> void:
	var peca := ModeloHQ.da_arma(heroi.arma) if heroi.arma else Node3D.new()
	var caixa := ModeloHQ.caixa(peca)
	var suporte := Node3D.new()
	heroi.get_parent().add_child(suporte)
	suporte.add_child(peca)
	peca.basis = ModeloHQ.deitar(caixa.size, Vector3.DOWN, Vector3.RIGHT)
	suporte.global_position = ponto + Vector3.UP * 12.0
	var t := suporte.create_tween()
	t.tween_property(suporte, "global_position", ponto + Vector3.UP * 0.6, 0.22).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		heroi._onda_no_chao(raio * 0.8, ponto)
		for alvo in _em_volta(ponto, raio):
			_bater(alvo, dano, &"habilidade", nome)
			_chamar(alvo, &"desacelerar", [1.5, 0.5]))
	t.tween_interval(0.6)
	t.tween_property(suporte, "scale", Vector3.ZERO, 0.15)
	t.tween_callback(suporte.queue_free)


# ---------- Espada ----------

func _espada_q() -> bool:
	var rumo := _rumo_ao(_alvo(CORTE_DISTANCIA + 1.0))
	heroi.virar_para(rumo)
	heroi._tocar(&"golpe_3", CORTE_TEMPO + 0.2)
	FumacaToon.sopro(heroi.get_parent(), heroi.global_position + Vector3.UP * 0.2, Heroi.COR_SOMBRA, 4, 0.8, 0.35)
	var de := heroi.global_position
	_mover(rumo * (CORTE_DISTANCIA / CORTE_TEMPO), CORTE_TEMPO, 1.3,
		func(a: Node3D) -> void: _bater(a, CORTE_DANO, &"corte", "Corte em linha"), false, false,
		func() -> void: _risco_no_ar(de + rumo * 1.2 + Vector3.UP, heroi.global_position + Vector3.UP))
	return true


func _espada_e() -> bool:
	_defender(APARAR_TEMPO, APARAR_DANO, ATORDOAR_APARAR, "Aparou")
	_estocar = true
	return true


func _espada_x() -> bool:
	_alvos = _em_volta(heroi.global_position, SUPREMA_RAIO)
	if _alvos.is_empty():
		heroi._numero_flutuante("ninguém perto", Efeitos3D.OSSO)
		return false
	_alvos.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(heroi.global_position) < b.global_position.distance_squared_to(heroi.global_position))
	_alvos = _alvos.slice(0, 5)
	for alvo in _alvos:
		_chamar(alvo, &"prender", [SUPREMA_GOLPES * SUPREMA_INTERVALO + 0.6])
	_suprema = true
	_golpes = SUPREMA_GOLPES
	_timer_proximo = 0.08
	heroi.invulneravel = true
	heroi.set_collision_mask_value(3, false)
	heroi._virar_sombra(heroi.olhar, false)
	heroi.escondido = true
	return true


## O herói fica parado, desfeito em sombra (a câmera não pula), e os cortes
## aparecem em cada alvo: um X de riscos e um sopro de sombra de onde ele "veio".
func _continuar_suprema(delta: float) -> void:
	heroi.velocity = Vector3.ZERO
	_timer_proximo -= delta
	if _timer_proximo > 0.0:
		return
	_alvos = _alvos.filter(func(a: Node3D) -> bool:
		return is_instance_valid(a) and a.is_inside_tree() and int(a.get(&"vida")) > 0)
	if _golpes <= 0 or _alvos.is_empty():
		_acabar_suprema()
		return
	_timer_proximo = SUPREMA_INTERVALO
	var alvo: Node3D = _alvos[(SUPREMA_GOLPES - _golpes) % _alvos.size()]
	_golpes -= 1
	var a := randf() * TAU
	var lado := Vector3(cos(a), 0, sin(a))
	var corpo := alvo.global_position + Vector3.UP * 1.0
	var cruz := lado.cross(Vector3.UP)
	_risco_no_ar(corpo - lado * 0.9 + Vector3.UP * 0.5, corpo + lado * 0.9 - Vector3.UP * 0.5)
	_risco_no_ar(corpo - cruz * 0.7 - Vector3.UP * 0.4, corpo + cruz * 0.7 + Vector3.UP * 0.4)
	FumacaToon.nuvem(heroi.get_parent(), corpo + lado * 1.2, Heroi.COR_SOMBRA, 0.9, 0.3, -lado * 0.6)
	_bater(alvo, 2, &"suprema", "Mil cortes")
	# Onde o herói está, a sombra segue fervendo.
	FumacaToon.nuvem(heroi, Vector3(randf_range(-0.2, 0.2), randf_range(0.5, 1.3), randf_range(-0.2, 0.2)),
		Heroi.COR_SOMBRA, randf_range(1.0, 1.3), SUPREMA_INTERVALO * 2.0, Vector3.UP * 0.2, FumacaToon.BORDA_SOMBRA, 0.0, true)


func _acabar_suprema() -> void:
	_suprema = false
	heroi.velocity = Vector3.ZERO
	heroi.set_collision_mask_value(3, true)
	if heroi._timer_dano <= 0.0:
		heroi.invulneravel = false
	heroi.escondido = heroi.estatua() or sumido()
	heroi._voltar_da_sombra()
	Efeitos3D.anel(heroi.get_parent(), heroi.global_position + Vector3.UP * 0.1, Efeitos3D.OSSO, 3.0, Vector3.UP, 0.35)


# ---------- Adagas ----------

func _adagas_q() -> bool:
	var alvo := _alvo(10.0)
	if alvo == null:
		heroi._numero_flutuante("sem alvo", Efeitos3D.OSSO)
		return false
	var de := heroi.global_position
	var atras := -alvo.global_basis.z
	if alvo.get(&"olhar") is Vector3:
		atras = -(alvo.get(&"olhar") as Vector3)
	atras.y = 0.0
	atras = atras.normalized() if atras.length() > 0.1 else _rumo_ao(alvo)
	var ponto := alvo.global_position + atras * 1.3
	ponto.y = de.y
	FumacaToon.sopro(heroi.get_parent(), de + Vector3.UP * 0.5, Heroi.COR_SOMBRA, 5, 0.8, 0.4)
	heroi.teleportar(ponto)
	heroi.virar_para(alvo.global_position - ponto)
	FumacaToon.sopro(heroi.get_parent(), ponto + Vector3.UP * 0.5, Heroi.COR_SOMBRA, 5, 0.8, 0.4)
	heroi.bonus_proximo_golpe = maxi(heroi.bonus_proximo_golpe, 2)
	return true


func _adagas_e() -> bool:
	var alvo := _alvo(12.0)
	if alvo == null:
		heroi._numero_flutuante("sem alvo", Efeitos3D.OSSO)
		return false
	_marcado = alvo
	_timer_marca = 6.0
	_tiro(heroi.ponto_da_mao(), alvo.global_position + Vector3.UP - heroi.ponto_da_mao(), func(_a: Node3D) -> void:
		Efeitos3D.anel(heroi.get_parent(), alvo.global_position + Vector3.UP * 2.2, Efeitos3D.OURO, 0.4, Vector3.UP, 0.4),
		alvo)
	return true


func _adagas_x() -> bool:
	_timer_sumido = 6.0
	for alvo in _atingiveis():
		_chamar(alvo, &"esquecer", [1.0])
	for i in 8:
		var lado := Vector3(randf_range(-0.7, 0.7), randf_range(0.2, 1.6), randf_range(-0.7, 0.7))
		FumacaToon.nuvem(heroi.get_parent(), heroi.global_position + lado, Heroi.COR_SOMBRA,
			randf_range(0.7, 1.1), randf_range(0.35, 0.5), lado * 0.8)
	_vestir_sombra()
	return true


## Adagas C: a adaga vai no alvo e quica para o mais perto que ainda não levou.
func _adagas_c() -> bool:
	var alvo := _alvo(10.0)
	if alvo == null:
		heroi._numero_flutuante("sem alvo", Efeitos3D.OSSO)
		return false
	heroi.virar_para(_rumo_ao(alvo))
	heroi._tocar(&"golpe_1", 0.25)
	var ja: Array[Node3D] = []
	_quicar(heroi.global_position + Vector3.UP * 1.3, alvo, 3, ja)
	return true


func _quicar(de: Vector3, alvo: Node3D, restam: int, ja: Array[Node3D]) -> void:
	var t := _tiro(de, alvo.global_position + Vector3.UP * 0.9 - de, func(a: Node3D) -> void:
		ja.append(a)
		_bater(a, 1, &"habilidade", "Lâmina que quica")
		if restam <= 1 or not is_instance_valid(a):
			return
		var proximo: Node3D = null
		var perto := 6.0
		for outro in _em_volta(a.global_position, 6.0):
			var d := outro.global_position.distance_to(a.global_position)
			if outro not in ja and d < perto:
				perto = d
				proximo = outro
		if proximo:
			_quicar(a.global_position + Vector3.UP * 0.9, proximo, restam - 1, ja), alvo)
	t._acertados.assign(ja)
	t.velocidade = 24.0
	t.alcance = 14.0


# ---------- Machado ----------

func _machado_q() -> bool:
	heroi._tocar(&"golpe_3", 0.35)
	var ponto := heroi.global_position + heroi.olhar * 2.0
	_mover(Vector3.ZERO, 0.3, 0.0, Callable())
	_sequencia([0.12], func(_i: int) -> void:
		_rachar(ponto, 2.8, 2, "Golpe no chão", 8.0)
		for alvo in _no_cone(4.5, 80.0):
			if alvo.global_position.distance_to(ponto) > 2.8:
				_bater(alvo, 1, &"habilidade", "Golpe no chão"))
	return true


## Machado C: um instante para armar (o anel no chão avisa) e gira.
## Quem está na ponta (longe) leva 2 e cura o herói; quem está no meio leva 1.
func _machado_c() -> bool:
	heroi._tocar(&"golpe_3", 0.5)
	Efeitos3D.anel(heroi.get_parent(), heroi.global_position + Vector3.UP * 0.05, Efeitos3D.OSSO, 3.2, Vector3.UP, 0.3)
	_sequencia([0.3], func(_i: int) -> void:
		var centro := heroi.global_position
		heroi._onda_no_chao(3.2, centro)
		var na_ponta := 0
		for alvo in _em_volta(centro, 3.2):
			var d := Vector2(alvo.global_position.x - centro.x, alvo.global_position.z - centro.z).length()
			if d > 1.6:
				na_ponta += 1
				_bater(alvo, 2, &"habilidade", "Giro · na ponta")
			else:
				_bater(alvo, 1, &"habilidade", "Giro")
		if na_ponta > 0:
			heroi.curar(1))
	return true


func _machado_e() -> bool:
	_timer_furia = 5.0
	heroi._numero_flutuante("FÚRIA", Color(0.75, 0.32, 0.28))
	Efeitos3D.anel(heroi.get_parent(), heroi.global_position + Vector3.UP * 0.1, Color(0.75, 0.32, 0.28), 1.6, Vector3.UP, 0.4)
	# Fumaça negra sai do corpo enquanto dura.
	var momentos: Array = []
	for i in 10:
		momentos.append(i * 0.5)
	_sequencia(momentos, func(_i: int) -> void:
		if em_furia():
			FumacaToon.sopro(heroi.get_parent(), heroi.global_position + Vector3.UP * 0.8, Heroi.COR_SOMBRA, 2, 0.5, 0.5))
	return true


func _machado_x() -> bool:
	var de := heroi.global_position
	var rumo := _rumo_ao(_alvo(12.0))
	heroi.virar_para(rumo)
	heroi._tocar(&"golpe_3", 0.4)
	var momentos: Array = []
	for i in 10:
		momentos.append(0.1 + i * 0.05)
	var ja: Array[Node3D] = []
	_sequencia(momentos, func(i: int) -> void:
		var ponto := de + rumo * (1.5 + i * 1.15)
		heroi._onda_no_chao(1.6, ponto)
		FumacaToon.sopro(heroi.get_parent(), ponto, Color(0.3, 0.29, 0.28), 2, 1.2, 0.4, FumacaToon.BORDA_POEIRA, 0.7)
		for alvo in _em_volta(ponto, 1.8):
			if alvo in ja:
				continue
			ja.append(alvo)
			_bater(alvo, 4, &"suprema", "Racha o chão")
			_chamar(alvo, &"lancar", [10.0]))
	return true


# ---------- Lança ----------

## Lança C: fura reto até 6 m, atravessando.
func _lanca_c() -> bool:
	var rumo := _rumo_ao(_alvo(6.5))
	heroi.virar_para(rumo)
	heroi._tocar(&"golpe_1", 0.25)
	var de := heroi.global_position
	var ate := de + rumo * 6.0
	_risco_no_ar(de + rumo * 0.6 + Vector3.UP * 1.1, ate + Vector3.UP * 1.1)
	for alvo in _atingiveis():
		if _distancia_ao_trecho(alvo.global_position, de, ate) <= 1.0:
			_bater(alvo, 2, &"habilidade", "Estocada")
			_chamar(alvo, &"empurrar", [rumo * 6.0])
	return true


func _lanca_q() -> bool:
	var rumo := _rumo_ao(_alvo(8.0))
	heroi.virar_para(rumo)
	heroi._tocar(&"pulo_subindo", 0.3)
	_mover(rumo * 6.0 + Vector3.UP * 17.0, 2.0, 0.0, Callable(), true, true, func() -> void:
		heroi._tocar(&"golpe_ar", 0.3)
		heroi._onda_no_chao(3.0)
		for alvo in _em_volta(heroi.global_position, 3.0):
			_bater(alvo, 2, &"habilidade", "Salto com a lança")
			_chamar(alvo, &"derrubar", [])
			_chamar(alvo, &"prender", [0.6]))
	return true


func _lanca_e() -> bool:
	var alvo := _alvo(10.0)
	if alvo == null:
		heroi._numero_flutuante("sem alvo", Efeitos3D.OSSO)
		return false
	heroi.virar_para(_rumo_ao(alvo))
	heroi._tocar(&"golpe_1", 0.3)
	Efeitos3D.corrente(heroi.get_parent(), heroi.ponto_da_mao(), alvo, 0.3)
	_bater(alvo, 1, &"habilidade", "Puxão")
	var para := heroi.global_position + heroi.olhar * 2.0 - alvo.global_position
	para.y = 0.0
	_chamar(alvo, &"empurrar", [para.normalized() * sqrt(60.0 * maxf(para.length(), 0.1))])
	_chamar(alvo, &"desacelerar", [1.5, 0.4])
	return true


func _lanca_x() -> bool:
	var alvo := _alvo(14.0)
	var centro := alvo.global_position if alvo else heroi.global_position + heroi.olhar * 6.0
	var momentos: Array = []
	for i in 12:
		momentos.append(i * 0.1)
	_sequencia(momentos, func(i: int) -> void:
		var a := randf() * TAU
		var r := 0.0 if i % 4 == 0 else sqrt(randf()) * 3.5
		var c := alvo.global_position if is_instance_valid(alvo) and i % 4 == 0 else centro
		_cair_do_alto(c + Vector3(cos(a) * r, 0, sin(a) * r), 1.4, 2, "Chuva de lanças"))
	return true


# ---------- Arco ----------

## Arco C: sete flechas em leque; cada inimigo leva uma só e fica lento.
func _arco_c() -> bool:
	var rumo := _rumo_ao(_alvo(14.0))
	heroi.virar_para(rumo)
	heroi._tocar(&"tiro", 0.3)
	var origem := heroi.global_position + Vector3.UP * 1.3
	var ja := {}
	for i in 7:
		var r := rumo.rotated(Vector3.UP, deg_to_rad(-27.0 + 9.0 * i))
		var t := _tiro(origem, r, func(a: Node3D) -> void:
			if ja.has(a):
				return
			ja[a] = true
			_bater(a, 1, &"habilidade", "Leque")
			_chamar(a, &"desacelerar", [1.5, 0.5]))
		t.alcance = 14.0
	return true


func _arco_q() -> bool:
	var alvo := _alvo(18.0)
	var rumo := _rumo_ao(alvo)
	heroi.virar_para(rumo)
	heroi._tocar(&"tiro", 0.3)
	var origem := heroi.global_position + Vector3.UP * 1.4
	var mira := (alvo.global_position + Vector3.UP) if alvo else origem + rumo * 15.0
	_tiro(origem, mira - origem, func(a: Node3D) -> void:
		_bater(a, 2, &"habilidade", "Recuo")
		_chamar(a, &"empurrar", [rumo * 8.0]))
	FumacaToon.sopro(heroi.get_parent(), heroi.global_position, Color(0.3, 0.29, 0.28), 3, 0.8, 0.3, FumacaToon.BORDA_POEIRA, 0.5)
	_mover(-rumo * 11.0 + Vector3.UP * 7.0, 2.0, 0.0, Callable(), true, true)
	return true


func _arco_e() -> bool:
	var alvo := _alvo(25.0)
	if alvo == null:
		heroi._numero_flutuante("sem alvo", Efeitos3D.OSSO)
		return false
	heroi.virar_para(_rumo_ao(alvo))
	heroi._tocar(&"tiro", 0.3)
	var origem := heroi.global_position + Vector3.UP * 1.4
	var t := _tiro(origem, (heroi.olhar + Vector3.UP * 0.6), func(a: Node3D) -> void:
		_bater(a, 2, &"habilidade", "Flecha marcada")
		_marcado = a
		_timer_marca = 6.0, alvo)
	t.cor = Efeitos3D.OURO
	t.velocidade = 20.0
	t.alcance = 40.0
	return true


## Arco X: por 8 s as flechas vão o dobro de longe, mais rápido, e batem +1.
func _arco_x() -> bool:
	_timer_aguia = 8.0
	if is_instance_valid(_luz_aguia):
		_luz_aguia.queue_free()
	_luz_aguia = OmniLight3D.new()
	_luz_aguia.light_color = Efeitos3D.OURO
	_luz_aguia.light_energy = 1.2
	_luz_aguia.omni_range = 3.0
	_luz_aguia.position = Vector3.UP * 1.5
	heroi.add_child(_luz_aguia)
	Efeitos3D.anel(heroi.get_parent(), heroi.global_position + Vector3.UP * 0.05, Efeitos3D.OURO, 2.5, Vector3.UP, 0.4)
	Efeitos3D.estrela(heroi.get_parent(), heroi.global_position + Vector3.UP * 1.6, Efeitos3D.OURO, 1.2, 10, 0.3)
	return true


# ---------- Lanterna ----------

## Lanterna C: a corrente varre uma linha de 8 m (4 atrás, 4 na frente)
## e joga todo mundo nela para a frente, lento.
func _lanterna_c() -> bool:
	# Varre para onde o herói olha (ou para o alvo travado), nunca para trás.
	var rumo := _rumo_ao(heroi._alvo_valido(heroi.alvo_travado))
	heroi.virar_para(rumo)
	heroi._tocar(&"golpe_3", 0.35)
	var de := heroi.global_position - rumo * 4.0
	var ate := heroi.global_position + rumo * 4.0
	_risco_no_ar(de + Vector3.UP * 1.0, ate + Vector3.UP * 1.0)
	for alvo in _atingiveis():
		if _distancia_ao_trecho(alvo.global_position, de, ate) > 1.2:
			continue
		_bater(alvo, 1, &"habilidade", "Açoite")
		_chamar(alvo, &"empurrar", [rumo * 13.0])
		_chamar(alvo, &"lancar", [4.0])
		_chamar(alvo, &"desacelerar", [1.5, 0.5])
	return true


func _lanterna_q() -> bool:
	heroi._tocar(&"golpe_1", 0.3)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.93, 0.75)
	luz.light_energy = 6.0
	luz.omni_range = 9.0
	heroi.get_parent().add_child(luz)
	luz.global_position = heroi.global_position + Vector3.UP * 1.4 + heroi.olhar * 1.0
	var t := luz.create_tween()
	t.tween_property(luz, "light_energy", 0.0, 0.5)
	t.tween_callback(luz.queue_free)
	Efeitos3D.estrela(heroi.get_parent(), luz.global_position, Color(1.0, 0.93, 0.75), 1.6, 12, 0.25)
	for alvo in _no_cone(7.0, 90.0):
		_chamar(alvo, &"esquecer", [2.5])
		_chamar(alvo, &"desacelerar", [2.5, 0.5])
		_bater(alvo, 1, &"habilidade", "Luz que cega")
	return true


func _lanterna_e() -> bool:
	var ponto := heroi.global_position
	var lampiao := Node3D.new()
	heroi.get_parent().add_child(lampiao)
	lampiao.global_position = ponto
	if heroi.arma and heroi.arma.modelo:
		var m := ModeloHQ.da_arma(heroi.arma)
		m.position = Vector3.UP * 0.25
		lampiao.add_child(m)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.8, 0.45)
	luz.light_energy = 2.5
	luz.omni_range = 5.0
	luz.position = Vector3.UP * 0.6
	lampiao.add_child(luz)
	Efeitos3D.anel(heroi.get_parent(), ponto + Vector3.UP * 0.05, Efeitos3D.AMBAR, 4.0, Vector3.UP, 6.0)
	var momentos: Array = []
	for i in 12:
		momentos.append(i * 0.5)
	momentos.append(6.0)
	_sequencia(momentos, func(i: int) -> void:
		if not is_instance_valid(lampiao):
			return
		if i == 12:
			lampiao.queue_free()
			return
		luz.light_energy = 2.0 + randf()
		for alvo in _em_volta(ponto, 4.0):
			_chamar(alvo, &"desacelerar", [0.7, 0.45])
			if i % 2 == 0:
				_bater(alvo, 1, &"habilidade", "Lanterna no chão"))
	return true


func _lanterna_x() -> bool:
	var alvos := _em_volta(heroi.global_position, 11.0)
	if alvos.is_empty():
		heroi._numero_flutuante("ninguém perto", Efeitos3D.OSSO)
		return false
	heroi._tocar(&"golpe_3", 0.4)
	for alvo in alvos:
		Efeitos3D.corrente(heroi.get_parent(), heroi.ponto_da_mao(), alvo, 1.5)
		_bater(alvo, 2, &"suprema", "Corrente em todos")
		var para := heroi.global_position - alvo.global_position
		para.y = 0.0
		var dist := maxf(para.length() - 2.0, 0.0)
		_chamar(alvo, &"empurrar", [para.normalized() * sqrt(60.0 * dist)])
		_chamar(alvo, &"desacelerar", [0.5, 0.3])
		# Preso para o empurrão: prende quando chega.
		get_tree().create_timer(0.5, false).timeout.connect(func() -> void:
			if is_instance_valid(alvo) and alvo.has_method(&"prender"):
				alvo.call(&"prender", 2.0))
	return true


# ---------- Escudo ----------

func _escudo_q() -> bool:
	var rumo := _rumo_ao(_alvo(6.0))
	heroi.virar_para(rumo)
	heroi._tocar(&"golpe_1", 0.3)
	_mover(rumo * 22.0, 0.2, 1.2, func(a: Node3D) -> void:
		_bater(a, 1, &"habilidade", "Investida")
		_chamar(a, &"empurrar", [rumo * 18.0]))
	return true


## Escudo C: o próximo golpe (em até 4 s) atordoa e bate +1.
func _escudo_c() -> bool:
	_timer_golpe_forte = 4.0
	heroi._numero_flutuante("Golpe do escudo", Efeitos3D.OURO)
	Efeitos3D.anel(heroi.get_parent(), heroi.ponto_da_mao(), Efeitos3D.OURO, 0.6, heroi.olhar, 0.3)
	return true


func _escudo_e() -> bool:
	_defender(0.8, 1, 1.8, "Bloqueio")
	return true


func _escudo_x() -> bool:
	_timer_parede = 6.0
	_parede = Node3D.new()
	heroi.add_child(_parede)
	_parede.position = Vector3.UP * 1.0
	var forma := CylinderMesh.new()
	forma.top_radius = 0.3
	forma.bottom_radius = 0.3
	forma.height = 0.06
	forma.material = ModeloHQ.material(heroi.arma.cor if heroi.arma else Efeitos3D.OSSO, true, 2.0)
	for i in 6:
		var a := TAU * i / 6.0
		var disco := MeshInstance3D.new()
		disco.mesh = forma
		disco.position = Vector3(cos(a), 0, sin(a)) * 1.6
		disco.rotation = Vector3(PI / 2, -a + PI / 2, 0)
		_parede.add_child(disco)
	return true


func _continuar_parede(delta: float) -> void:
	_timer_parede -= delta
	if is_instance_valid(_parede):
		_parede.rotation.y += delta * 4.0
	for alvo in _em_volta(heroi.global_position, 2.2):
		var fora := alvo.global_position - heroi.global_position
		fora.y = 0.0
		_chamar(alvo, &"empurrar", [(fora.normalized() if fora.length() > 0.1 else heroi.olhar) * 9.0])
	if _timer_parede <= 0.0 and is_instance_valid(_parede):
		_parede.queue_free()
		_parede = null

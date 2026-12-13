class_name Habilidades
extends Node
## O kit da arma da mão, no jeito do Valorant:
## C (lançador, toda arma), Q (habilidade), E (assinatura, recarrega sozinha)
## e X (suprema, gasta a barra de Lembrança cheia).
## A Lembrança enche acertando golpes; a suprema esvazia tudo.

signal lembranca_mudou(valor: float)
signal usou(tecla: StringName, nome: String)

const LEMBRANCA_MAX := 100.0
const LANCADOR := {"nome": "Lançador", "jeito": "joga o inimigo para cima (e você sobe junto)"}
const KITS := {
	&"espada": {
		&"c": LANCADOR,
		&"q": {"nome": "Corte em linha", "jeito": "avança 5 m cortando tudo no caminho", "recarga": 6.0},
		&"e": {"nome": "Aparar", "jeito": "segura o próximo golpe e devolve mais forte", "recarga": 8.0},
		&"x": {"nome": "Mil cortes", "jeito": "vira sombra e corta todos em volta"},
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
var _recargas := {&"q": 0.0, &"e": 0.0}
var _total := {&"q": 1.0, &"e": 1.0}

var _timer_corte := 0.0
var _corte_de := Vector3.ZERO
var _corte_rumo := Vector3.ZERO
var _cortados: Array[Node3D] = []

var _timer_aparar := 0.0

var _suprema := false
var _alvos: Array[Node3D] = []
var _golpes := 0
var _timer_proximo := 0.0
var _ultimo_ponto := Vector3.ZERO


func _ready() -> void:
	heroi = get_parent() as Heroi
	heroi.golpe_acertou.connect(_ao_acertar)


# ---------- Consultas (HUD e testes) ----------

func kit() -> Dictionary:
	var a := heroi.arma
	return KITS.get(a.id, KIT_PADRAO) if a else KIT_PADRAO


func info(tecla: StringName) -> Dictionary:
	return kit().get(tecla, {})


## Quanto falta da recarga, de 0 (pronta) a 1.
func recarga(tecla: StringName) -> float:
	if tecla == &"x":
		return 1.0 - lembranca / LEMBRANCA_MAX
	return clampf(_recargas.get(tecla, 0.0) / _total.get(tecla, 1.0), 0.0, 1.0)


func segundos(tecla: StringName) -> float:
	return maxf(_recargas.get(tecla, 0.0), 0.0)


func pronta(tecla: StringName) -> bool:
	if info(tecla).is_empty():
		return false
	if tecla == &"x":
		return lembranca >= LEMBRANCA_MAX
	return _recargas.get(tecla, 0.0) <= 0.0


func ganhar(valor: float) -> void:
	lembranca = clampf(lembranca + valor, 0.0, LEMBRANCA_MAX)
	lembranca_mudou.emit(lembranca)


## Durante o corte, o aparar e a suprema, quem move o corpo são as habilidades.
func controla_corpo() -> bool:
	return _timer_corte > 0.0 or _timer_aparar > 0.0 or _suprema


func aparando() -> bool:
	return _timer_aparar > 0.0


func em_suprema() -> bool:
	return _suprema


# ---------- Entrada ----------

func _physics_process(delta: float) -> void:
	for t in _recargas:
		_recargas[t] = _recargas[t] - delta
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
	var feito := false
	match [heroi.arma.id if heroi.arma else &"", tecla]:
		[&"espada", &"q"]:
			feito = _corte_em_linha()
		[&"espada", &"e"]:
			feito = _aparar()
		[&"espada", &"x"]:
			feito = _mil_cortes()
	if feito:
		var t: float = info(tecla).get("recarga", 0.0)
		if t > 0.0:
			_recargas[tecla] = t
			_total[tecla] = t
		usou.emit(tecla, info(tecla).get("nome", ""))
	return feito


## Chamado pelo herói no lugar do andar, enquanto controla_corpo().
func mover(delta: float) -> void:
	if _suprema:
		_continuar_suprema(delta)
	elif _timer_corte > 0.0:
		_continuar_corte(delta)
	elif _timer_aparar > 0.0:
		_timer_aparar -= delta
		heroi.velocity = Vector3(0, minf(heroi.velocity.y, 0.0) * 0.5, 0)


func _ao_acertar(_nome: String, tipo: StringName) -> void:
	match tipo:
		&"suprema":
			pass
		&"aparar":
			ganhar(15.0)
		_:
			ganhar(5.0)


# ---------- Espada · Q · Corte em linha ----------

func _corte_em_linha() -> bool:
	var rumo := heroi.olhar
	var alvo := heroi._alvo_valido(heroi.alvo_travado)
	if alvo == null:
		alvo = heroi._melhor_alvo(heroi.olhar, CORTE_DISTANCIA + 1.0, 50.0)
	if alvo:
		rumo = alvo.global_position - heroi.global_position
		rumo.y = 0.0
		rumo = rumo.normalized() if rumo.length() > 0.1 else heroi.olhar
	heroi._parar_golpe()
	heroi.virar_para(rumo)
	_corte_de = heroi.global_position
	_corte_rumo = rumo
	_cortados.clear()
	_timer_corte = CORTE_TEMPO
	heroi.invulneravel = true
	heroi.set_collision_mask_value(3, false)
	heroi._tocar(&"golpe_3", CORTE_TEMPO + 0.2)
	FumacaToon.sopro(heroi.get_parent(), heroi.global_position + Vector3.UP * 0.2, Heroi.COR_SOMBRA, 4, 0.8, 0.35)
	return true


func _continuar_corte(delta: float) -> void:
	_timer_corte -= delta
	heroi.velocity = _corte_rumo * (CORTE_DISTANCIA / CORTE_TEMPO)
	var aqui := heroi.global_position
	for no in heroi.get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or alvo in _cortados or not alvo.is_inside_tree():
			continue
		if _distancia_ao_trecho(alvo.global_position, _corte_de, aqui + _corte_rumo * 0.8) <= 1.3:
			_cortados.append(alvo)
			_bater(alvo, CORTE_DANO, &"corte", "Corte em linha")
	if _timer_corte <= 0.0:
		heroi.velocity = _corte_rumo * 2.0
		heroi.set_collision_mask_value(3, true)
		if heroi._timer_dano <= 0.0:
			heroi.invulneravel = false
		_risco_no_ar(_corte_de + _corte_rumo * 1.2 + Vector3.UP * 1.0, heroi.global_position + Vector3.UP * 1.0)


static func _distancia_ao_trecho(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := Vector3(b.x - a.x, 0, b.z - a.z)
	var ap := Vector3(p.x - a.x, 0, p.z - a.z)
	var t := clampf(ap.dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (ap - ab * t).length()


# ---------- Espada · E · Aparar ----------

func _aparar() -> bool:
	heroi._parar_golpe()
	_timer_aparar = APARAR_TEMPO
	heroi._tocar(&"golpe_1", APARAR_TEMPO)
	Efeitos3D.anel(heroi.get_parent(), heroi.global_position + Vector3.UP * 1.1 + heroi.olhar * 0.6,
		Efeitos3D.OSSO, 0.7, heroi.olhar, APARAR_TEMPO)
	return true


## O herói chama isto ao levar um golpe. Aparando: não toma dano e devolve.
func aparar_golpe(origem: Vector3) -> bool:
	if _timer_aparar <= 0.0:
		return false
	_timer_aparar = 0.0
	var quem: Node3D = null
	var perto := 3.5
	for no in heroi.get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo == null or not alvo.is_inside_tree():
			continue
		var d := alvo.global_position.distance_to(origem)
		if d < perto:
			perto = d
			quem = alvo
	heroi._numero_flutuante("Aparou!", Efeitos3D.OURO)
	Efeitos3D.estrela(heroi.get_parent(), heroi.ponto_da_mao(), Efeitos3D.OURO, 0.9, 10, 0.2)
	# Acertou o aparar: a assinatura volta mais rápido.
	_recargas[&"e"] = 2.0
	_total[&"e"] = 2.0
	if quem:
		var lado := quem.global_position - heroi.global_position
		heroi.virar_para(lado)
		_bater(quem, APARAR_DANO, &"aparar", "Aparar")
		if is_instance_valid(quem) and quem.has_method(&"prender"):
			quem.call(&"prender", 1.2)
	heroi._pausar_no_impacto()
	return true


# ---------- Espada · X · Mil cortes ----------

func _mil_cortes() -> bool:
	_alvos.clear()
	for no in heroi.get_tree().get_nodes_in_group(&"atingivel"):
		var alvo := no as Node3D
		if alvo and alvo.is_inside_tree() and alvo.global_position.distance_to(heroi.global_position) <= SUPREMA_RAIO:
			_alvos.append(alvo)
	if _alvos.is_empty():
		heroi._numero_flutuante("ninguém perto", Efeitos3D.OSSO)
		return false
	_alvos.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(heroi.global_position) < b.global_position.distance_squared_to(heroi.global_position))
	_alvos = _alvos.slice(0, 5)
	for alvo in _alvos:
		if alvo.has_method(&"prender"):
			alvo.call(&"prender", SUPREMA_GOLPES * SUPREMA_INTERVALO + 0.6)
	lembranca = 0.0
	lembranca_mudou.emit(lembranca)
	_suprema = true
	_golpes = SUPREMA_GOLPES
	_timer_proximo = 0.08
	_ultimo_ponto = heroi.global_position
	heroi._parar_golpe()
	heroi.invulneravel = true
	heroi.set_collision_mask_value(3, false)
	heroi._virar_sombra(heroi.olhar)
	heroi._numero_flutuante("MIL CORTES", Efeitos3D.OURO)
	return true


func _continuar_suprema(delta: float) -> void:
	heroi.velocity = Vector3.ZERO
	heroi._rastro_de_sombra()
	_timer_proximo -= delta
	if _timer_proximo > 0.0:
		return
	_alvos = _alvos.filter(func(a: Node3D) -> bool: return is_instance_valid(a) and a.is_inside_tree())
	if _golpes <= 0 or _alvos.is_empty():
		_acabar_suprema()
		return
	_timer_proximo = SUPREMA_INTERVALO
	var alvo: Node3D = _alvos[(SUPREMA_GOLPES - _golpes) % _alvos.size()]
	_golpes -= 1
	# Aparece de um lado diferente do alvo a cada corte.
	var a := randf() * TAU
	var ponto := alvo.global_position + Vector3(cos(a), 0, sin(a)) * 1.5
	ponto.y = heroi.global_position.y
	heroi.global_position = ponto
	heroi.virar_para(alvo.global_position - ponto)
	_risco_no_ar(_ultimo_ponto + Vector3.UP * 1.0, ponto + Vector3.UP * 1.0)
	_ultimo_ponto = ponto
	_bater(alvo, 2, &"suprema", "Mil cortes")


func _acabar_suprema() -> void:
	_suprema = false
	heroi.velocity = Vector3.ZERO
	heroi.set_collision_mask_value(3, true)
	if heroi._timer_dano <= 0.0:
		heroi.invulneravel = false
	heroi._voltar_da_sombra()
	Efeitos3D.anel(heroi.get_parent(), heroi.global_position + Vector3.UP * 0.1, Efeitos3D.OSSO, 3.0, Vector3.UP, 0.35)


# ---------- Comum ----------

func _bater(alvo: Node3D, dano: int, tipo: StringName, nome: String) -> void:
	if not is_instance_valid(alvo):
		return
	var no_corpo := alvo.global_position + Vector3.UP
	heroi._entregar(alvo, dano, tipo)
	Efeitos3D.golpe(heroi.get_parent(), no_corpo, heroi.olhar, heroi.arma.cor if heroi.arma else Efeitos3D.OSSO, true)
	if is_instance_valid(alvo):
		heroi._numero_de_dano(alvo, dano)
	heroi.acertou.emit(alvo)
	heroi.golpe_acertou.emit(nome, tipo)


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

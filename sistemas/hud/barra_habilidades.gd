class_name BarraHabilidades
extends HBoxContainer
## A barra de habilidades no pé da tela, no jeito do Valorant:
## C, Q, E e X da arma da mão, e a magia (F) separada.
## Cada caixa mostra a tecla, o nome e a recarga (escurece e conta os segundos).
## A X enche com a Lembrança e fica dourada quando está cheia.

const OURO := Color(0.88, 0.69, 0.29)
const OSSO := Color(0.93, 0.91, 0.87)
const CINZA := Color(0.55, 0.54, 0.52)
const TECLAS := [[&"c", "C"], [&"q", "Q"], [&"e", "E"], [&"x", "X"]]

var heroi: Heroi
var _caixas := {}
var _divisa: ColorRect


func _init(h: Heroi) -> void:
	heroi = h
	add_theme_constant_override(&"separation", 10)
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for par in TECLAS:
		_caixas[par[0]] = _caixa(par[1], par[0] == &"x")
	_divisa = ColorRect.new()
	_divisa.color = Color(OSSO, 0.25)
	_divisa.custom_minimum_size = Vector2(2, 60)
	_divisa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_divisa)
	_caixas[&"f"] = _caixa("F", false)


func _caixa(tecla: String, grande: bool) -> Dictionary:
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override(&"separation", 2)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.custom_minimum_size.x = 84
	add_child(coluna)
	var rotulo_tecla := _rotulo(tecla, 17, OURO if grande else OSSO)
	coluna.add_child(rotulo_tecla)
	var lado := 70.0 if grande else 60.0
	var fundo := Panel.new()
	fundo.custom_minimum_size = Vector2(lado, lado)
	fundo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.04, 0.04, 0.05, 0.8)
	estilo.border_color = CINZA
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(int(lado / 2.0) if grande else 6)
	fundo.add_theme_stylebox_override(&"panel", estilo)
	fundo.clip_contents = true
	coluna.add_child(fundo)
	# O ícone (A14, A15) fica embaixo da sombra da recarga.
	var icone := TextureRect.new()
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.position = Vector2(lado * 0.08, lado * 0.08)
	icone.size = Vector2(lado * 0.84, lado * 0.84)
	icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.add_child(icone)
	var enche := ColorRect.new()
	enche.color = Color(OURO, 0.35) if grande else Color(0, 0, 0, 0.65)
	enche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.add_child(enche)
	var sigla := _rotulo("", 24, OSSO)
	sigla.size = Vector2(lado, lado)
	sigla.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fundo.add_child(sigla)
	var nome := _rotulo("", 12, Color(0.8, 0.79, 0.76))
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.custom_minimum_size = Vector2(84, 0)
	coluna.add_child(nome)
	return {"fundo": fundo, "estilo": estilo, "enche": enche, "sigla": sigla, "nome": nome, "lado": lado,
		"grande": grande, "icone": icone}


func _rotulo(texto: String, fonte: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", fonte)
	l.add_theme_color_override(&"font_color", cor)
	l.add_theme_color_override(&"font_outline_color", Color(0.02, 0.02, 0.03))
	l.add_theme_constant_override(&"outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


const PASTA_ICONES := "res://visual/icones/habilidades/"
## Nomes que não batem com o arquivo do ícone.
const ICONE_DE := {"Bloqueio perfeito": "bloqueio"}
static var _icones := {}


## O ícone desenhado da habilidade (A14, A15), ou null se ainda não tiver.
static func icone_de(nome: String) -> Texture2D:
	if nome == "":
		return null
	if not _icones.has(nome):
		var arquivo: String = ICONE_DE.get(nome, nome.to_lower().strip_edges().replace(" ", "_") \
			.replace("ç", "c").replace("ã", "a").replace("á", "a").replace("â", "a").replace("ú", "u") \
			.replace("é", "e").replace("ê", "e").replace("í", "i").replace("ó", "o").replace("õ", "o"))
		var caminho := PASTA_ICONES + "icone_" + arquivo + ".png"
		_icones[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _icones[nome]


## Iniciais da habilidade, no lugar do ícone (quando ainda não tem ícone).
static func iniciais(nome: String) -> String:
	var partes := nome.split(" ", false)
	var letras := ""
	for p in partes:
		if p.length() > 2:
			letras += p[0].to_upper()
	return letras.left(2) if letras != "" else nome.left(2).to_upper()


func _process(_delta: float) -> void:
	if heroi == null or heroi.habilidades == null:
		return
	var h := heroi.habilidades
	for tecla in [&"c", &"q", &"e", &"x"]:
		var c: Dictionary = _caixas[tecla]
		var dados := h.info(tecla)
		var tem := not dados.is_empty()
		var falta := h.recarga(tecla) if tem else 1.0
		_pintar(c, dados.get("nome", "—"), tem, falta, h.segundos(tecla), tecla == &"x")
		var durando := h.durando(tecla)
		if durando > 0.0:
			# Efeito ligado (fúria, olho de águia, sumido...): borda de ouro e os segundos que faltam.
			(c["estilo"] as StyleBoxFlat).border_color = OURO
			(c["sigla"] as Label).text = str(ceili(durando))
			(c["sigla"] as Label).add_theme_color_override(&"font_color", OURO)
	var m := heroi.magia
	# Sem magia, a caixa F nem aparece: a barra fica só com a arma.
	(_caixas[&"f"]["fundo"] as Control).get_parent().visible = m != null
	_divisa.visible = m != null
	_pintar(_caixas[&"f"], m.nome if m else "sem magia", m != null, heroi.recarga_da_magia() if m else 1.0,
		heroi.recarga_da_magia() * (m.recarga * heroi.mult_recarga_magia) if m else 0.0, false)


func _pintar(c: Dictionary, nome: String, tem: bool, falta: float, segundos: float, suprema: bool) -> void:
	var lado: float = c["lado"]
	(c["nome"] as Label).text = nome
	var sigla := c["sigla"] as Label
	var enche := c["enche"] as ColorRect
	var estilo := c["estilo"] as StyleBoxFlat
	var icone := c["icone"] as TextureRect
	var desenho := icone_de(nome) if tem else null
	icone.texture = desenho
	if not tem:
		sigla.text = ""
		enche.size = Vector2.ZERO
		estilo.border_color = Color(CINZA, 0.4)
		(c["fundo"] as Panel).modulate.a = 0.5
		return
	(c["fundo"] as Panel).modulate.a = 1.0
	if suprema:
		# A X enche de baixo para cima com a Lembrança.
		var cheio := 1.0 - falta
		enche.position = Vector2(0, lado * (1.0 - cheio))
		enche.size = Vector2(lado, lado * cheio)
		sigla.text = ("" if desenho else iniciais(nome)) if cheio >= 1.0 else "%d%%" % roundi(cheio * 100.0)
		icone.modulate = Color(1.0, 0.86, 0.55) if cheio >= 1.0 else Color(1, 1, 1, 0.3)
		estilo.border_color = OURO if cheio >= 1.0 else CINZA
		sigla.add_theme_color_override(&"font_color", OURO if cheio >= 1.0 else OSSO)
		return
	# As outras escurecem de cima para baixo enquanto recarregam.
	enche.position = Vector2.ZERO
	enche.size = Vector2(lado, lado * falta)
	sigla.text = str(ceili(segundos)) if falta > 0.0 else ("" if desenho else iniciais(nome))
	icone.modulate = Color(1, 1, 1, 0.45) if falta > 0.0 else Color.WHITE
	sigla.add_theme_color_override(&"font_color", OSSO)
	estilo.border_color = OSSO if falta <= 0.0 else CINZA

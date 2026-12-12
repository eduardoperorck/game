class_name QuadroHQ
extends CanvasLayer
## O finalizador vira um quadro de HQ: o jogo para um instante, a cena congela
## num quadrinho torto com borda preta e a onomatopeia em cima.

signal acabou

## Quanto tempo o quadro fica na tela (em segundos reais).
const DURACAO := 1.15
## Velocidade do jogo logo depois do quadro.
const CAMERA_LENTA := 0.35

## A moldura de nanquim e o POW! das mãos vazias (pedido A6, do GPT).
const MOLDURA := preload("res://visual/efeitos/moldura_quadro.png")
const POW := preload("res://visual/efeitos/pow.png")

static var ultimo: QuadroHQ

var _painel: Control


## Para o jogo e mostra o quadro. Quem chama segue sem esperar.
## Com a imagem da onomatopeia, ela entra no lugar do texto.
static func mostrar(arvore: SceneTree, onomatopeia: String, legenda: String, desenho: Texture2D = null) -> QuadroHQ:
	if is_instance_valid(ultimo):
		ultimo.queue_free()
	var quadro := QuadroHQ.new()
	ultimo = quadro
	quadro.layer = 50
	quadro.process_mode = Node.PROCESS_MODE_ALWAYS
	var foto: Image = null
	# Sem placa de vídeo (testes, servidor) não há foto: o quadro sai só com a onomatopeia.
	if DisplayServer.get_name() != "headless":
		var textura := arvore.root.get_texture()
		if textura:
			foto = textura.get_image()
	arvore.root.add_child(quadro)
	quadro._montar(foto, onomatopeia, legenda, desenho)
	arvore.paused = true
	var timer := arvore.create_timer(DURACAO, true, false, true)
	timer.timeout.connect(quadro._fechar)
	return quadro


func _montar(foto: Image, onomatopeia: String, legenda: String, desenho: Texture2D) -> void:
	var tamanho := get_viewport().get_visible_rect().size
	var escurecer := ColorRect.new()
	escurecer.color = Color(0.05, 0.05, 0.07, 0.55)
	escurecer.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(escurecer)

	_painel = Control.new()
	_painel.size = tamanho * 0.72
	_painel.position = (tamanho - _painel.size) * 0.5
	_painel.pivot_offset = _painel.size * 0.5
	_painel.rotation = deg_to_rad(-3.0)
	add_child(_painel)

	var fundo := ColorRect.new()
	fundo.color = Color(0.79, 0.78, 0.75)
	fundo.size = _painel.size
	_painel.add_child(fundo)
	if foto and not foto.is_empty():
		foto.convert(Image.FORMAT_RGBA8)
		var imagem := TextureRect.new()
		imagem.texture = ImageTexture.create_from_image(foto)
		imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		imagem.size = _painel.size
		imagem.modulate = Color(1.15, 1.1, 1.0)
		_painel.add_child(imagem)

	# A moldura de nanquim, um pouco maior que o quadro, por cima da foto.
	var moldura := TextureRect.new()
	moldura.texture = MOLDURA
	moldura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	moldura.stretch_mode = TextureRect.STRETCH_SCALE
	moldura.position = Vector2(-14, -14)
	moldura.size = _painel.size + Vector2(28, 28)
	_painel.add_child(moldura)

	var grito: Control
	if desenho:
		var imagem_grito := TextureRect.new()
		imagem_grito.texture = desenho
		imagem_grito.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagem_grito.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		var largura := _painel.size.x * 0.5
		imagem_grito.size = Vector2(largura, largura * desenho.get_height() / desenho.get_width())
		grito = imagem_grito
	else:
		var texto := Label.new()
		texto.text = onomatopeia
		texto.add_theme_font_size_override(&"font_size", 120)
		texto.add_theme_color_override(&"font_color", Color(0.88, 0.69, 0.29))
		texto.add_theme_color_override(&"font_outline_color", Color(0.05, 0.05, 0.07))
		texto.add_theme_constant_override(&"outline_size", 28)
		texto.size = texto.get_minimum_size()
		grito = texto
	grito.position = Vector2(_painel.size.x * 0.45, 4)
	grito.rotation = deg_to_rad(-7.0)
	_painel.add_child(grito)
	grito.pivot_offset = grito.size * 0.5
	grito.scale = Vector2(0.3, 0.3)
	var batida := create_tween()
	batida.tween_interval(0.08)
	batida.tween_property(grito, "scale", Vector2(1.25, 1.25), 0.1).set_trans(Tween.TRANS_BACK)
	batida.tween_property(grito, "scale", Vector2.ONE, 0.12)

	var nome := Label.new()
	nome.text = legenda
	nome.add_theme_font_size_override(&"font_size", 26)
	nome.add_theme_color_override(&"font_color", Color(0.79, 0.78, 0.75))
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0.05, 0.05, 0.07)
	caixa.content_margin_left = 14
	caixa.content_margin_right = 14
	caixa.content_margin_top = 6
	caixa.content_margin_bottom = 6
	nome.add_theme_stylebox_override(&"normal", caixa)
	nome.position = Vector2(18, _painel.size.y - 64)
	_painel.add_child(nome)

	_painel.scale = Vector2(1.15, 1.15)
	var t := create_tween()
	t.tween_property(_painel, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)


func _fechar() -> void:
	if not is_inside_tree():
		return
	var arvore := get_tree()
	arvore.paused = false
	# Depois do quadro, um instante em câmera lenta antes de voltar ao normal.
	Engine.time_scale = CAMERA_LENTA
	arvore.create_timer(0.35, true, false, true).timeout.connect(func() -> void:
		if is_equal_approx(Engine.time_scale, CAMERA_LENTA):
			Engine.time_scale = 1.0)
	acabou.emit()
	queue_free()

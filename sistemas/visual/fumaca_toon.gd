class_name FumacaToon
## Fumaça desenhada: nuvens de dois tons com borda acesa que corroem até sumir.
## Uma textura e um material por cor de borda, divididos por todas as nuvens.

const FORMA := preload("res://visual/efeitos/fumaca_toon.png")
const SHADER := preload("res://visual/fumaca_toon.gdshader")
const BORDA_SOMBRA := Color(0.2, 0.2, 0.22)
const BORDA_POEIRA := Color(0.55, 0.52, 0.5)

static var _materiais := {}


static func material(borda: Color) -> ShaderMaterial:
	var chave := borda.to_html()
	if not _materiais.has(chave):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter(&"forma", FORMA)
		m.set_shader_parameter(&"cor_borda", borda)
		var fora := ShaderMaterial.new()
		fora.shader = SHADER
		fora.set_shader_parameter(&"forma", FORMA)
		fora.set_shader_parameter(&"cor_borda", borda)
		fora.set_shader_parameter(&"contorno", true)
		m.next_pass = fora
		_materiais[chave] = m
	return _materiais[chave]


## Uma nuvem em `pos` que cresce, anda até `pos + deriva` e corrói em `vida` segundos.
static func nuvem(onde: Node, pos: Vector3, cor: Color, tamanho: float, vida: float,
		deriva := Vector3.ZERO, borda := BORDA_SOMBRA, atraso := 0.0, local := false) -> Sprite3D:
	if onde == null or not onde.is_inside_tree():
		return null
	var s := Sprite3D.new()
	s.texture = FORMA
	s.hframes = 2
	s.vframes = 2
	s.frame = randi() % 4
	s.flip_h = randf() < 0.5
	s.pixel_size = 1.0 / 128.0
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.material_override = material(borda)
	s.modulate = Color(cor.r, cor.g, cor.b, 1.0)
	onde.add_child(s)
	var onde_fica := "position" if local else "global_position"
	s.set(onde_fica, pos)
	s.scale = Vector3.ONE * tamanho * 0.45
	var t := s.create_tween()
	if atraso > 0.0:
		s.visible = false
		t.tween_interval(atraso)
		t.tween_callback(s.show)
	t.set_parallel()
	t.tween_property(s, "scale", Vector3.ONE * tamanho, vida * 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.tween_property(s, onde_fica, pos + deriva, vida).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(s, "modulate:a", 0.0, vida).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.chain().tween_callback(s.queue_free)
	return s


## Um punhado de nuvens que se abre em volta de `pos`.
static func sopro(onde: Node, pos: Vector3, cor: Color, n: int, raio: float, vida: float,
		borda := BORDA_SOMBRA, tamanho := 0.7) -> void:
	for i in n:
		var a := randf() * TAU
		var r := randf_range(0.3, 1.0) * raio
		var fora := Vector3(cos(a), 0, sin(a))
		nuvem(onde, pos + fora * r * 0.25 + Vector3.UP * randf_range(0.0, 0.3), cor,
			tamanho * randf_range(0.7, 1.3), vida * randf_range(0.7, 1.1),
			fora * r + Vector3.UP * randf_range(0.1, 0.6), borda, randf() * 0.06)


## A Névoa negra: uma onda de fumaça que corre até a borda e um campo baixo
## que fica girando devagar até `duracao` acabar.
static func campo(onde: Node, centro: Vector3, raio: float, cor: Color, duracao: float) -> void:
	var onda := 22
	for i in onda:
		var a := TAU * i / onda + randf_range(-0.1, 0.1)
		var fora := Vector3(cos(a), 0, sin(a))
		nuvem(onde, centro + fora * 0.4 + Vector3.UP * 0.3, cor, randf_range(1.2, 1.7), 0.75,
			fora * raio + Vector3.UP * randf_range(0.0, 0.5))
	# O campo: muitas nuvens grandes e baixas que se encostam e viram um tapete só.
	var n := int(clampf(raio * raio * 0.9, 16.0, 60.0))
	for i in n:
		var a := randf() * TAU
		# O meio fica mais ralo, para o herói não sumir dentro da própria névoa.
		var r := lerpf(minf(1.8, raio * 0.4), raio * 0.92, sqrt(randf()))
		var p := centro + Vector3(cos(a) * r, randf_range(0.0, 0.25), sin(a) * r)
		# Gira um pouco em volta do centro, como um redemoinho lento.
		var a2 := a + randf_range(0.3, 0.7)
		var p2 := centro + Vector3(cos(a2) * r, p.y - centro.y + randf_range(0.0, 0.25), sin(a2) * r)
		var tom := cor.darkened(randf_range(0.35, 0.65))
		nuvem(onde, p, tom, randf_range(2.2, 3.2), duracao * randf_range(0.8, 1.05), p2 - p, BORDA_SOMBRA,
			0.1 + randf() * 0.35)

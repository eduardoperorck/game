class_name Efeitos3D
## Efeitos desenhados no código para o 3D: estrelas de impacto, anéis, faíscas,
## papéis que sobem. Cada um se anima e se apaga sozinho. São provisórios até
## os desenhos do pedido A10; a cara de cada tiro fica em saida() e impacto().

const OSSO := Color(0.95, 0.93, 0.88)
const AMBAR := Color(1.0, 0.72, 0.32)
const OURO := Color(0.88, 0.69, 0.29)
const MADEIRA := Color(0.55, 0.38, 0.24)


# ---------- A cara de cada tiro ----------

## O clarão na saída do tiro, na mão do herói.
static func saida(onde: Node, estilo: StringName, pos: Vector3, rumo: Vector3, cor: Color) -> void:
	match estilo:
		&"flecha":
			estrela(onde, pos, OSSO, 0.35, 6, 0.12)
			faiscas(onde, pos, rumo, OSSO, 5, 6.0, 0.0, 0.18)
		&"lanterna":
			estrela(onde, pos, AMBAR, 0.35, 8, 0.14)
			anel(onde, pos + rumo * 0.6, AMBAR, 0.3, rumo, 0.16)
		&"escudo":
			anel(onde, pos + rumo * 0.6, cor.lerp(OSSO, 0.5), 0.35, rumo, 0.16)
		_:
			estrela(onde, pos, cor, 0.3, 5, 0.1)


## O acerto do tiro: cada arma bate de um jeito.
static func impacto(onde: Node, estilo: StringName, pos: Vector3, rumo: Vector3, cor: Color) -> void:
	match estilo:
		&"flecha":
			estrela(onde, pos, OSSO, 0.7, 9, 0.18)
			faiscas(onde, pos, -rumo, OSSO, 8, 7.0, -9.0, 0.3)
			faiscas(onde, pos, rumo, cor, 4, 4.0, -9.0, 0.25)
		&"lanterna":
			estrela(onde, pos, AMBAR, 0.9, 10, 0.22)
			anel(onde, pos, AMBAR, 1.4, Vector3.UP, 0.35)
			papeis(onde, pos, 9)
		&"escudo":
			estrela(onde, pos, OSSO, 0.8, 7, 0.16)
			anel(onde, pos, cor.lerp(OSSO, 0.4), 1.1, rumo, 0.22)
			faiscas(onde, pos, -rumo, MADEIRA, 9, 6.0, -12.0, 0.4)
		&"raio":
			estrela(onde, pos, OURO, 0.6, 8, 0.15)
			faiscas(onde, pos, Vector3.UP, OURO, 6, 5.0, -10.0, 0.3)
		_:
			estrela(onde, pos, cor.lerp(OSSO, 0.5), 0.6, 7, 0.15)
			faiscas(onde, pos, -rumo, cor.lerp(OSSO, 0.3), 6, 6.0, -10.0, 0.28)


## Faíscas no golpe de perto, da cor da arma, saindo para o lado do golpe.
static func golpe(onde: Node, pos: Vector3, rumo: Vector3, cor: Color, forte: bool) -> void:
	faiscas(onde, pos, rumo, cor.lerp(OSSO, 0.35), 9 if forte else 5, 7.0 if forte else 5.0, -12.0, 0.3)
	if forte:
		anel(onde, pos, cor.lerp(OSSO, 0.5), 1.2, rumo, 0.2)


# ---------- Peças ----------

## Uma estrela de pontas irregulares, virada para a câmera, que cresce e some.
static func estrela(onde: Node, pos: Vector3, cor: Color, raio: float, pontas: int, duracao: float) -> MeshInstance3D:
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var giro := randf() * TAU
	for i in pontas:
		var a := giro + TAU * i / pontas
		var comprido := raio * randf_range(0.55, 1.0)
		var meia := PI / pontas * 0.55
		var base1 := Vector3(cos(a - meia), sin(a - meia), 0) * raio * 0.22
		var base2 := Vector3(cos(a + meia), sin(a + meia), 0) * raio * 0.22
		m.surface_add_vertex(Vector3.ZERO)
		m.surface_add_vertex(base1)
		m.surface_add_vertex(Vector3(cos(a), sin(a), 0) * comprido)
		m.surface_add_vertex(Vector3.ZERO)
		m.surface_add_vertex(Vector3(cos(a), sin(a), 0) * comprido)
		m.surface_add_vertex(base2)
	m.surface_end()
	var no := _peca(onde, m, cor, true)
	no.global_position = pos
	no.scale = Vector3.ONE * 0.3
	var t := no.create_tween()
	t.tween_property(no, "scale", Vector3.ONE * 1.15, duracao * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(no.material_override, "albedo_color:a", 0.0, duracao * 0.6)
	t.tween_callback(no.queue_free)
	return no


## Um anel que abre e some. Deitado no plano de `normal`.
static func anel(onde: Node, pos: Vector3, cor: Color, raio: float, normal: Vector3, duracao: float) -> MeshInstance3D:
	var toro := TorusMesh.new()
	toro.inner_radius = 0.86
	toro.outer_radius = 1.0
	toro.rings = 24
	toro.ring_segments = 4
	var no := _peca(onde, toro, cor, false)
	no.global_position = pos
	var n := normal.normalized() if normal.length() > 0.01 else Vector3.UP
	var cima := Vector3.FORWARD if absf(n.y) > 0.95 else Vector3.UP
	no.global_basis = Basis.looking_at(n, cima) * Basis(Vector3.RIGHT, PI / 2)
	no.scale = Vector3.ONE * raio * 0.2
	var t := no.create_tween().set_parallel()
	t.tween_property(no, "scale", Vector3(raio, raio * 0.5, raio), duracao).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(no.material_override, "albedo_color:a", 0.0, duracao).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(no.queue_free)
	return no


## Riscos curtos que saem voando para `rumo` (abertos em leque) e caem.
static func faiscas(onde: Node, pos: Vector3, rumo: Vector3, cor: Color, n: int, velocidade: float, gravidade: float, duracao: float) -> void:
	var base := rumo.normalized() if rumo.length() > 0.01 else Vector3.UP
	for i in n:
		var caixa := BoxMesh.new()
		caixa.size = Vector3(0.03, 0.03, randf_range(0.14, 0.3))
		var no := _peca(onde, caixa, cor, false)
		var aleatorio := Vector3(randf_range(-1, 1), randf_range(-0.4, 1), randf_range(-1, 1))
		var v := (base + aleatorio * 0.75).normalized() * velocidade * randf_range(0.6, 1.2)
		var g := Vector3(0, gravidade, 0)
		var inicio := pos
		var vida := duracao * randf_range(0.7, 1.2)
		no.global_position = inicio
		var mexer := func(t: float) -> void:
			if not is_instance_valid(no):
				return
			var agora := inicio + v * t + g * (0.5 * t * t)
			var vel := v + g * t
			if vel.length() > 0.01:
				var cima := Vector3.UP if absf(vel.normalized().y) < 0.97 else Vector3.RIGHT
				no.look_at_from_position(agora, agora + vel, cima)
			else:
				no.global_position = agora
		mexer.call(0.0)
		var tw := no.create_tween().set_parallel()
		tw.tween_method(mexer, 0.0, vida, vida)
		tw.tween_property(no.material_override, "albedo_color:a", 0.0, vida).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(no.queue_free)


## Papéis (almas da lanterna) que sobem girando e se apagam.
static func papeis(onde: Node, pos: Vector3, n: int) -> void:
	for i in n:
		var folha := QuadMesh.new()
		folha.size = Vector2(0.16, 0.2)
		var cor := OSSO if i % 3 else AMBAR
		var no := _peca(onde, folha, cor, false)
		no.global_position = pos + Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.3), randf_range(-0.3, 0.3))
		no.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var destino := no.global_position + Vector3(randf_range(-1.2, 1.2), randf_range(1.2, 2.4), randf_range(-1.2, 1.2))
		var vida := randf_range(0.6, 1.0)
		var tw := no.create_tween().set_parallel()
		tw.tween_property(no, "global_position", destino, vida).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(no, "rotation", no.rotation + Vector3(randf_range(3, 7), randf_range(3, 7), 0), vida)
		tw.tween_property(no.material_override, "albedo_color:a", 0.0, vida).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(no.queue_free)


## Um raio quebrado de `de` até `ate`, que pisca e some.
static func raio_entre(onde: Node, de: Vector3, ate: Vector3, cor: Color = OURO) -> void:
	var m := ImmediateMesh.new()
	var pontos: Array[Vector3] = [de]
	var partes := 7
	for i in range(1, partes):
		var p := de.lerp(ate, float(i) / partes)
		pontos.append(p + Vector3(randf_range(-0.25, 0.25), randf_range(-0.25, 0.25), randf_range(-0.25, 0.25)))
	pontos.append(ate)
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var lado := (ate - de).cross(Vector3.UP).normalized() * 0.06
	if lado.length() < 0.01:
		lado = Vector3.RIGHT * 0.06
	for i in pontos.size() - 1:
		var a := pontos[i]
		var b := pontos[i + 1]
		for d in [lado, Vector3.UP * 0.06]:
			m.surface_add_vertex(a - d)
			m.surface_add_vertex(a + d)
			m.surface_add_vertex(b + d)
			m.surface_add_vertex(a - d)
			m.surface_add_vertex(b + d)
			m.surface_add_vertex(b - d)
	m.surface_end()
	var no := _peca(onde, m, cor, false)
	no.global_position = Vector3.ZERO
	var tw := no.create_tween()
	tw.tween_property(no.material_override, "albedo_color:a", 0.3, 0.05)
	tw.tween_property(no.material_override, "albedo_color:a", 1.0, 0.04)
	tw.tween_property(no.material_override, "albedo_color:a", 0.0, 0.18)
	tw.tween_callback(no.queue_free)


## Fumaça escura que se espalha no chão e some (a Névoa negra).
static func fumaca(onde: Node, pos: Vector3, cor: Color, n: int, raio: float, duracao: float) -> void:
	for i in n:
		var bola := SphereMesh.new()
		bola.radius = 0.5
		bola.height = 0.7
		bola.radial_segments = 8
		bola.rings = 4
		var no := _peca(onde, bola, Color(cor, 0.55), false)
		var a := randf() * TAU
		var r := randf_range(0.2, 1.0) * raio
		no.global_position = pos + Vector3(cos(a) * r * 0.3, 0.3, sin(a) * r * 0.3)
		no.scale = Vector3.ONE * randf_range(0.5, 0.9)
		var destino := pos + Vector3(cos(a) * r, randf_range(0.2, 0.8), sin(a) * r)
		var vida := duracao * randf_range(0.7, 1.1)
		var tw := no.create_tween().set_parallel()
		tw.tween_property(no, "global_position", destino, vida).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(no, "scale", Vector3(2.2, 1.0, 2.2) * randf_range(0.8, 1.2), vida)
		tw.tween_property(no.material_override, "albedo_color:a", 0.0, vida).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(no.queue_free)


## Uma corrente que sai do chão e prende o alvo; some depois de `duracao`.
static func corrente(onde: Node, de: Vector3, alvo: Node3D, duracao: float) -> void:
	var no := MeshInstance3D.new()
	var malha := ImmediateMesh.new()
	no.mesh = malha
	no.top_level = true
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	no.material_override = m
	onde.add_child(no)
	var desenhar := func(t: float) -> void:
		if not is_instance_valid(no):
			return
		malha.clear_surfaces()
		if not is_instance_valid(alvo) or not alvo.is_inside_tree():
			return
		var ate := alvo.global_position + Vector3.UP * 0.9
		var camera := no.get_viewport().get_camera_3d()
		var olho := camera.global_position if camera else ate + Vector3(0, 5, 5)
		# Sobe do chão nos primeiros 0,15 s; some no fim.
		var cresce := clampf(t / 0.15, 0.0, 1.0)
		var alfa := clampf((duracao - t) / 0.3, 0.0, 1.0)
		var fim := de.lerp(ate, cresce)
		var elos := clampi(int(de.distance_to(fim) / 0.16), 1, 80)
		malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in elos:
			var a := de.lerp(fim, float(i) / elos)
			var b := de.lerp(fim, float(i + 1) / elos)
			var lado := (b - a).cross(olho - a).normalized() * (0.04 if i % 2 else 0.06)
			var c := Color(0.35, 0.33, 0.4, alfa) if i % 2 else Color(0.85, 0.75, 0.55, alfa)
			for v in [a - lado, a + lado, b + lado, a - lado, b + lado, b - lado]:
				malha.surface_set_color(c)
				malha.surface_add_vertex(v)
		malha.surface_end()
	var tw := no.create_tween()
	tw.tween_method(desenhar, 0.0, duracao, duracao)
	tw.tween_callback(no.queue_free)


static func _peca(onde: Node, malha: Mesh, cor: Color, encarar: bool) -> MeshInstance3D:
	var no := MeshInstance3D.new()
	no.mesh = malha
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = cor
	if encarar:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.no_depth_test = true
	no.material_override = m
	onde.add_child(no)
	return no

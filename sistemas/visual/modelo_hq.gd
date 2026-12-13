class_name ModeloHQ
## Põe um modelo .glb da arte no estilo do jogo: cada material vira o shader de
## HQ (luz em faixas, retícula, contorno), com a cor base que veio do modelo.
##
## instanciar(): um nó pronto para pôr na cena.
## malha(): uma malha só, com tudo junto, para repetir muitas vezes com MultiMesh
## (o piso, as persianas): poucas chamadas de desenho, bom para o navegador.

const HQ := preload("res://visual/hq.gdshader")
const CONTORNO := preload("res://visual/contorno.gdshader")

static var _materiais := {}
static var _malhas := {}


## O material de HQ para uma cor. Os iguais são reaproveitados.
static func material(cor: Color, contorno: bool = true, espessura: float = 2.5) -> ShaderMaterial:
	var chave := "%s|%s|%.1f" % [cor.to_html(), contorno, espessura]
	if _materiais.has(chave):
		return _materiais[chave]
	var m := ShaderMaterial.new()
	m.shader = HQ
	m.set_shader_parameter(&"cor", cor)
	m.set_shader_parameter(&"cor_sombra", cor.darkened(0.55))
	m.set_shader_parameter(&"lembrado", 1.0)
	if contorno:
		var borda := ShaderMaterial.new()
		borda.shader = CONTORNO
		borda.set_shader_parameter(&"espessura", espessura)
		borda.set_shader_parameter(&"caixa", false)
		borda.set_shader_parameter(&"lembrado", 1.0)
		m.next_pass = borda
	_materiais[chave] = m
	return m


static func instanciar(cena: PackedScene, contorno: bool = true) -> Node3D:
	var no := cena.instantiate() as Node3D
	for malha: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		for i in malha.mesh.get_surface_count():
			malha.set_surface_override_material(i, material(_cor(malha.mesh.surface_get_material(i)), contorno))
	return no


## Um modelo com textura pintada à mão (A8 em diante): mantém a textura e a luz
## pintada, sem sombra do motor, e ganha o contorno de tinta por fora.
static func pintado(cena: PackedScene, espessura: float = 2.0) -> Node3D:
	var no := cena.instantiate() as Node3D
	for malha: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		for i in malha.mesh.get_surface_count():
			malha.set_surface_override_material(i, material_pintado(malha.mesh.surface_get_material(i), espessura))
	return no


static func material_pintado(original: Material, espessura: float = 2.0) -> Material:
	var chave := "pintado|%s|%.1f" % [original.get_instance_id() if original else 0, espessura]
	if _materiais.has(chave):
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	if original is BaseMaterial3D:
		var base := original as BaseMaterial3D
		m.albedo_texture = base.albedo_texture
		m.albedo_color = base.albedo_color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var borda := ShaderMaterial.new()
	borda.shader = CONTORNO
	borda.set_shader_parameter(&"espessura", espessura)
	borda.set_shader_parameter(&"caixa", false)
	borda.set_shader_parameter(&"lembrado", 1.0)
	m.next_pass = borda
	_materiais[chave] = m
	return m


## Todas as malhas do modelo numa só, já com os materiais de HQ.
static func malha(cena: PackedScene, contorno: bool = true) -> ArrayMesh:
	var chave := "%s|%s" % [cena.resource_path, contorno]
	if _malhas.has(chave):
		return _malhas[chave]
	var raiz := cena.instantiate() as Node3D
	var junta := ArrayMesh.new()
	for no: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		var xf := _transform_ate(no, raiz)
		for i in no.mesh.get_surface_count():
			var arrays := no.mesh.surface_get_arrays(i)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in vertices.size():
				vertices[v] = xf * vertices[v]
			arrays[Mesh.ARRAY_VERTEX] = vertices
			if arrays[Mesh.ARRAY_NORMAL] != null:
				var normais: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				for v in normais.size():
					normais[v] = (xf.basis * normais[v]).normalized()
				arrays[Mesh.ARRAY_NORMAL] = normais
			# Tangentes e outros canais não servem ao shader de HQ.
			arrays[Mesh.ARRAY_TANGENT] = null
			junta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			junta.surface_set_material(junta.get_surface_count() - 1,
				material(_cor(no.mesh.surface_get_material(i)), contorno))
	raiz.free()
	_malhas[chave] = junta
	return junta


static func _cor(original: Material) -> Color:
	if original is BaseMaterial3D:
		return (original as BaseMaterial3D).albedo_color
	return Color(0.5, 0.5, 0.5)


static func _transform_ate(no: Node3D, raiz: Node3D) -> Transform3D:
	var xf := Transform3D()
	var atual: Node = no
	while atual != raiz and atual is Node3D:
		xf = (atual as Node3D).transform * xf
		atual = atual.get_parent()
	return xf

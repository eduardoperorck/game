class_name Portal
extends Node3D
## Um portal da magia Portal: um aro em pé. O que entra num sai pelo outro,
## andando para a frente do outro: o herói, os inimigos e os tiros.

var par: Portal
var cor := Color(0.62, 0.45, 0.9)
var duracao := 8.0
## Quem acabou de passar não volta logo (id da instância -> segundos).
var _espera := {}
var _aro: MeshInstance3D
var _miolo: MeshInstance3D
var _tempo := 0.0

const RAIO := 1.1
const ALTURA := 1.15


func _ready() -> void:
	add_to_group(&"portal")
	_aro = MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = RAIO - 0.1
	toro.outer_radius = RAIO
	toro.rings = 32
	toro.ring_segments = 6
	_aro.mesh = toro
	_aro.rotation.x = PI / 2
	_aro.position.y = ALTURA
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = cor.lerp(Efeitos3D.OURO, 0.35)
	_aro.material_override = m
	add_child(_aro)
	_miolo = MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = RAIO - 0.1
	disco.bottom_radius = RAIO - 0.1
	disco.height = 0.02
	_miolo.mesh = disco
	_miolo.rotation.x = PI / 2
	_miolo.position.y = ALTURA
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(0.08, 0.05, 0.14, 0.75)
	_miolo.material_override = mm
	add_child(_miolo)
	scale = Vector3.ONE * 0.1
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Para onde se sai deste portal.
func frente() -> Vector3:
	return -global_basis.z


func fechar() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	remove_from_group(&"portal")
	Efeitos3D.estrela(get_parent(), global_position + Vector3.UP * ALTURA, cor, 1.2, 10, 0.2)
	queue_free()


func _physics_process(delta: float) -> void:
	_tempo += delta
	duracao -= delta
	_aro.rotation.y = _tempo * 2.0
	if fmod(_tempo, 0.12) < delta:
		Efeitos3D.faiscas(get_parent(), global_position + Vector3.UP * ALTURA + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0).normalized().rotated(Vector3.UP, global_rotation.y) * RAIO,
			Vector3.UP, cor.lerp(Efeitos3D.OSSO, 0.3), 1, 1.5, 0.0, 0.3)
	if duracao <= 0.0:
		fechar()
		return
	for k in _espera.keys():
		_espera[k] -= delta
		if _espera[k] <= 0.0:
			_espera.erase(k)
	if par == null or not is_instance_valid(par) or not par.is_inside_tree():
		return
	var centro := global_position + Vector3.UP * ALTURA
	for grupo in [&"heroi", &"atingivel", &"projetil"]:
		for no in get_tree().get_nodes_in_group(grupo):
			var corpo := no as Node3D
			if corpo == null or not corpo.is_inside_tree() or _espera.has(corpo.get_instance_id()):
				continue
			var meio := corpo.global_position + (Vector3.ZERO if grupo == &"projetil" else Vector3.UP * 0.9)
			var rel := meio - centro
			# Dentro do aro: perto do plano dele e dentro do círculo.
			if absf(rel.dot(frente())) < 0.45 and rel.length() < RAIO:
				_passar(corpo, grupo == &"projetil")


func _passar(corpo: Node3D, tiro: bool) -> void:
	var saida := par.frente()
	_espera[corpo.get_instance_id()] = 0.8
	par._espera[corpo.get_instance_id()] = 0.8
	Efeitos3D.anel(get_parent(), global_position + Vector3.UP * ALTURA, cor, 1.0, frente(), 0.2)
	Efeitos3D.anel(get_parent(), par.global_position + Vector3.UP * ALTURA, cor, 1.0, saida, 0.2)
	if tiro:
		corpo.global_position = par.global_position + Vector3.UP * ALTURA + saida * 0.9
		var p := corpo as Projetil
		if p:
			p.rumo = saida * p.rumo.length() if p.rumo != Vector3.ZERO else saida
		return
	corpo.global_position = par.global_position + saida * 1.4 + Vector3.UP * 0.1
	if corpo is CharacterBody3D:
		var c := corpo as CharacterBody3D
		var plano := Vector2(c.velocity.x, c.velocity.z).length()
		c.velocity.x = saida.x * plano
		c.velocity.z = saida.z * plano
	if corpo.has_method(&"virar_para"):
		corpo.call(&"virar_para", saida)

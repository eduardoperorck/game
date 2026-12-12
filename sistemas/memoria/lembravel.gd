@tool
class_name Lembravel
extends Node3D
## Uma coisa que só existe enquanto é lembrada.
##
## Ponha este script num Node3D e coloque as peças como filhos (CSGBox3D com
## colisão, MeshInstance3D, CollisionShape3D). Quando a memória com este id
## existe no registro, as peças aparecem em cor e ficam sólidas. Quando não
## existe, somem ou ficam só como rascunho a lápis, sem colisão.

## Avisa quando a coisa aparece ou some.
signal mudou(existe: bool)

## O id em dados/memorias.csv.
@export var id: StringName = &""
## Quando esquecida, aparece como rascunho fraco a lápis (sem colisão).
@export var rascunho_quando_esquecido := true
## Segundos da transição de lápis para cor.
@export_range(0.0, 3.0, 0.05) var duracao := 0.8

const PRESENCA_RASCUNHO := 0.35

var existe := false
var _materiais: Array[ShaderMaterial] = []
var _tween: Tween


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_preparar_materiais()
	Memoria.memoria_mudou.connect(_ao_mudar_memoria)
	_aplicar(Memoria.existe(id), false)


func _ao_mudar_memoria(id_mudou: StringName, _forca: int, existe_agora: bool) -> void:
	if id_mudou == id and existe_agora != existe:
		_aplicar(existe_agora, true)


func _aplicar(existe_agora: bool, animar: bool) -> void:
	existe = existe_agora
	_ligar_colisao(existe)
	var presenca := 1.0 if existe else (PRESENCA_RASCUNHO if rascunho_quando_esquecido else 0.0)
	var lembrado := 1.0 if existe else 0.0
	if _tween:
		_tween.kill()
	if presenca > 0.0:
		visible = true
	if animar and duracao > 0.0:
		_tween = create_tween().set_parallel()
		_tween.tween_method(_definir_parametro.bind(&"presenca"), _ler_parametro(&"presenca"), presenca, duracao * 0.5)
		_tween.tween_method(_definir_parametro.bind(&"lembrado"), _ler_parametro(&"lembrado"), lembrado, duracao)
		if presenca == 0.0:
			_tween.chain().tween_callback(hide)
	else:
		_definir_parametro(presenca, &"presenca")
		_definir_parametro(lembrado, &"lembrado")
		visible = presenca > 0.0
	mudou.emit(existe)


func _ligar_colisao(ligar: bool) -> void:
	for no in _descendentes(self):
		if no is CSGShape3D:
			no.use_collision = ligar
		elif no is CollisionShape3D:
			no.set_deferred(&"disabled", not ligar)


# ---------- Materiais ----------

## Cada peça ganha uma cópia do material, para a transição não afetar outras coisas.
func _preparar_materiais() -> void:
	for no in _descendentes(self):
		if no is CSGPrimitive3D and no.material is ShaderMaterial:
			no.material = _copiar(no.material)
		elif no is GeometryInstance3D and no.material_override is ShaderMaterial:
			no.material_override = _copiar(no.material_override)


func _copiar(original: ShaderMaterial) -> ShaderMaterial:
	var copia: ShaderMaterial = original.duplicate()
	_materiais.append(copia)
	var proximo := copia
	while proximo.next_pass is ShaderMaterial:
		proximo.next_pass = proximo.next_pass.duplicate()
		proximo = proximo.next_pass
		_materiais.append(proximo)
	return copia


func _definir_parametro(valor: float, nome: StringName) -> void:
	for material in _materiais:
		material.set_shader_parameter(nome, valor)


func _ler_parametro(nome: StringName) -> float:
	if _materiais.is_empty():
		return 0.0
	var valor: Variant = _materiais[0].get_shader_parameter(nome)
	return valor if valor is float else 1.0


static func _descendentes(raiz: Node) -> Array[Node]:
	var lista: Array[Node] = []
	for filho in raiz.get_children():
		lista.append(filho)
		lista.append_array(_descendentes(filho))
	return lista


func _get_configuration_warnings() -> PackedStringArray:
	if id.is_empty():
		return PackedStringArray(["Escolha o id da memória (de dados/memorias.csv)."])
	return PackedStringArray()

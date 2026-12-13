class_name Item
extends Resource
## Um item: uma lembrança que virou objeto. O herói leva três (a Bolsa).
## Os números ficam aqui; os efeitos especiais ficam na Bolsa, pelo id.

@export var id: StringName
@export var nome := ""
## O efeito, em uma linha, para o jogador.
@export_multiline var efeito := ""
@export_multiline var como_testar := ""
## De onde veio a ideia (função, não desenho).
@export var inspiracao := ""
## De quem era (a lembrança).
@export var lore := ""
@export var cor := Color(0.8, 0.8, 0.8)

@export_group("Usar")
## Tem efeito que se usa com as teclas 3, 4 e 5.
@export var ativo := false
@export var recarga := 0.0
## Usos guardados (o frasco). 0: sem cargas, só a recarga.
@export var cargas := 0

@export_group("Números")
@export var vida_extra := 0
@export var mult_velocidade := 1.0
@export var dashes_extra := 0
## Multiplica a recarga da magia (menor é melhor).
@export var mult_recarga_magia := 1.0

@export_group("Visual")
## O modelo e o ícone (pedido A11).
@export var modelo: PackedScene
@export var icone: Texture2D

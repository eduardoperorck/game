class_name Magia
extends Resource
## Uma magia: o herói leva uma por vez e usa com F. Os efeitos ficam no Heroi
## (usar_magia), escolhidos pelo id; os números ficam aqui.

@export var id: StringName
@export var nome := ""
## Segundos até poder usar de novo.
@export var recarga := 6.0
@export var dano := 2
## Até onde a magia alcança, em metros.
@export var alcance := 12.0
## Quanto dura (a sombra, a janela do rebobinar...).
@export var duracao := 3.0
@export var cor := Color(0.88, 0.69, 0.29)

@export_group("Para o jogador")
@export var jeito := ""
@export_multiline var como_testar := ""
## De onde veio a ideia (só para a equipe).
@export var inspiracao := ""

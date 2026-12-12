class_name Reliquia
extends Resource
## Uma relíquia: um objeto que guarda uma memória e muda um pouco o protagonista.
## Fica num dos espaços de relíquia. Duas do mesmo deus ativam uma sinergia.

@export var id: StringName
@export var nome := ""
@export_multiline var descricao := ""
## O deus cuja marca ela tem. Vazio: nenhum.
@export var deus := ""
## O efeito, em uma linha, para o jogador.
@export var efeito := ""
## Como ver o efeito no sandbox.
@export_multiline var como_testar := ""

@export_group("Visual")
## O modelo 3D e o ícone do HUD (pedido A5).
@export var modelo: PackedScene
@export var icone: Texture2D

@export_group("Efeitos")
@export var vida_extra := 0
## Dano a mais no golpe final do combo.
@export var dano_final_extra := 0
## Multiplica a espera entre dashes (menor é melhor).
@export var recarga_dash := 1.0
## Segundos a mais para emendar o próximo golpe do combo.
@export var janela_combo_extra := 0.0
## Multiplica a força do golpe para cima.
@export var lancamento := 1.0
## Segundos a mais sem levar dano depois do dash.
@export var invulneravel_dash_extra := 0.0

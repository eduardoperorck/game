"""Gera salas/sala3_fuga.tscn: o corredor da sala 3 em blocos cinza.

Rodar na raiz do projeto: python3 ferramentas/salas/gerar_sala3.py
Mudou o layout? Mude aqui e gere de novo (não edite a cena à mão).
"""
import pathlib

RAIZ = pathlib.Path(__file__).resolve().parents[2]
out = []
w = out.append


def t(x, y, z=0.0):
    return f"Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x:g}, {y:g}, {z:g})"


EXT = [
    ("Script", "res://salas/sala3_fuga.gd", "1_sala"),
    ("PackedScene", "res://personagens/protagonista/protagonista.tscn", "2_protagonista"),
    ("Script", "res://sistemas/camera/camera_lateral.gd", "3_camera"),
    ("Script", "res://sistemas/combate/encontro.gd", "4_encontro"),
    ("PackedScene", "res://inimigos/corretor/corretor.tscn", "5_corretor"),
    ("PackedScene", "res://inimigos/corretor/arquivista.tscn", "6_arquivista"),
    ("Material", "res://visual/materiais/chao.tres", "7_chao"),
    ("Material", "res://visual/materiais/movel.tres", "8_movel"),
    ("Material", "res://visual/materiais/fundo.tres", "9_fundo"),
    ("Material", "res://visual/materiais/papel.tres", "10_papel"),
]
w("[gd_scene format=3]\n")
for tipo, caminho, i in EXT:
    w(f'[ext_resource type="{tipo}" path="{caminho}" id="{i}"]')
w("""
[sub_resource type="Environment" id="Environment_escuro"]
background_mode = 1
background_color = Color(0.145, 0.149, 0.173, 1)
ambient_light_source = 2
ambient_light_color = Color(1, 1, 1, 1)

[sub_resource type="BoxShape3D" id="BoxShape3D_saida"]
size = Vector3(3, 6, 4)
""")

# Encontros: (id, porta esquerda, porta direita, gatilho (não usado), câmera, inimigos)
ENCONTROS = [
    ("corretor_sozinho", 6, 26, 9.5, (16, 16), [("Corretor", "5_corretor", 19, 0)]),
    ("arquivista", 36, 58, 39.5, (47, 47), [("Arquivista", "6_arquivista", 52.5, 3.0)]),
    ("dupla", 66, 90, 69.5, (75.7, 80.3), [("CorretorA", "5_corretor", 77, 0), ("CorretorB", "5_corretor", 84, 0)]),
]
# O gatilho cobre a arena toda, de uma porta (mais folga) à outra.
for n, (eid, pe, pd, *_resto) in enumerate(ENCONTROS, 1):
    w(f'[sub_resource type="BoxShape3D" id="BoxShape3D_gatilho{n}"]')
    w(f"size = Vector3({pd - pe - 4:g}, 8, 4)\n")

w('[node name="Sala3Fuga" type="Node3D"]')
w('script = ExtResource("1_sala")\n')
w('[node name="Ambiente" type="WorldEnvironment" parent="."]')
w('environment = SubResource("Environment_escuro")\n')
w('[node name="Camera" type="Camera3D" parent="." node_paths=PackedStringArray("alvo")]')
w("transform = Transform3D(1, 0, 0, 0, 0.9945219, 0.10452846, 0, -0.10452846, 0.9945219, 0, 3.4, 15)")
w('fov = 40.0\nscript = ExtResource("3_camera")\nalvo = NodePath("../Protagonista")')
w("deslocamento = Vector3(0, 3.4, 15)\nlimite_esquerda = 4.5\nlimite_direita = 86.5\nlimite_baixo = 3.4\n")
w('[node name="Protagonista" parent="." instance=ExtResource("2_protagonista")]\n')

# Cenário: (nome, x, y, largura, altura, profundidade, material, colisão)
BLOCOS = [
    ("Chao", 45, -3, 110, 6, 4, "7_chao", True),
    ("Teto", 45, 10, 110, 1, 4, "7_chao", True),
    ("ParedeEsquerda", -5.5, 5, 1, 10, 4, "7_chao", True),
    ("ParedeDireita", 95.5, 5, 1, 10, 4, "7_chao", True),
    # Entrada
    ("MesaEntrada", 1, 0.6, 2.4, 1.2, 1.6, "8_movel", True),
    # Luta 1: um Corretor sozinho
    ("Arquivo1", 12, 1.2, 1.2, 2.4, 1.6, "8_movel", True),
    # Corredor com mezanino (dois andares)
    ("Mesa2", 29, 0.6, 2.4, 1.2, 1.6, "8_movel", True),
    ("Mezanino", 32.5, 3.2, 5, 0.4, 3, "8_movel", True),
    # Luta 2: o arquivista no alto dos arquivos
    ("Mesa3", 44, 0.6, 2.4, 1.2, 1.6, "8_movel", True),
    ("Arquivo2", 47.5, 1.1, 1.2, 2.2, 1.6, "8_movel", True),
    ("PilhaDeArquivos", 52.5, 1.5, 2.4, 3, 1.6, "8_movel", True),
    # Luta 3: dois Corretores, com prateleira
    ("Mesa4", 72, 0.6, 2.4, 1.2, 1.6, "8_movel", True),
    ("Prateleira", 80, 3.0, 4, 0.4, 3, "8_movel", True),
    ("Mesa5", 86, 0.6, 2.4, 1.2, 1.6, "8_movel", True),
]
w('[node name="Cenario" type="Node3D" parent="."]\n')
for nome, x, y, lx, ly, lz, mat, col in BLOCOS:
    w(f'[node name="{nome}" type="CSGBox3D" parent="Cenario"]')
    w(f"transform = {t(x, y)}")
    if col:
        w("use_collision = true")
    w(f"size = Vector3({lx:g}, {ly:g}, {lz:g})\nmaterial = ExtResource(\"{mat}\")\n")
w('[node name="Fundo" type="CSGBox3D" parent="Cenario"]')
w(f"transform = {t(45, 4.5, -3)}\nsize = Vector3(110, 12, 0.4)\nmaterial = ExtResource(\"9_fundo\")\n")
# Pilhas de papel no fundo, só decoração
for i, x in enumerate([-2, 8, 21, 34, 41, 61, 69, 91]):
    w(f'[node name="Papelada{i + 1}" type="CSGBox3D" parent="Cenario"]')
    w(f"transform = {t(x, 0.35, -2.2)}\nsize = Vector3(0.9, 0.7, 0.7)\nmaterial = ExtResource(\"10_papel\")\n")

w('[node name="Encontros" type="Node3D" parent="."]\n')
for n, (eid, pe, pd, gat, cam, inimigos) in enumerate(ENCONTROS, 1):
    base = f"Encontros/Encontro{n}"
    w(f'[node name="Encontro{n}" type="Node3D" parent="Encontros" node_paths=PackedStringArray("camera")]')
    w(f'script = ExtResource("4_encontro")\nid = &"{eid}"\ncamera = NodePath("../../Camera")')
    w(f"camera_esquerda = {cam[0]:g}\ncamera_direita = {cam[1]:g}\n")
    w(f'[node name="Gatilho" type="Area3D" parent="{base}"]')
    w(f"transform = {t((pe + pd) / 2, 4)}\ncollision_layer = 0\ncollision_mask = 2\nmonitorable = false\n")
    w(f'[node name="Forma" type="CollisionShape3D" parent="{base}/Gatilho"]')
    w(f'shape = SubResource("BoxShape3D_gatilho{n}")\n')
    w(f'[node name="Inimigos" type="Node3D" parent="{base}"]\n')
    for nome, cena, x, y in inimigos:
        w(f'[node name="{nome}" parent="{base}/Inimigos" instance=ExtResource("{cena}")]')
        w(f"transform = {t(x, y)}\n")
    w(f'[node name="Portas" type="Node3D" parent="{base}"]\n')
    for lado, x in (("Esquerda", pe), ("Direita", pd)):
        w(f'[node name="Porta{lado}" type="CSGBox3D" parent="{base}/Portas"]')
        w(f"transform = {t(x, 4.75)}\nuse_collision = true\nsize = Vector3(0.6, 9.5, 4)\nmaterial = ExtResource(\"8_movel\")\n")

w('[node name="Checkpoints" type="Node3D" parent="."]\n')
for nome, x in (("Entrada", -2), ("Corredor", 28), ("AntesDaDupla", 61)):
    w(f'[node name="{nome}" type="Marker3D" parent="Checkpoints"]\ntransform = {t(x, 0.1)}\n')

w('[node name="Saida" type="Area3D" parent="."]')
w(f"transform = {t(93, 3)}\ncollision_layer = 0\ncollision_mask = 2\nmonitorable = false\n")
w('[node name="Forma" type="CollisionShape3D" parent="Saida"]\nshape = SubResource("BoxShape3D_saida")\n')

ROTULO = """theme_override_colors/font_color = Color(0.788, 0.776, 0.753, 1)
theme_override_colors/font_outline_color = Color(0.078, 0.082, 0.106, 1)
theme_override_constants/outline_size = 8"""
w('[node name="HUD" type="CanvasLayer" parent="."]\n')
w('[node name="Vida" type="HBoxContainer" parent="HUD"]')
w("""unique_name_in_owner = true
anchors_preset = 1
anchor_left = 1.0
anchor_right = 1.0
offset_left = -260.0
offset_top = 24.0
offset_right = -24.0
offset_bottom = 52.0
grow_horizontal = 0
alignment = 2
theme_override_constants/separation = 8
""")
w('[node name="Mensagem" type="Label" parent="HUD"]')
w(f"""unique_name_in_owner = true
anchors_preset = 5
anchor_left = 0.5
anchor_right = 0.5
offset_left = -520.0
offset_top = 90.0
offset_right = 520.0
offset_bottom = 130.0
grow_horizontal = 2
{ROTULO}
theme_override_font_sizes/font_size = 26
text = "..."
horizontal_alignment = 1
autowrap_mode = 2
""")
w('[node name="Titulo" type="Label" parent="HUD"]')
w(f"""offset_left = 24.0
offset_top = 20.0
offset_right = 624.0
offset_bottom = 50.0
{ROTULO}
theme_override_font_sizes/font_size = 18
text = "Sala 3 · A fuga (escritórios do Arquivo)"
""")
w('[node name="Controles" type="Label" parent="HUD"]')
w(f"""anchors_preset = 2
anchor_top = 1.0
anchor_bottom = 1.0
offset_left = 24.0
offset_top = -48.0
offset_right = 1200.0
offset_bottom = -20.0
grow_vertical = 0
{ROTULO}
theme_override_font_sizes/font_size = 16
text = "A/D: andar    Espaço: pular    Shift: dash (atravessa ataques)    J: golpear    R: recomeçar"
""")

(RAIZ / "salas" / "sala3_fuga.tscn").write_text("\n".join(out))
print("salas/sala3_fuga.tscn gerada")

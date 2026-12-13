"""A13 · Parkour, sombra e cancelamentos. Blender 4.3 em segundo plano.

Usa a entrada A10 se disponível, ou o modelo A8. Aceita também o caminho
do modelo base após --. Preserva os quatro movimentos substituídos com _a8.
"""
import math
import struct
import sys
import json
from tempfile import TemporaryDirectory
from pathlib import Path
import bpy
from mathutils import Quaternion

sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from heroi_3d import base, ciclo, pose, pe, colocar, transicao, Y, Z

PASTA = Path(__file__).resolve().parents[1] / "entrada"
base_glb = PASTA / "a10/heroi_3d.glb"
if "--" in sys.argv:
    base_glb = Path(sys.argv[sys.argv.index("--")+1])
elif not base_glb.exists():
    base_glb = PASTA / "a8/heroi_3d.glb"


def animar():
    rig = base.rig()
    dados = rig.animation_data_create()
    b = rig.data.bones["quadril"].matrix_local.to_quaternion()

    def clip(nome, n, poses, giro=None, eixo=Y):
        acao = bpy.data.actions.new(nome)
        acao.use_fake_user = True
        dados.action = acao
        chaves = [(i/(len(poses)-1),p) for i,p in enumerate(poses)]
        anterior = None
        for i,p in enumerate(transicao(chaves,n)):
            colocar(rig,i,p)
            if giro:
                # Rotação local sobre a bacia, sem transladar o nó raiz.
                q = rig.pose.bones["quadril"]
                rot = b.inverted() @ Quaternion(eixo,math.radians(giro(i/n))) @ b @ q.rotation_quaternion
                if anterior and anterior.dot(rot)<0:
                    rot.negate()
                anterior = rot.copy()
                q.rotation_quaternion = rot
                q.keyframe_insert("rotation_quaternion",frame=i,group="quadril")
        for curva in acao.fcurves:
            for chave in curva.keyframe_points:
                chave.interpolation = 'LINEAR'

    def gesto(h,f,g,l,e,d,pes,pano,olhar=0):
        return pose(h,f,g,l,e,d,pe(pes[0],.16,*pes[1:3]),pe(pes[3],-.15,*pes[4:]),
                    *pano,olhar=olhar,bacia=.31*g,cauda=-g*.54+l)

    def onda(p):
        # Balanço dos braços e pontas da roupa atrasados um quarto de ciclo.
        a,b,c = p.copy(),p.copy(),p.copy()
        a[[0,1,4,7,18,19,20]] += [.012,3,6,-4,8,7,3]
        b[[2,3,5,8,19,20]] += [4,3,-5,3,-6,12]
        c[[0,1,4,7,18,19,20]] -= [.012,3,6,-4,8,7,3]
        return [p,a,b,c,p]

    pausa = ciclo(0,'parado')
    corre = ciclo(.07,'correr')
    abaixa = gesto(.55,51,22,-14,(-75,18,28),(-62,24,21),(.24,0,0,-.32,.03,18),(55,-39,13))
    sombra = gesto(.81,84,4,8,(-96,9,18),(-111,19,15),(-.67,.48,67,-.72,.57,70),(4,-6,2),31)
    arma = gesto(.72,28,-36,-17,(53,28,17),(-52,48,32),(.32,0,0,-.27,.03,13),(30,-57,23))
    clip('sombra_entrar',4,[corre,abaixa,sombra])
    clip('sombra',6,onda(sombra))
    clip('sombra_sair',6,[sombra,abaixa,arma])
    ativo = gesto(.88,18,-26,12,(123,25,13),(-57,29,41),(-.33,.09,36,.19,.35,18),(-28,-27,-24),-21)
    topo = gesto(.83,27,15,-12,(11,33,79),(54,16,54),(.19,.35,25,-.4,.21,47),(8,-34,21),7)
    queda = gesto(.905,14,5,8,(-13,23,89),(-19,6,102),(.23,.023,9,-.28,.15,39),(65,-29,24),12)
    bola = gesto(.88,46,0,2,(22,72,13),(19,86,14),(.08,.51,43,-.05,.48,48),(-38,-12,4),34)
    pouso = gesto(.71,29,-17,12,(-31,20,38),(22,31,19),(.19,0,0,-.24,0,0),(57,-19,25))
    fundo = gesto(.45,58,29,19,(-67,6,52),(14,36,9),(.26,0,0,-.29,.02,18),(79,-39,15))
    clip('pulo_impulso',4,[corre,abaixa,ativo])
    for nome,n,p in [('subindo',8,ativo),('topo',10,topo),('caindo',8,queda)]:
        clip('pulo_'+nome,n,onda(p))
    clip('pulo_duplo',16,[topo,bola,bola,bola,queda],lambda t:360*t*t*(3-2*t))
    clip('pousar_leve',6,[queda,pouso,corre])
    clip('pousar_pesado',12,[queda,fundo,fundo,pouso,arma])
    rolo = bola.copy()
    rolo[0] = .57
    rolo[[12,16]] = [.23,.19]
    clip('rolamento',16,[fundo,rolo,rolo,rolo,abaixa,corre],lambda t:360*min(1,t*1.24))
    clip('correr_comecar',8,[pausa,abaixa,corre])
    freio = gesto(.69,-15,37,-25,(-35,21,47),(16,32,64),(.45,0,-15,-.23,0,0),(32,36,28))
    clip('correr_parar',12,[corre,freio,pouso,pausa])
    clip('virar_180',10,[corre,abaixa,arma,corre],lambda t:180*t*t*(3-2*t),Z)
    for s,nome in [(1,'e'),(-1,'d')]:
        corrida = []
        for i in range(11):
            p = ciclo(i/10,'correr')
            p[3] = -38*s
            p[6 if s>0 else 9] = 72
            p[11 if s>0 else 15] = .49*s
            p[12 if s>0 else 16] += .22
            p[19] = 31*s
            corrida.append(p)
        clip('parede_correr_'+nome,20,corrida)
    clip('parede_pulo',10,[corrida[0],bola,ativo,topo])
    deslize = gesto(.31,-39,-24,31,(-32,24,27),(55,36,35),(.76,.01,-21,.08,.04,2),(11,-27,8),15)
    clip('deslizar_entrar',6,[corre,abaixa,deslize])
    clip('deslizar',12,onda(deslize))
    lanca = gesto(.89,-16,47,21,(-58,35,25),(141,17,18),(-.21,.07,22,.26,.33,16),(-34,-12,-26),-27)
    clip('deslizar_golpe_cima',14,[deslize,abaixa,arma,lanca,ativo])
    voo = gesto(.81,58,21,4,(-84,22,13),(92,6,6),(-.53,.33,55,-.68,.24,51),(7,-13,13))
    # Cancelamento a partir do primeiro instante da saída.
    clip('investida',6,[sombra,voo,voo])
    clip('investida_golpe',10,[voo,arma,lanca,pouso,arma])
    costas = gesto(.88,18,-61,-23,(73,49,21),(-52,25,77),(-.24,.27,45,.24,.32,28),(32,39,27))
    corte = gesto(.8,32,54,15,(-41,47,58),(74,24,41),(.17,.38,15,-.35,.21,37),(42,-79,9))
    desce = gesto(.83,74,-7,-9,(-56,34,37),(15,11,11),(-.33,.24,53,.24,.09,27),(61,13,7),26)
    clip('golpe_ar_1',10,[ativo,costas,corte])
    clip('golpe_ar_2',10,[corte,topo,costas,lanca])
    clip('golpe_ar_3',14,[lanca,bola,desce,desce,queda])
    mira = gesto(.79,31,-22,26,(46,5,11),(35,119,54),(.21,.34,8,-.27,.23,32),(31,-37,26),29)
    clip('tiro_ar',10,[topo,mira,mira,costas])
    saque = gesto(.81,14,-36,-12,(18,34,21),(158,118,31),(.19,0,0,-.17,0,0),(6,51,17))
    clip('trocar_arma',8,[pausa,saque,lanca,arma])
    dados.action = None

def ler(caminho):
    dados=caminho.read_bytes()
    tam=struct.unpack_from('<I',dados,12)[0]
    return json.loads(dados[20:20+tam]),dados[28+tam:]


def juntar(caminho):
    # Só anexa vistas e amostras. A ordem das juntas do exportador pode mudar.
    original,a=ler(base_glb)
    novo,b=ler(caminho)
    assert len(novo['animations'])==27
    nomes={a['name'] for a in novo['animations']}
    for acao in original['animations']:
        if acao['name'] in nomes:
            acao['name']+='_a8'
    juntas={o['name']:i for i,o in enumerate(original['nodes'])}
    delta=len(original['accessors'])
    for acao in novo['animations']:
        for canal in acao['channels']:
            alvo=canal['target']
            alvo['node']=juntas[novo['nodes'][alvo['node']]['name']]
            assert alvo['node'] in original['skins'][0]['joints']
        for amostra in acao['samplers']:
            amostra['input']+=delta
            amostra['output']+=delta
    for leitura in novo['accessors']:
        leitura['bufferView']+=len(original['bufferViews'])
    for vista in novo['bufferViews']:
        vista['byteOffset']=vista.get('byteOffset',0)+len(a)
    for k in ('animations','accessors','bufferViews'):
        original[k].extend(novo[k])
    area=a+b
    original['buffers'][0]['byteLength']=len(area)
    j=json.dumps(original,separators=(',',':')).encode()
    j+=b' '*(-len(j)%4)
    saida=struct.pack('<4sIIII', b'glTF',2,len(j)+len(area)+28,len(j),0x4e4f534a)
    saida+=j+struct.pack('<II',len(area),0x4e4942)+area
    destino=PASTA/'a13/heroi_3d.glb'
    destino.parent.mkdir(exist_ok=True,parents=True)
    destino.write_bytes(saida)
    print(f'{destino}, {len(original["animations"])} animações')


def main():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    cena=bpy.context.scene
    cena.render.fps=30
    cena.frame_start=0
    animar()
    with TemporaryDirectory() as temp:
        caminho=Path(temp)/'clipes.glb'
        bpy.ops.export_scene.gltf(
            filepath=str(caminho),export_format="GLB",use_selection=True,export_yup=True,
            export_animations=True,export_animation_mode="ACTIONS",export_force_sampling=False,
            export_optimize_animation_size=False,
        )
        juntar(caminho)


if __name__=='__main__':
    main()

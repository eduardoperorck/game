"""A10 · Escrita do combate de Ninguém. Blender 4.3.

Executar na raiz com blender -b --factory-startup --python arte/blender/a10_gestos.py
O Blender anima somente o esqueleto em memória. O GLB recebe os canais novos
ao fim da área binária. A malha, o atlas e as 37 animações do A8 ficam intactos.
"""
from pathlib import Path
from tempfile import TemporaryDirectory
from math import sin, pi
import json
import struct
import sys

import bpy

sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from heroi_3d import base, ciclo, pose, pe, colocar, transicao

PASTA=Path(__file__).resolve().parents[1]/'entrada'
REPOUSO=ciclo(0,'parado')


def quadro(h,frente,giro,lado,e,d,tecido,passo=.237,balanco=0,olhar=0,pivo=0):
    """Os pés marcam a base. Cabeça, ombros e pontas da roupa têm fases distintas."""
    pano,vento,ponta=tecido
    esq=pe(passo,.172+pivo*.15,max(0,balanco),max(0,balanco)*215)
    dir=pe(-passo,-.168+pivo*.15,max(0,-balanco),max(0,-balanco)*215)
    return pose(h,frente,giro,lado,e,d,esq,dir,pano,vento,ponta,
                desloc=pivo,olhar=olhar,bacia=.32*giro,cauda=lado*.71-giro*.46)


def martelo():
    # Dois acentos em arco seguidos de uma quebra vertical.
    apoio=quadro(.754,15,-38,-16,(49,37,42),(-42,30,44),(2,-38,19),olhar=-11)
    suspenso=quadro(.858,-16,-51,-24,(73,24,39),(116,66,24),(-12,-24,14),.19,.084,-25,-.028)
    desce=quadro(.671,42,21,9,(-29,19,61),(61,9,18),(44,-36,28),.25,-.067,8,.061)
    fundo=quadro(.603,46,40,18,(-74,17,70),(14,42,12),(67,-50,28),.29,-.075,8,.065)
    abre=quadro(.721,27,49,27,(-52,13,58),(57,56,42),(34,-75,30),.28,-.049,-7,.041)
    cruza=quadro(.794,6,-18,-10,(80,27,55),(61,27,64),(9,-42,12),.255,.02,-8,-.048)
    retoma=quadro(.748,16,-54,-19,(75,23,36),(19,31,89),(-8,6,15),.26,.088,-14,-.061)
    apice=quadro(.873,-19,-15,7,(92,36,32),(148,31,29),(-24,-32,18),.155,-.09,-23)
    peso=quadro(.59,57,17,17,(-55,27,67),(27,28,20),(76,-28,21),.287,-.103,4,.045)
    retorno=quadro(.697,31,26,5,(-26,35,48),(25,19,34),(59,-42,-5),.26,-.046)
    yield [(0,REPOUSO),(.19,apoio),(.42,suspenso),(.54,suspenso),(.815,desce),(1,fundo)]
    yield [(0,fundo),(.23,abre),(.62,cruza),(1,retoma)]
    yield [(0,retoma),(.28,apice),(.36,apice),(.575,peso),(.69,peso),(.79,retorno),(1,REPOUSO)]


def foice():
    # Contrapeso do braço livre e espiral do cachecol.
    torce=quadro(.791,17,-43,-14,(48,40,69),(-53,19,42),(16,-64,19),.23,.053,-6,-.055)
    estira=quadro(.68,32,-15,-27,(33,21,84),(-14,24,84),(39,6,17),.299,.032,6,-.068)
    circula=quadro(.786,14,19,-8,(-47,12,71),(63,20,39),(33,34,10),.262,-.041,-7,.036)
    arco=quadro(.797,7,63,14,(-37,21,56),(86,24,5),(21,-18,-8),.245,-.072,-10,.078)
    volta=quadro(.764,-12,49,30,(-32,27,25),(128,54,49),(-9,-84,19),.192,-.068,-14,.037)
    alto=quadro(.862,-5,-19,-13,(19,28,76),(116,12,71),(-18,-53,-4),.17,.041,-17,-.047)
    inversao=quadro(.774,12,-54,-28,(79,11,27),(29,19,71),(33,13,-21),.254,.034,0,-.073)
    baixo=quadro(.582,39,-39,-16,(11,35,69),(-34,32,74),(58,28,24),.292,.075,6,-.059)
    rasante=quadro(.625,43,19,32,(-68,14,53),(55,19,47),(58,-13,26),.301,-.098,3,.048)
    estalo=quadro(.816,6,58,13,(-53,32,69),(112,19,26),(22,-85,7),.226,-.071,-17,.061)
    yield [(0,REPOUSO),(.24,torce),(.43,estira),(.71,circula),(1,arco)]
    yield [(0,arco),(.28,volta),(.56,alto),(1,inversao)]
    yield [(0,inversao),(.195,baixo),(.43,rasante),(.68,estalo),(1,REPOUSO)]


def manoplas():
    # Alternância curta e síncope. A terceira batida desenrola a coluna.
    carga=quadro(.754,24,-23,-7,(18,95,26),(-28,103,12),(22,-39,7),olhar=-6)
    pontua=quadro(.81,21,28,14,(-15,116,8),(72,9,2),(34,-22,18),.243,-.06,-10,.038)
    recolhe=quadro(.759,13,41,10,(-31,113,24),(21,81,32),(25,-72,-10),.244,-.037,-3,.055)
    esquerda=quadro(.801,19,-33,-17,(72,7,3),(-18,108,14),(24,-56,16),.23,.046,-7,-.033)
    pende=quadro(.679,38,-32,-21,(23,84,36),(-29,96,14),(46,-8,-17),.245,.06,3,-.058)
    repique=quadro(.693,25,21,18,(-20,102,19),(41,48,38),(36,-34,12),.258,-.046,-7,.054)
    contrai=quadro(.57,52,-24,-19,(29,93,44),(-49,69,17),(58,-41,28),.271,.016,4,-.049)
    solta=quadro(.817,2,23,17,(-29,76,26),(81,27,8),(6,-54,13),.209,-.11,-11,.029)
    eleva=quadro(.923,-13,43,12,(-42,69,32),(131,23,20),(-28,-38,-9),.131,-.115,-33,.044)
    volta=quadro(.729,17,22,19,(-12,57,16),(72,36,27),(37,-67,16),.186,-.048,-4)
    yield [(0,REPOUSO),(.26,carga),(.53,pontua),(.62,pontua),(1,recolhe)]
    yield [(0,recolhe),(.23,esquerda),(.41,pende),(.64,repique),(1,contrai)]
    yield [(0,contrai),(.11,contrai),(.26,solta),(.42,eleva),(.57,eleva),(.78,volta),(1,REPOUSO)]


def pistola():
    # Os dois riscos angulares fecham um losango e dão lugar à pausa do clarão.
    corta=quadro(.807,8,-38,-14,(43,51,48),(48,81,52),(4,-36,14),.202,.05,-4,-.046)
    abre=quadro(.779,18,-9,5,(-15,41,73),(89,19,17),(21,-27,21),.215,-.018,-5,-.023)
    fecha=quadro(.689,33,42,29,(-32,34,54),(33,19,13),(47,-41,27),.268,-.06,6,.057)
    deflete=quadro(.647,24,17,23,(5,48,76),(34,47,62),(55,-74,7),.25,-.056,4,.038)
    curva=quadro(.839,-13,-29,-9,(49,24,31),(111,28,44),(-12,-49,7),.202,.046,-18,-.031)
    flutua=quadro(.798,1,-35,-16,(32,67,22),(65,51,52),(-5,-8,3),.233,.027,-7,-.063)
    apontar=quadro(.741,20,13,8,(-21,26,54),(80,12,2),(36,-25,7),.241,-.048,-9,.02)
    eco=quadro(.823,-17,-21,-12,(-34,37,64),(113,37,28),(1,-61,19),.243,.034,-12,-.047)
    distende=quadro(.77,2,-28,-13,(15,42,41),(91,12,24),(-9,-41,-11),.227,.024,-8,-.025)
    yield [(0,REPOUSO),(.28,corta),(.465,abre),(.66,fecha),(1,deflete)]
    yield [(0,deflete),(.32,curva),(.61,flutua),(1,apontar)]
    yield [(0,apontar),(.16,apontar),(.28,eco),(.53,distende),(1,REPOUSO)]


def arremesso():
    volta=quadro(.811,18,-17,-15,(20,29,51),(-19,12,64),(18,-23,6),.203,.039,-7,-.05)
    recua=quadro(.726,10,-56,-14,(69,13,32),(-96,24,37),(9,-58,4),.269,.103,-15,-.068)
    prepara=quadro(.813,-8,-43,-21,(56,34,56),(-141,25,43),(-9,-46,19),.216,.063,-17,-.041)
    # Equivalência angular preserva a direção ao passar atrás do ombro.
    suspende=quadro(.874,1,-8,11,(26,41,36),(-197,18,11),(-18,-10,7),.199,-.035,-11)
    voa=quadro(.811,29,34,13,(-56,7,42),(-264,11,17),(33,-12,28),.234,-.12,-13,.031)
    vazio=quadro(.691,43,41,24,(-71,23,37),(-323,19,12),(54,-54,19),.281,-.16,2,.063)
    pousa=quadro(.737,22,12,3,(-33,25,21),(-358,22,14),(37,-81,4),.213,-.05,1,.023)
    fim=REPOUSO.copy()
    fim[7]-=360
    return [(0,REPOUSO),(.123,volta),(.294,recua),(.413,prepara),(.52,suspende),
            (.62,voa),(.72,vazio),(.84,pousa),(1,fim)]


def animar():
    rig=base.rig()
    dados=rig.animation_data_create()

    def chaves(nome,quadros,trechos):
        acao=bpy.data.actions.new(nome)
        acao.use_fake_user=True
        dados.action=acao
        for i,p in enumerate(transicao(trechos,quadros)):
            colocar(rig,i,p)
        for curva in acao.fcurves:
            for chave in curva.keyframe_points:
                chave.interpolation='LINEAR'

    for familia in (martelo,foice,manoplas,pistola):
        for j,trechos in enumerate(familia()):
            chaves(f'golpe_{j+1}_{familia.__name__}',(12,11,14)[j],trechos)
    chaves('arremesso_martelo',18,arremesso())
    dados.action=None


def ler(caminho):
    dados=caminho.read_bytes()
    tam=struct.unpack_from('<I',dados,12)[0]
    return json.loads(dados[20:20+tam]),dados[28+tam:]


def juntar(caminho):
    # Só anexa vistas e amostras. A ordem das juntas do exportador pode mudar.
    original,a=ler(PASTA/'a8/heroi_3d.glb')
    novo,b=ler(caminho)
    assert len(novo['animations'])==13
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
    destino=PASTA/'a10/heroi_3d.glb'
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

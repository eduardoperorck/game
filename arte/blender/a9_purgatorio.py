"""A9 · Repartição dos esquecidos. Blender 4.3 ou Python 3.10+.

blender -b -P arte/blender/a9_purgatorio.py
Passe -- --abrir para também instanciar o mapa no arquivo atual do Blender.
Coordenadas de montagem em metros no espaço do Godot. Exportação binária
direta para manter as instâncias, os pivôs e a ordem dos canais de animação.
"""
import json
import math
import random
import struct
import sys
from array import array
from math import sin, cos, pi, tau, radians
from pathlib import Path

raiz = Path(__file__).resolve().parents[1] / 'entrada/a9'
atlas = (raiz / 'kit/atlas.jpg').read_bytes()
rng = random.Random(47)
pecas = {}
faces = []


def face(c, *v):
    a,b,d = (v[i] for i in (0,1,2))
    u = [x-y for x,y in zip(b,a)]
    w = [x-y for x,y in zip(d,a)]
    n = [u[i-2]*w[i-1]-w[i-2]*u[i-1] for i in range(3)]
    l = math.hypot(*n)
    if l<1e-8:
        return
    faces.append((c,v,[x/l for x in n]))


def caixa(c,x,y,z,w,h,d,angulo=0):
    """Canto inferior em x,y,z. Rotação horizontal sobre o centro."""
    a = radians(angulo)
    v = [(x+w*.5+i*w*cos(a)+k*d*sin(a),y+j*h,z+d*.5+k*d*cos(a)-i*w*sin(a))
         for k in [-.5,.5] for j in [0,1] for i in [-.5,.5]]
    for m,t in enumerate([(1,0,2,3),(4,5,7,6),(0,1,5,4),(6,7,3,2),(0,4,6,2),(5,1,3,7)]):
        face(c if isinstance(c,int) else c[m],*[v[i] for i in t])


def torno(c,x,y,z,perfil,n=12,larg=1):
    anel = None
    for h,r in perfil:
        prox = [(x+r*cos(tau*i/n),y+h,z+r*larg*sin(tau*i/n)) for i in range(n)]
        for i in range(n):
            if anel:
                face(c,anel[i-1],prox[i-1],prox[i],anel[i])
            else:
                face(c,(x,y+h,z),prox[i-1],prox[i])
        anel = prox
    for i in range(n):
        face(c,(x,y+h,z),anel[i],anel[i-1])


def haste(c,a,b,r):
    # Prisma ao longo de um segmento.
    def ponta(p):
        return [(p[0]+r*i,p[1]+r*j,p[2]+r*k) for i,j,k in
                ([(0,-1,-1),(0,-1,1),(0,1,1),(0,1,-1)] if abs(a[0]-b[0])>abs(a[2]-b[2])
                 else [(-1,-1,0),(1,-1,0),(1,1,0),(-1,1,0)])]
    x,y = ponta(a),ponta(b)
    for i in range(4):
        face(c,x[i-1],x[i],y[i],y[i-1])


def fechar(nome):
    mn = [min(p[i] for _,v,_ in faces for p in v) for i in range(3)]
    mx = [max(p[i] for _,v,_ in faces for p in v) for i in range(3)]
    pecas[nome] = (faces.copy(),mn,[x-y for x,y in zip(mx,mn)])
    faces.clear()


def friso(w,y,z=0):
    for h,d,c in [(0,.058,2),(.065,.042,6),(.088,.028,7)]:
        caixa(c,0,y+h,z,w,.065 if not h else .022,d)


def kit():
    for i in range(2):
        for j in range(2):
            caixa([1,1,1,0,1,1],i,.0,j,1,.19,1)
            caixa(0,.009+i,.19,.009+j,.982,.01,.982)
    fechar('piso')
    caixa(10,0,0,0,2,.1,2)
    fechar('teto')
    caixa(5,0,0,0,.21,.043,.15)
    caixa(6,.012,.043,.01,.186,.015,.13)
    torno(4,.105,.058,.075,[(0,.065),(.035,.047),(.102,.021),(.146,.051),(.18,.05),(.204,.021)])
    fechar('carimbo')
    caixa(1,0,0,0,1,.04,.06)
    for x in [0,.47,.95]:
        caixa(6,x,.04,0,.05,.98,.05)
    for y in [.24,.66,.96]:
        caixa(6,0,y,0,1,.037,.05)
    caixa(7,0,1,0,1,.022,.06)
    fechar('guarda_corpo')
    caixa(1,0,0,0,1,.43,.28)
    caixa(6,0,.067,.28,1,.047,.03)
    caixa(6,0,.32,.28,1,.047,.03)
    fechar('travessa')
    torno(6,.14,0,.14,[(0,.142),(.05,.142),(.12,.108)])
    torno(23,.14,.12,.14,[(0,.086),(.169,.086),(.22,.055),(.23,.01)])
    fechar('sinaleiro')
    caixa(2,0,0,0,4,9.5,.22)
    for x in range(4):
        caixa(30,x+.04,.16,.22,.92,1.28,.055)
        for j in range(5):
            caixa(27,x+.03,1.66+j*1.19,.94,.95,1.17,.06)
    for y in [.04,1.46,4,7.59,9.33]:
        friso(4,y,.278)
    for x in [0,1,2,3,3.94]:
        caixa(3,x,0,.28,.06,9.5,.06)
    caixa(17,.05,7.73,.22,3.90,1.54,.045)
    fechar('parede')
    caixa(17,0,0,0,4,2,.07)
    for x in [0,1,2,3,3.95]:
        caixa(2,x,0,.07,.05,2,.04)
    fechar('janela')
    for y,w,h,c in [(0,1,.21,1),(.21,.94,.15,3),(.36,.8,8.74,2),(9.1,.95,.23,3),(9.33,1,.17,6)]:
        caixa(c,.5-w/2,y,.5-w/2,w,h,w)
    for y in [.38,1.46,6.29,8.95]:
        caixa(6,.04,y,.04,.92,.058,.92)
    for j in [.16,.26,.48,.72,.82]:
        for k in [.075,.9]:
            caixa(6 if j==.48 else 3,j,.44,k,.027,8.52,.025)
            caixa(3,k,.44,j,.025,8.52,.027)
    fechar('coluna')
    for i in range(26):
        caixa(3,0,i*.126,0,4,.118,.103)
        caixa(1,0,i*.126,0,4,.02,.12)
    for x in [0,3.85]:
        caixa(2,x,0,.01,.15,3.5,.19)
        caixa(6,x+.05,0,.2,.03,3.5,.03)
    caixa(5,0,3.31,0,4,.25,.3)
    caixa(7,1.63,1.25,.13,.74,.065,.06)
    fechar('porta_de_enrolar')
    caixa(1,0,0,0,1,1.98,.89)
    caixa(15,0,1.96,0,1,.04,.93)
    for i in range(5):
        y=.06+i*.375
        caixa(3,.033,y,.888,.934,.35,.045)
        caixa(6,.35,y+.19,.938,.30,.12,.02)
        caixa(8,.375,y+.207,.959,.25,.085,.008)
        caixa(10,.33,y+.083,.935,.34,.04,.057)
        caixa(12,.34,y+.105,.98,.32,.022,.02)
    fechar('arquivo')
    for x in [.057,1.865]:
        for z in [.06,.855]:
            caixa(5,x,0,z,.08,.83,.08)
    caixa(5,0,.72,0,2,.125,1)
    caixa(4,0,.845,0,2,.045,1)
    for i in range(3):
        caixa(4,.074,.147+i*.19,.22,.61,.174,.695)
        caixa(6,.293,.22+i*.19,.915,.18,.031,.055)
    fechar('mesa')
    for x in [.04,.49]:
        for z in [.04,.48]:
            caixa(5,x,0,z,.053,.45 if z>.1 else 1,.053)
    caixa(4,0,.44,0,.58,.075,.58)
    for i in range(3):
        caixa(4,0,.72+i*.097,.02,.58,.083,.065)
    fechar('cadeira')
    for x in [0,1.92]:
        caixa(5,x,0,0,.08,3.4,.72)
    for y in range(7):
        caixa(4,0,y*.55,0,2,.08,.75)
        if y<6:
            for j in range(12):
                caixa(rng.choice([4,5,11,12,1,2,14]),.11+j*.15,y*.55+.08,.12,.136,rng.uniform(.30,.46),rng.uniform(.46,.59))
                caixa(8,.13+j*.15,y*.55+.145,.716,.084,.035,.009)
    fechar('estante')
    caixa(5,.06,0,.02,3.88,1.24,.9)
    for i in range(8):
        caixa(4,.105+i*.48,.09,.915,.43,1.04,.018)
        caixa(5,.132+i*.48,.137,.935,.372,.954,.008)
    caixa(6,0,.07,.93,4,.055,.04)
    caixa(4,0,1.2,0,4,.15,1)
    caixa(7,0,1.23,.99,4,.027,.01)
    fechar('balcao')
    torno(6,.2,0,.2,[(0,.2),(.04,.2),(.08,.149),(.11,.09),(.19,.045),(.94,.031),(.98,.073),(1.01,.065),(1.08,.032)],16)
    torno(7,.2,1.08,.2,[(0,.044),(.045,.078),(.104,.064),(.131,.01)])
    fechar('pedestal')
    for i in range(16):
        a=i/16
        haste(13,(a*2,.21*(2*a-1)**2,0),(a*2+.125,.21*(2*a-.875)**2,0),.036)
    fechar('fita')
    unir(['pedestal','fita'],[(0,0,0),(.2,.75,.164)])
    fechar('pedestal_com_fita')
    for x in [.22,2.65]:
        caixa(1,x,0,.14,.13,.55,.55)
        caixa(3,x,.22,.02,.13,.78,.1)
    for i in range(5):
        caixa(4,0,.51,.058+.145*i,3,.067,.13)
    for i in range(3):
        caixa(4,0,.602+.16*i,0,3,.14,.07)
    fechar('banco')
    caixa(4,.026,.02,.01,.948,.56,.48)
    for i in [.12,.79]:
        caixa(5,i,0,0,.084,.6,.5)
        caixa(6,i,.348,.49,.085,.121,.02)
        caixa(7,i+.022,.38,.508,.047,.029,.013)
    for i in [.34,.625]:
        caixa(6,i,.564,.222,.03,.13,.055)
    caixa(5,.33,.668,.212,.34,.05,.074)
    caixa(16,.234,.21,.495,.17,.125,.008)
    fechar('mala')
    caixa(5,0,0,0,2,1.48,.58)
    caixa(4,0,1.46,0,2,.08,.64)
    caixa(2,0,.76,.55,2,.12,.44)
    for i in range(42):
        caixa(9,.1+i*.043,.88,.6,.04,.04,.36)
        if i%7 not in (2,6):
            caixa(10,.128+i*.043,.92,.6,.025,.043,.21)
    for x in [0,1.91]:
        caixa(5,x,0,.59,.09,.96,.41)
        caixa(6,x,.16,.59,.09,.028,.41)
    for x in [.86,.96,1.06]:
        caixa(6,x,.035,.55,.042,.034,.2)
    caixa(16,.75,.95,.587,.51,.35,.016)
    caixa(7,0,1.38,.58,2,.019,.02)
    fechar('piano')
    for i in [24,25,26,28]:
        caixa([i,i,2,6,6,6],0,0,0,2,1,.16)
        for x in [.18,1.8]:
            caixa(6,x,1,.062,.022,2,.022)
        fechar('painel_senha' if i==24 else 'placa_'+str(i))
    torno(7,.45,0,.45,[(0,.095),(.085,.19),(.15,.18),(.26,.08)])
    torno(29,.45,.14,.45,[(0,.39),(.033,.389)])
    torno(6,.45,.17,.45,[(0,.45),(.054,.446),(.19,.238),(.255,.12),(.314,.08)],24)
    torno(3,.45,.47,.45,[(0,.064),(.16,.04),(.18,.02),(2.34,.018)])
    fechar('luminaria')
    for i in range(26):
        caixa(rng.choice([8,11,12,9]),.02+rng.uniform(-.022,.022),.016*i,.02,.39,.015,.27,rng.uniform(-8,8))
    caixa(16,0,.417,.02,.38,.005,.27,-12)
    fechar('pilha_de_papel')
    caixa(16,0,0,0,.38,.004,.27)
    fechar('folha')
    for i in range(20):
        caixa(3,0,i*.175,i*.30,2,.175,.3)
        caixa(6,0,i*.175+.154,i*.30,2,.021,.035)
        for x in [.03,1.93]:
            if i%2==0:
                caixa(6,x,i*.175+.17,i*.3,.032,.96,.032)
    for x in [.05,1.95]:
        haste(7,(x,1.1,.01),(x,4.6,6),.032)
        haste(1,(x,.015,.01),(x,3.515,6),.064)
    fechar('escada')
    for i in range(16):
        x,z=(.074,.022) if i%2 else (.022,.074)
        for j in [-1,1]:
            caixa(6,.08+x*j-.012,.18*i,.08+z*j-.012,.024,.21,.024)
        for a in [0,.195]:
            caixa(3,.08-x,.18*i+a,.08-z,x*2,.028,z*2)
    fechar('corrente')
    for i in range(2):
        c=2 if i else 1
        for x in [.17,.36]:
            torno(10,x,0,.16,[(0,.081),(.69,.098)],7)
        torno(c,.27,0,.16,[(.34,.26),(.8,.186),(1.29,.25),(1.4,.18),(1.45,.09)],9,.65)
        torno(10,.27,1.4,.155,[(0,.07),(.16,.135),(.31,.12),(.37,.05)],9)
        for x in [.043,.5]:
            torno(c,x,.67,.165,[(0,.04),(.21,.08),(.62,.087),(.72,.045)],7)
        for j in range(9):
            x=rng.uniform(.08,.42)
            face(10,(x,.75,.13),(x+.066,.56,.12),(x-.15,rng.uniform(.09,.36),.23))
        fechar('espera_'+str(i))


def unir(nomes,locais):
    for nome,pos in zip(nomes,locais):
        dados,mn,_=pecas[nome]
        for c,v,n in dados:
            faces.append((c,[tuple(p[i]-mn[i]+pos[i] for i in range(3)) for p in v],n))


class Cena:
    def __init__(self):
        self.bin = bytearray()
        self.ids = {}
        self.nos = []
        self.raizes = []
        self.trilhas = []
        self.amostras = []
        self.doc = dict(asset=dict(version='2.0',generator='Arquivo / A9'),
            scene=0,scenes=[dict(nodes=self.raizes)],nodes=self.nos,meshes=[],
            accessors=[],bufferViews=[],textures=[dict(source=0)],
            materials=[dict(name='arquivo',doubleSided=True,pbrMetallicRoughness=dict(
                baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=1),
                extensions={'KHR_materials_specular':dict(specularFactor=0)})],
            extensionsUsed=['KHR_materials_specular'])
        self.doc['images']=[dict(bufferView=self.vista(atlas),mimeType='image/jpeg',name='atlas')]

    def vista(self,dados):
        self.bin.extend(bytes(-len(self.bin)%4))
        vistas=self.doc['bufferViews']
        vistas.append(dict(buffer=0,byteOffset=len(self.bin),byteLength=len(dados)))
        self.bin.extend(dados)
        return len(vistas)-1

    def dados(self,vals,tipo='f'):
        col=len(vals[0])
        a=array(tipo,(v for p in vals for v in p))
        if sys.byteorder=='big':
            a.byteswap()
        formatos=['','SCALAR','VEC2','VEC3','VEC4']
        acc=self.doc['accessors']
        acc.append(dict(bufferView=self.vista(a.tobytes()),componentType={'H':5123,'I':5125,'f':5126}[tipo],
            type=formatos[col],count=len(vals),min=list(map(min,zip(*vals))),max=list(map(max,zip(*vals)))))
        return len(acc)-1

    def malha(self,nome):
        if nome in self.ids:
            return self.ids[nome]
        grupo,mn,_=pecas[nome]
        pos,normais,uv,idx=[],[],[],[]
        for c,v,n in grupo:
            base=len(pos)
            for i,p in enumerate(v):
                pos.append([p[j]-mn[j] for j in range(3)])
                normais.append(n)
                uv.append(((c%4+.023+.954*(i in (1,2)))/4,(c//4+.039+.922*(i<2))/8))
            for a in range(2,len(v)):
                idx.extend([(base,),(base+a-1,),(base+a,)])
        geo=dict(attributes=dict(POSITION=self.dados(pos),NORMAL=self.dados(normais),
            TEXCOORD_0=self.dados(uv)),indices=self.dados(idx,'I' if len(pos)>65535 else 'H'),material=0)
        mid=len(self.ids)
        self.ids[nome]=mid
        self.doc['meshes'].append(dict(name=nome,primitives=[geo]))
        return mid

    def no(self,nome,p,peca=None,pai=None):
        i=len(self.nos)
        node=dict(name=nome,translation=list(p))
        if peca:
            node['mesh']=self.malha(peca)
        if pai is None:
            self.raizes.append(i)
        else:
            self.nos[pai].setdefault('children',[]).append(i)
        self.nos.append(node)
        return i

    def por(self,nome,x,y,z,a=0,s=(1,1,1)):
        # Montagem no centro da base. O arquivo avulso tem pivô no canto.
        w,_,d=[i*j for i,j in zip(pecas[nome][2],s)]
        q=radians(a)
        p=(x-.5*(w*cos(q)+d*sin(q)),y,z-.5*(d*cos(q)-w*sin(q)))
        i=self.no(nome+'_'+str(len(self.nos)),p,nome)
        self.nos[i].update(rotation=[0,sin(q/2),0,cos(q/2)],scale=list(s))
        return i

    def animar(self,i,alvo,func,passo=False):
        tempos=range(181)
        trilha=self.dados([(j/30,) for j in tempos])
        valores=self.dados([func((j%180)/180) for j in tempos])
        self.trilhas.append(dict(sampler=len(self.amostras),target=dict(node=i,path=alvo)))
        self.amostras.append(dict(input=trilha,output=valores,interpolation='STEP' if passo else 'LINEAR'))

    def salvar(self,nome):
        if self.trilhas:
            self.doc['animations']=[dict(name='ambiente_loop',samplers=self.amostras,channels=self.trilhas)]
        self.bin.extend(bytes(-len(self.bin)%4))
        self.doc['buffers']=[dict(byteLength=len(self.bin))]
        txt=json.dumps(self.doc,separators=(',',':')).encode()
        txt+=b' '*(-len(txt)%4)
        destino=raiz/(nome+'.glb')
        destino.write_bytes(struct.pack('<4sIII4s',b'glTF',2,len(txt)+len(self.bin)+28,len(txt),b'JSON')+
            txt+struct.pack('<I4s',len(self.bin),b'BIN\0')+self.bin)


def animado(s,nome,x,y,z,a=0,f=0):
    # Pivô de montagem no ponto de suspensão, exceto a fita (base) e os papéis (centro).
    pai=s.no(nome+'_'+str(len(s.nos)),(x,y,z))
    s.nos[pai]['rotation']=[0,sin(radians(a)/2),0,cos(radians(a)/2)]
    if nome=='painel_senha':
        for j,p in enumerate(['painel_senha','placa_25','placa_26']):
            i=s.no('senha_'+str(47+j),(-1,-3,-.08),p,pai)
            s.animar(i,'scale',lambda t:[1 if int((t+f)%1*3)==j else .0001]*3,True)
    elif nome=='papeis_voando':
        for k in range(7):
            i=s.no('folha_'+str(k),(0,0,0),'folha',pai)
            def onda(t):
                return tau*(t+f+k/7)
            s.animar(i,'translation',lambda t:[2.7*cos(onda(t)),.83*sin(2*onda(t)+k)+.125*k,1.1*sin(onda(t))])
            s.animar(i,'rotation',lambda t:[sin(onda(t)*2)*.8,0,sin(onda(t)*2)*.6,cos(onda(t)*2)])
    else:
        p=nome.split('_')[0]
        w,h,d=pecas[p][2]
        i=s.no('pivo',(0,0,0),pai=pai)
        s.no(p,(-w/2,0 if p=='fita' else -h,-d/2),p,i)
        def balanco(t):
            b=(.19 if p=='fita' else .046)*sin(tau*(t+f)*2)+.013*sin(tau*(t+f)*3)
            return [sin(b),0,0,cos(b)]
        s.animar(i,'rotation',balanco)


def mapa():
    s=Cena()
    por=s.por
    def col(x,y,z,w,h,d):
        caixa(2,x,y,z,w,h,d)
    def marca(nome,x,y,z):
        s.no(nome,(x,y,z))
    def piso(x,z,w,d,y=0):
        for a in range(x,x+w,2):
            for b in range(z,z+d,2):
                u,v=min(x+w-a,2),min(z+d-b,2)
                por('piso',a+u/2,y-.2,b+v/2,180 if (a+b)%4 else 0,(u/2,1,v/2))
        col(x,y-.2,z,w,.2,d)
        if y==0:
            por('teto',x+w/2,9.5,z+d/2,0,(w/2,1,d/2))
    def parede(x,z,l,a):
        for i in range(0,l,4):
            w=min(l-i,4)
            r=i+w/2
            if a%180:
                por('parede',x-.17*(1 if a==90 else -1),0,z+r,a,(w/4,1,1))
            else:
                por('parede',x+r,0,z-.17*(1 if a==0 else -1),a,(w/4,1,1))
        col(x-(.3 if a==90 else 0),0,z-(.3 if a==0 else 0),.3 if a%180 else l,9.5,l if a%180 else .3)

    # A fila. Caminho no sentido +X, centro z=7.
    piso(0,0,60,14)
    parede(0,0,60,0)
    parede(0,14,60,180)
    parede(0,0,14,90)
    marca('inicio',5,0,7)
    for x in range(2,60,8):
        for z in [.5,13.5]:
            por('coluna',x,0,z)
            col(x-.5,0,z-.5,1,9.5,1)
        por('banco',x+2,0,13.38,180)
        col(x+.5,0,12.97,3,1,.8)
        animado(s,'luminaria_balanca',x,6.8,10,x*12,x*.02)
        por('travessa',x,8.92,7,90,(14,1,1))
    for x in range(3,58,2):
        por('pedestal',x,0,5.1)
        if x<57:
            animado(s,'fita_balanca',x+1,.76,5.1,0,x*.034)
        for j in range(2):
            por('espera_'+str(j),x+j*.95,0,3.74+rng.uniform(-.4,.4),90+rng.uniform(-18,22),(1,rng.uniform(.91,1.08),1))
    for x,z in [(10,7),(11,8),(35,8),(52,8)]:
        por('mala',x,0,z,90)
        col(x-.25,0,z-.5,.5,.71,1)
    por('piano',16,0,8,-90)
    col(15.5,0,7,1,1.54,2)
    for x in [12,32,52]:
        animado(s,'painel_senha',x,6.6,6,-90,0)
        animado(s,'corrente_pendurada',x+2,8.4,2,30,.01*x)
    marca('conversa_menina',25,0,5.7)
    marca('conversa_senhora',45,0,5.7)

    # Guichê, porta lateral de quatro metros para os escritórios.
    piso(60,-5,25,25)
    parede(60,-5,5,90)
    parede(60,14,6,90)
    parede(60,-5,25,0)
    parede(85,-5,25,-90)
    parede(60,20,11,180)
    parede(75,20,10,180)
    for x in [61,67,79]:
        for z in [-4,19]:
            por('coluna',x,0,z)
            col(x-.5,0,z-.5,1,9.5,1)
    for j in range(5):
        z=-2+4*j
        por('balcao',77.5,0,z,-90)
        if j!=2:
            por('porta_de_enrolar',78.18,1.35,z,-90)
        for k in range(3):
            for j2 in [-1,1]:
                por('estante',83.86,k*3.17,z+j2,-90,(1,.932,1))
        por('travessa',78,4.88,z,-90,(4,1,1))
        for r in [-1.75,-1.29,-.83,-.37,.12,.6,1.08,1.55]:
            for k in range(rng.randint(2,10)):
                por('pilha_de_papel',78,5.31+.417*k,z+r,90)
        por('carimbo',77.18,1.35,z+.57,-90)
        por('folha',77.32,1.351,z+.13,-72)
        por('pilha_de_papel',77.5,1.35,z-.76,-76)
        for d in [-1.42,1.45]:
            por('coluna',78.52,0,z+d)
            for k in range(rng.randint(1,5)):
                por('pilha_de_papel',77.4,1.35+.42*k,z+d,k*4)
        animado(s,'luminaria_balanca',76.81,6.1,z,0,j*.08)
    col(77,0,-4,1,1.35,20)
    for z in [-1,16]:
        col(61.2,0,z-.5,4.25,4,1)
    for x in [61,67,79]:
        for z in [-4,19]:
            col(x-.5,0,z-.5,1,9.5,1)
    por('placa_28',77.5,3.7,6,-90)
    marca('conversa_desenhista',78.7,0,6)
    for i in range(8):
        for z in [-1,16]:
            por('arquivo',61.7+1.08*(i%4),2*(i//4),z,180 if z>0 else 0)
    for x in [70.45,75.55]:
        por('coluna',x,0,19.48)
    por('porta_de_enrolar',73,4,19.88,180)
    col(71,4,19.8,4,3.56,.2)
    por('sinaleiro',73,4.12,19.43)
    for x in [61,67,73,79]:
        por('travessa',x,8.92,7.5,90,(25,1,1))
    animado(s,'papeis_voando',73,2.4,14,17)

    # Galeria em U. Entrada em z=20, viga em z=30, saída em z=60.
    piso(65,20,16,40)
    parede(65,20,40,90)
    parede(81,20,40,-90)
    parede(65,60,16,180)
    for z in [21,29,37,45,53,59]:
        for x in [65.5,80.5]:
            por('coluna',x,0,z)
            col(x-.5,0,z-.5,1,9.5,1)
        animado(s,'luminaria_balanca',73,9.5,z,0,z*.03)
    por('viga',73,1,30)
    col(65,1,29.8,16,.25,.4)
    for x in [69,77]:
        por('corrente',x,1.25,30,0,(1,.78,1))
    piso(65,30,12,2,3.5)
    piso(65,32,3,8,3.5)
    piso(65,40,16,2,3.5)
    for x in range(68,77):
        por('guarda_corpo',x+.5,3.5,30.1)
    for x in range(65,81):
        if x not in (71,72,73,74):
            por('guarda_corpo',x+.5,3.5,40.08)
        if x not in (77,78,79):
            por('guarda_corpo',x+.5,3.5,41.9)
    for z in range(32,40):
        por('guarda_corpo',67.96,3.5,z+.5,90)
    for z in [30.2,41.8]:
        por('travessa',73,3.1,z,0,(16,1,1))
        for x in [66.2,79.8]:
            por('sinaleiro',x,3.53,z)
    for x,z,a in [(67.5,27,0),(78.5,45,180)]:
        por('escada',x,0,z,a)
        # Colisão contínua. A cápsula sobe os degraus sem saltos.
        base,topo=(z-3,z+3) if a==0 else (z+3,z-3)
        lado=1 if a==0 else -1
        face(2,(x-lado,0,base),(x-lado,3.5,topo),(x+lado,3.5,topo),(x+lado,0,base))
    for x in [66.6,79.4]:
        for z in [33,36,50,54]:
            por('mesa',x,0,z,90)
            col(x-.5,0,z-1,1,.89,2)
            por('cadeira',x+(.94 if x<70 else -.94),0,z,90 if x>70 else -90)
            for j in range(2):
                por('pilha_de_papel',x,.89+.422*j,z+.44,7*j)
        por('estante',x,0,23,90 if x<70 else -90)
        col(x-.4,0,22,.8,3.4,2)
    for x,z in [(77,27),(78,27),(78,26),(79,26),(76,32),(76,33),(77,33),(69,47),(70,47)]:
        por('arquivo',x,0,z,180)
        col(x-.5,0,z-.5,1,2,1)
    for x in [68,72,76]:
        animado(s,'papeis_voando',x,2.96,37,64,x*.09)
    for j,(x,y,z) in enumerate([(74,0,35),(73,3.5,41),(71,0,54),(75,0,55)]):
        marca('inimigo_'+str(j+1),x,y,z)
    for j in range(155):
        x=rng.uniform(2,58) if j<60 else rng.uniform(68,78)
        z=rng.uniform(5,12) if j<60 else rng.uniform(-3,58)
        por('folha',x,.002,z,rng.randrange(180))

    fechar('casco')
    s.no('purgatorio-colonly',pecas['casco'][1],'casco')
    s.salvar('purgatorio')


if __name__=='__main__':
    kit()
    caixa(31,0,0,0,16,.25,.4)
    fechar('viga')
    for p in pecas:
        if p.startswith('placa_2') and p!='placa_28':
            continue
        cena=Cena()
        cena.no(p,(0,0,0),p)
        cena.salvar('kit/'+p)
    for p in ['luminaria_balanca','fita_balanca','painel_senha','papeis_voando','corrente_pendurada']:
        cena=Cena()
        animado(cena,p,0,0,0)
        cena.salvar(p)
    mapa()
    if '--abrir' in sys.argv:
        import bpy
        bpy.ops.import_scene.gltf(filepath=str(raiz/'purgatorio.glb'))

"""A12 · Os Corretores do Arquivo, incluindo os gestos em 30 fps.

Blender 4.3.2 em modo de lote:
blender -b --factory-startup --python arte/blender/a12_corretores.py
A malha é desenhada em milímetros, com Z para cima. A exportação passa a metros e Y para cima.
"""

from math import cos, sin, tau, pi, copysign, exp, radians
from pathlib import Path
from random import Random
import sys
import tempfile
import bpy
import numpy as np
from mathutils import Vector, Quaternion

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import heroi_3d as heroi
import protagonista as base
import a8_tecido as tecido

PASTA = Path(__file__).resolve().parents[1] / 'entrada' / 'a12'
T, Q, C = 'tronco', 'quadril', 'cabeca'
X,Y,Z=heroi.X,heroi.Y,heroi.Z
rot, pose, pe = heroi.rot,heroi.pose,heroi.pe

def pino(v,k):
    return copysign(abs(v)**k,v)

def peso(b):
    return {b:1} if isinstance(b,str) else b

def textura(nome,arq):
    # Uma linha por pigmento, mantendo a ordem do atlas do herói.
    casaco='485259' if arq else '495367'
    paleta=[casaco,'272930','79798d','313744','505e69','756e65','1d2027','171622','262732','6c718b','0f1019','8e8c9d','e4d5af','242536','393537','95837a']
    assert len(paleta)==len(heroi.PIGMENTOS)
    r=np.random.default_rng(1024)
    y,x=np.mgrid[0:64,0:1024]
    luz=x/1023
    linhas=[]
    for i,tom in enumerate(paleta):
        pincel=0.21+1.39*luz**1.46
        # Faixas quebradas de sombra, riscos diagonais e trama fina de flanela.
        pincel += np.floor(luz*6)*.017
        for j in range(81):
            u=(x-r.uniform(-30,1040))/r.uniform(9,120)
            v=(y-r.uniform(-5,66)+u*r.uniform(-24,24))/r.uniform(.45,6.5)
            pincel+=(u*u+v*v<1)*r.uniform(-.076,.069)
        pincel*=1+r.normal(0,.024,x.shape)+.019*np.sin(2.57*x+1.37*y)
        tinta=pincel[:,:,None]*np.array(tuple(bytes.fromhex(tom)))
        realce=9 if i in (6,7,10) else 45
        tinta+=realce*np.maximum(0,(luz-.73)/.27)[:,:,None]**2
        linhas.append(np.uint8(np.clip(tinta,3,249)))
    heroi.png(nome,np.vstack(linhas))

class Corte(heroi.Figura):
    volume=base.Modelo.volume
    def __init__(self,arq):
        super().__init__()
        self.arq=arq
        self.r=Random(17 if arq else 42)

    def solido(self,b,cor,secoes,n=16,p=1,irregular=0,suave=True):
        # Raio longitudinal, raio transversal e centros x,y em cada plano z.
        aneis=[];pesos=[]
        for z,rx,ry,*centro in secoes:
            x,y=(centro+[0,0])[:2]
            anel=[]
            for j in range(n):
                a=tau*j/n
                d=irregular*(.59*sin(6*a+.024*z)+.41*sin(4*a-.045*z))
                anel.append(((x+(rx+d)*pino(cos(a),p))*.001,(y+(ry+d)*pino(sin(a),p))*.001,z*.001))
            aneis.append(anel);pesos.append(peso(b(z) if callable(b) else b))
        self.volume(aneis,pesos,cor,() if suave else range(len(secoes)))

    def aro(self,b,cor,x,y,z,rx,ry,h,expo=1,n=16):
        self.solido(b,cor,[(z-h/2,rx-1,ry-1,x,y),(z-h*.29,rx,ry,x,y),(z+h*.29,rx,ry,x,y),(z+h/2,rx-1,ry-1,x,y)],n,expo)

    def rosto(self,b,cor,pontos,inv=False):
        i=len(self.vertices)
        for ponto in pontos:
            self.vertices.append(tuple(q*.001 for q in ponto))
            self.pesos.append(peso(b(ponto[2]) if callable(b) else b))
        f=tuple(range(i,len(self.vertices)))
        self.faces.append(f[::-1] if inv else f);self.superficies.append((cor,False))

    def tubo(self,b,cor,pts,r,n=6):
        caminho=[Vector(v) for v in pts]
        aneis=[]
        for i,v in enumerate(caminho):
            d=(caminho[min(len(pts)-1,i+1)]-caminho[max(0,i-1)]).normalized()
            u=d.orthogonal().normalized() if not i else (u-d*d.dot(u)).normalized()
            t=d.cross(u)
            raio=r[i] if isinstance(r,(tuple,list)) else r
            aneis.append([tuple(.001*(v+raio*(u*cos(k*tau/n)+t*sin(k*tau/n)))) for k in range(n)])
        self.volume(aneis,[peso(b(v[2]) if callable(b) else b) for v in pts],cor)

    def fita(self,b,cor,fn,k=12):
        ini=len(self.vertices)
        for i in range(k+1):
            t=i/k
            for s in [-1,1]:
                pt=fn(t,s)
                self.vertices.append(tuple(.001*q for q in pt))
                self.pesos.append(peso(b(t) if callable(b) else b))
            if i:
                j=ini+2*i
                self.faces.append((j-2,j-1,j+1,j))
                self.superficies.append((cor,True))

    def cabeca(self):
        self.solido(C,'pele',[(1400,56,63,0),(1520,52,53,35),(1630,48,46,52)])
        # Um ovo de carvão fosco, sem olhos, nariz nem orelhas.
        rosto=[(1593,18,21,108),(1604,45,41,83),(1627,61,59,67),(1657,82,72,47),(1693,95,83,39),(1737,103,92,36),(1775,102,91,30),(1802,98,85,21),(1826,86,74,11),(1843,66,54,5),(1850,30,25,4)]
        self.solido(C,'rosto',rosto,30,.86)
        # A nuca é feita de camadas de papel carbono, como fichas grudadas no cabelo.
        for i in range(13):
            t=(i-6)/6
            y=79*t
            z=1899-64*t*t
            x=64-16*abs(t)
            def mecha(u,s):
                a=.16+2.47*u
                return (x+29-176*u-13*t+8*sin(5*u),y*(.85+.14*sin(a))+(11-7*u)*s,z-56+53*sin(a)-113*u**3+7*cos(i*7)*u-3*s)
            self.fita(C,'cabelo' if i%4 else 'punho',mecha,12)
        # Volume penteado que sustenta o topo e separa os perfis.
        self.solido(C,'cabelo',[(1710,42,61,-28),(1790,98,88,11),(1836,105,72,2),(1872,85,46,-12),(1895,38,22,-17),(1900,6,7,-23)],22,.9)
        for i in range(43):
            lado=(-1)**i
            y=self.r.uniform(0,85)*lado
            h=1840+self.r.uniform(-15,45)-.008*y*y
            dx=self.r.uniform(120,245)
            dz=self.r.uniform(40,220)
            self.fita(C,'tinta' if i%6 else 'reflexo',lambda u,s:(24-dx*u,y*(.93+.38*sin(u*3))+s*(.32+2*sin(pi*u)),h+12*sin(8*u+i)-dz*u*u+s*.85),11)
        for s in [-1,1]:
            for i in range(5):
                self.fita(C,'cabelo' if i!=3 else 'tinta',lambda t,q:(100-191*t-7*i, s*(66+24*sin(pi*t)-4*t)+q*5,1809+15*i-105*t**2+q*11),11)

    def tronco(self):
        arch=self.arq
        def c(z):return tecido.peso(Q,T,(z-897)/181)
        ombro=198 if arch else 228
        self.solido(c,'casaco',[(824,131,186,-22),(843,132,183,-19),(919,126,165,-13),(980,121,152,-7),(1015,119,145,-7),(1040,112,141,-3),(1090,108,138,1),(1150,107,143,1),(1221,120,169,0),(1305,134,189,0),(1360,124,ombro,-6),(1408,94,ombro,-14),(1437,81,167,-19),(1460,72,98,-21)],28,.79,4.5)
        # Colarinho, peitilho e gravata de papel dobrado.
        self.solido(T,'po',[(1402,75,104),(1462,77,88,6),(1501,74,82,15)],22,.87)
        self.solido(T,'punho',[(1482,74,86,15),(1495,79,87,16),(1511,75,80,19)],24)
        self.rosto(T,'po',[(126,117,1419),(99,84,1485),(99,-84,1485),(126,-117,1419),(145,-9,1192)],True)
        self.rosto(T,'cachecol',[(151,0,1139),(151,28,1200),(149,13,1409),(149,-13,1409),(151,-28,1200)])
        self.solido(T,'fio',[(1384,13,9,147),(1417,23,32,143),(1430,14,29,137)],8,.69)
        for s in [-1,1]:
            def placa(cor,pts):
                self.rosto(T,cor,[(x,y*s,z) for x,y,z in pts],s<0)
            placa('pesponto',[(99,5,1488),(100,98,1447),(149,39,1364)])
            placa('punho',[(114,68,1504),(54,172,1470),(110,175,1369),(142,65,1367)])
            placa('cachecol' if arch else 'pesponto',[(149,45,1388),(110,175,1369),(85,205,1320),(119,127,1228),(134,28,1100),(152,20,1140)])
            placa('punho',[(154,27,1142),(154,37,1376),(146,54,1352)])
            self.tubo(T,'reflexo',[(114,68*s,1504),(142,52*s,1392),(153,33*s,1250),(136,22*s,1105)],1.8,4)
            self.tubo(c,'punho',[(137,33*s,1110),(115,46*s,1030),(118,39*s,949),(113,49*s,830)],3.5,5)
            # Bolsos aplicados e fileiras de botões.
            self.tubo(c,'punho',[(114,54*s,988),(104,93*s,969),(69,142*s,949)],9,6)
            self.tubo(c,'pesponto',[(117,55*s,996),(107,93*s,977),(72,142*s,957)],1.6,4)
            for z in [904,983,1062,1141]:
                x=112 if z<1060 else 108
                self.tubo(c,'metal',[(x-5,60*s,z),(x+12,60*s,z)],11,10)
                self.tubo(c,'tinta',[(x+12,60*s,z),(x+15,60*s,z)],7,9)
            # Ombreiras dobradas sobre a gola. Fitas de grafite saem da costura posterior.
            a=ombro
            for i in range(3):
                b=a-24-12*i;d=24*i
                placa('casaco' if i!=2 else 'pesponto',[(54,88,1458-d),(4,b+82,1494-d),(60,b+53,1419-d),(105,b-18,1377-d)])
                placa('punho' if i==1 else 'casaco',[(4,b+82,1494-d),(-109,b+51,1432-d),(-92,101,1437-d),(54,88,1458-d)])
                self.tubo(T,'reflexo',[(81,91*s,1432-d),(4,(b+82)*s,1494-d),(-108,(b+51)*s,1432-d)],1.85,4)
            self.tubo(c,'punho',[(-98,108*s,1427),(-136,84*s,1312),(-106,60*s,1112),(-121,67*s,983),(-134,84*s,839)],3.2,5)
            for i in range(25):
                dx=self.r.uniform(133,349);dy=self.r.uniform(-32,102);dz=self.r.uniform(-8,245); y=self.r.uniform(124,226);z=self.r.uniform(1290,1449)
                self.fita(T,'tinta' if i%8 else 'reflexo',lambda u,q:(-66-dx*u,s*(y+dy*u+19*sin(6*u+i))+q*1.2,z-dz*u**1.7+14*sin(4*u+i)+q*(1+2.3*sin(pi*u))),10)
        # Crachá com alfinete e um retângulo de papel sem nome.
        self.rosto(T,'punho',[(154,63,1225),(129,143,1231),(127,140,1288),(152,60,1282)])
        self.rosto(T,'risco',[(156,66,1230),(133,137,1236),(131,136,1282),(155,64,1276)])
        self.tubo(T,'metal',[(141,96,1270),(141,94,1296)],5)
        # Fraque rasgado e abas que se desfazem para trás.
        for s in [-1,1]:
            for i in range(15):
                a=.6+.175*i
                l=self.r.uniform(194,367)+(110 if arch else 0)
                def aba(t,q):
                    ang=a+q*(.071+.049*(1-t))
                    return (-29+137*cos(ang)-t*t*(74-140*cos(ang)),s*(180+76*t)*sin(ang),916-l*t+q*t*41)
                self.fita(lambda t:tecido.peso(Q,'cachecol',t*.38),'casaco' if i%4 else 'punho',aba,7)
            for i in range(39):
                y=self.r.uniform(8,174);z=self.r.uniform(763,925)
                dx=self.r.uniform(180,392);dy=self.r.uniform(5,160);dz=self.r.uniform(140,474)
                self.fita(lambda t:tecido.peso(Q,'cachecol',t*.49),'reflexo' if i%9==0 else 'tinta',lambda u,q:(-84-dx*u**1.5,s*(y+dy*u+18*sin(9*u+i))+q*1.6,z-dz*u+14*sin(9*u+i)+q*(.4+3.8*sin(pi*u))),11)

    def perna(self,l,s):
        c,j,f=['%s_%s'%(n,l) for n in ['coxa','canela','pe']]
        def w(z):
            return tecido.peso(j,c,(z-422)/190) if z<760 else tecido.peso(c,Q,(z-820)/145)
        perfil=[(105,-9,58,62),(131,-8,66,69),(146,-6,70,68),(156,-14,66,69),(165,-12,61,65),(183,-13,68,70),(209,-11,63,68),(232,-12,61,61),(276,-14,53,58),(316,-11,57,64),(414,6,64,63),(449,8,68,67),(477,16,63,66),(505,26,75,72),(529,26,69,63),(540,27,73,71),(559,19,70,64),(583,12,80,71),(606,21,78,71),(633,17,79,69),(738,0,84,74),(780,-4,90,77),(849,-9,96,84),(901,-9,97,86),(947,-14,88,76)]
        self.solido(w,'calca',[(z,a,b,x,86*s) for z,x,a,b in perfil],18,.86,5)
        for k in [-1,1]:
            self.tubo(w,'pesponto' if k>0 else 'punho',[(x+9*k,s*(86+b),z) for z,x,a,b in perfil],1.8,4)
        self.tubo(w,'punho',[(x+a+1,85*s,z) for z,x,a,b in perfil],2.35,4)
        for z in [116,130]:self.aro(j,'punho',-8,86*s,z,68,69,9,.89)
        # Sapato social de bico fino, sola em duas peças e ilhoses.
        self.solido(f,'tinta',[(0,123,58,54,86*s),(8,129,61,59,86*s),(29,129,61,59,86*s)],22,.75)
        self.aro(f,'couro',59,86*s,27,132,64,8,.74,22)
        self.solido(f,'sapato',[(26,126,61,60,86*s),(47,123,59,58,86*s),(59,121,59,55,86*s),(72,102,58,39,86*s),(88,78,56,16,86*s),(125,56,52,1,86*s),(172,49,45,0,86*s)],22,.82)
        for i in range(5):
            x=54+9*i
            for k in [-1,1]:
                self.tubo(f,'pesponto',[(x,86*s-29,99-4*i),(x+3,86*s,113-5*i),(x+7,86*s+29,99-4*i+k*2)],2.5,4)
        self.tubo(f,'couro',[(145,86*s-48,44),(133,86*s-29,69),(130,86*s,75),(133,86*s+29,69),(145,86*s+48,44)],2.9,5)

    def braco(self,l,s):
        b,f,m=['%s_%s'%(n,l) for n in ['braco','antebraco','mao']]
        def w(z):
            return tecido.peso(f,b,(z-1044)/146) if z<1320 else tecido.peso(b,T,(z-1350)/108)
        y=222*s
        perfil=[(874,44,44,1),(898,51,49,2),(931,58,56,1),(983,63,61,-6),(1039,77,71,-17),(1061,75,69,-26),(1081,66,68,-28),(1098,80,72,-28),(1120,76,69,-29),(1136,71,66,-31),(1152,74,73,-25),(1164,82,79,-28),(1185,74,71,-22),(1201,83,76,-24),(1223,77,70,-27),(1283,77,71,-25),(1325,87,80,-21),(1363,89,76,-20),(1392,78,67,-13),(1421,55,49,-11),(1436,26,21,-9)]
        self.solido(w,'casaco',[(z,a,h,x,y) for z,a,h,x in perfil],18,.87,5)
        self.tubo(w,'punho',[(x,y+s*h,z) for z,a,h,x in perfil],2,5)
        # Manga de proteção e presilhas nos dois pulsos.
        self.solido(f,'punho',[(850,43,42,-4,y),(887,57,56,0,y),(910,54,54,0,y),(935,61,63,1,y),(976,68,66,-4,y),(998,74,68,-11,y),(1027,80,76,-15,y),(1048,86,80,-18,y),(1056,79,76,-19,y)],17,.93,4)
        for z,k,x in [(858,51,-2),(881,57,-2),(1018,84,-13),(1040,88,-16),(1253,86,-26)]:
            bb=f if z<1100 else b
            self.aro(bb,'pesponto' if z==858 else 'couro',x,y,z,k,k,16,.97)
            self.aro(bb,'metal',x,y,z+6,k+1,k+1,4,.97)
            self.tubo(bb,'metal',[(x,y+k*s-4*s,z),(x,y+(k+5)*s,z)],6,7)
        self.aro(f,'po',-3,y,848,47,45,18)
        self.solido(m,'pele',[(751,29,23,8,y),(773,48,26,3,y),(793,48,24,1,y),(813,40,20,-2,y),(867,34,22,-2,y),(884,31,20,-4,y)],14,.8)
        for i in range(4):
            x=i*22-32
            if l=='e':
                pts=[(x,y,778),(x+3,y+4,747),(x-2,y-7,708+7*(i-2)**2),(x-7,y-19,693+9*(i-2)**2)]
            else:
                pts=[(x,y,798),(x+4,y-4,771),(x+2,y+8,751),(x,y+41,753),(x-4,y+58,779)]
            self.tubo(m,'pele',pts,[11]*(len(pts)-1)+[7],7)
        self.tubo(m,'pele',[(24,y,813),(48,y-10*s,794),(53,y-19*s,771),(46,y-34*s,757)], [16,15,13,9],8)
        for i in range(21):
            dx=self.r.uniform(72,168);dy=self.r.uniform(0,79);dz=self.r.uniform(66,174)
            self.fita(f,'tinta' if i%4 else 'pesponto',lambda u,k:(-44-u*dx,y+s*(51+u*dy+12*sin(7*u+i))+k*.66,1026-dz*u+k*(.7+1.4*sin(pi*u))+8*sin(5*u+i)),8)

    def carimbo(self):
        b='mao_d';y=-192
        def torno(c,pts,n=24):
            self.solido(b,c,[(z,r,r,0,y) for z,r in pts],n)
        torno('tinta',[(174,22),(676,22),(752,19),(834,19),(892,21)])
        torno('couro',[(210,67),(229,63),(247,48),(268,32),(322,26),(630,26),(690,33),(711,26)])
        torno('couro',[(826,21),(861,31),(880,49),(911,54),(940,44),(958,17)])
        for z,r,h,c in [(238,61,11,'metal'),(261,44,17,'metal'),(305,33,8,'metal'),(630,32,13,'metal'),(654,36,7,'po'),(703,33,17,'metal'),(851,32,13,'metal'),(892,54,5,'po')]:
            self.aro(b,c,0,y,z,r,r,h)
        # Coroa frisada, duas bandas gastas de marfim e base com selo em relevo.
        torno('punho',[(99,159),(113,172),(180,174),(197,164),(205,105),(221,73),(225,31)],36)
        for z,r,h,c in [(99,166,16,'tinta'),(111,174,12,'metal'),(139,181,48,'risco'),(161,184,8,'metal'),(181,175,21,'risco'),(200,159,11,'metal'),(211,101,11,'po')]:
            self.aro(b,c,0,y,z,r,r,h,1,36)
        for i in range(24):
            a=i*tau/24
            self.tubo(b,'metal',[(181*cos(a),y+181*sin(a),126),(182*cos(a),y+182*sin(a),150)],5,5)
            if i%2==0:
                self.tubo(b,'metal',[(36*cos(a),y+36*sin(a),274),(72*cos(a),y+72*sin(a),226),(135*cos(a),y+135*sin(a),201)],[6,10,12],6)
        for r,c in [(144,'po'),(120,'risco'),(66,'po')]:
            self.tubo(b,c,[(r*cos(i*tau/32),y+r*sin(i*tau/32),90) for i in range(33)],6,6)
        for s in [-1,1]:
            self.tubo(b,'risco',[(-51, y-92*s,88),(-42,y+19*s,88),(51,y+92*s,88)],9,5)

    def pastas(self):
        # Pastas apertadas no flanco esquerdo. Folhas soltas capturam o gesto de lançar.
        for i in range(7):
            y=174+14*i
            z=1177+16*sin(7.4*i)
            x=61+7.6*i
            def capa(py,col,aba=0):
                self.rosto(T,col,[(x-177,py,z-127),(x+173,py,z-120),(x+175,py,z+132),(x-172,py,z+123)])
                if aba:
                    self.rosto(T,col,[(x-71,py,z+116),(x+107,py,z+120),(x+96,py,z+147),(x-66,py,z+152)])
            capa(y,'cachecol')
            capa(y+11,'fio' if i%2 else 'metal',1)
            self.solido(T,'po',[(z-119,161,4,x,y+5.5),(z+120,164,4,x,y+5.5)],12,.19)
            self.tubo(T,'punho',[(x+174,y,z-120),(x+174,y+11,z-120),(x+175,y+11,z+132)],3,5)
        for xx in (10,207):
            self.tubo(T,'punho',[(xx,175,1326),(xx,270,1326),(xx,270,1048),(xx,175,1048)],6,5)
        for i in range(3):
            def folha(t,k):
                return (-16+262*t,-196+i*3+k*(51+34*t),782+17*sin(pi*t*1.24+i)+i*7+12*k*t)
            self.fita('mao_d','po' if i!=2 else 'risco',folha)
        for j in range(3,11):
            z=793+11*sin(j/11*pi*1.24+2)
            self.tubo('mao_d','fio',[(18*j,-215,z),(18*j,-157,z+6)],1,4)

    def criar(self,rig,nome):
        self.cabeca();self.tronco()
        for l,s in base.LADOS.items():
            self.perna(l,s);self.braco(l,s)
        if self.arq:self.pastas()
        else:self.carimbo()
        assert len(self.vertices)==len(self.pesos) and len(self.faces)==len(self.superficies)
        mesh=bpy.data.meshes.new(nome)
        mesh.from_pydata(self.vertices,[],self.faces)
        mesh.polygons.foreach_set('use_smooth',np.array([s for _,s in self.superficies],dtype=bool))
        mesh.update()
        mesh.calc_loop_triangles()
        print(nome,len(mesh.loop_triangles),'triângulos',flush=True)
        assert len(mesh.loop_triangles)<=40000
        self.pintar(mesh)
        obj=bpy.data.objects.new(nome,mesh)
        bpy.context.collection.objects.link(obj)
        grupos={o.name:obj.vertex_groups.new(name=o.name) for o in rig.data.bones}
        for i,pesos in enumerate(self.pesos):
            for o,k in pesos.items():
                if k>0:grupos[o].add([i],k,'REPLACE')
        obj.parent=rig
        obj.modifiers.new('esqueleto','ARMATURE').object=rig
        mat=base.material('papel_carbono','ffffff')
        mat.use_backface_culling=False
        tree=mat.node_tree
        tex=tree.nodes.new('ShaderNodeTexImage')
        with tempfile.TemporaryDirectory() as tmp:
            f=Path(tmp)/(nome+'.png')
            textura(f,self.arq)
            tex.image=bpy.data.images.load(str(f))
            tex.image.pack()
        tree.links.new(tex.outputs[0],tree.nodes['Principled BSDF'].inputs['Base Color'])
        mesh.materials.append(mat)
        return obj

def esqueleto():
    rig=base.rig()
    bpy.ops.object.mode_set(mode='EDIT')
    bs=rig.data.edit_bones
    for s,l in [(1,'e'),(-1,'d')]:
        pontos=[(-.015,.216*s,1.383),(-.028,.222*s,1.115),(-.003,.222*s,.866),(.013,.222*s,.77)]
        for i,n in enumerate(['braco','antebraco','mao']):
            b=bs[n+'_'+l]
            b.head=pontos[i];b.tail=pontos[i+1]
    bs['cabeca'].head=(.023,0,1.485)
    bpy.ops.object.mode_set(mode='OBJECT')
    return rig

def gesto(*args,pulso=-37,inclinacao=-17,**kwargs):
    return np.r_[pose(*args,**kwargs),[pulso,inclinacao]]

def ciclo(modo,t,arq):
    a=tau*t
    f=sin(a)
    preso=(-9,90,26)
    if modo=='parado':
        return gesto(.901+.006*f,11+1.6*cos(a),-4+6*f,-2+1.3*cos(a),
            preso if arq else (-16-6*f,24,15+4*sin(2*a)),
            (-6+5*f,28+3*f,22) if arq else (-5+4*f,42+4*f,21),
            olhar=9-7*cos(a),bacia=-3*f,desloc=.013*f,
            pano=2+3*f,vento=7*cos(a),ponta=2,pulso=-32+6*f if not arq else -9+4*f,inclinacao=-17+2*f)
    if modo=='atordoado':
        return gesto(.823+.02*sin(a*2),28-9*f,-5+23*f,16*cos(a),
            preso if arq else (12*f,18+12*cos(a),32+18*f),
            (10*f,24+8*f,46+25*cos(a)),olhar=15+16*sin(2*a),desloc=-.052*cos(a),pano=12*f,vento=-26*f,pulso=-44+23*f,inclinacao=-35)
    if modo=='no_ar':
        return gesto(.884+.025*cos(a),-28+9*f,17+22*f,9*cos(a),
            (-13,48+17*f,47) if arq else (34-19*f,18,81+13*cos(a)),
            (14+16*f,32,75+8*f),pe(.27,.28,.28+.087*f,47),pe(-.25,-.15,.15-.041*f,36),
            olhar=-26+11*cos(a),bacia=19*f,vento=-28*f,pano=31+12*cos(a),pulso=-18-22*f,inclinacao=-47)
    mov='andar_lado_'+modo[-1] if modo.startswith('rodear') else 'andar'
    p=heroi.ciclo(t,mov)
    p[4:7]=preso if arq else (-14+34*cos(a),24+9*f,21+6*f)
    p[7:10]=(-13-16*cos(a),38+9*f,22-5*f)
    p[18:21]=[7+7*sin(2*a),-8*f,2*cos(a)]
    return np.r_[p,[-19+12*f if arq else -34-13*cos(a),-28+6*f]]

def clipes(arq):
    for nome,n in [('parado',60),('andar',30),('rodear_e',30),('rodear_d',30),('no_ar',20),('atordoado',40)]:
        yield nome,True,[ciclo(nome,(i%n)/n,arq) for i in range(n+1)]
    inicio=ciclo('parado',0,arq)
    flutuar=ciclo('no_ar',0,arq)
    def acao(e,d,h,f,g,l,pu,inc=-21,ol=0,**kw):
        return gesto(h,f,g,l,(-10,81,28) if arq else e,d,pulso=pu,inclinacao=inc,olhar=ol,pano=9+f*.19,vento=-g*.5,bacia=g*.27,**kw)
    # Recuo curto, preparação ampla e uma suspensão clara antes da batida.
    carga=acao((13,41,21),(-34,61,44),.779,32,-31,-8,-65,ol=6,desloc=-.045)
    abrir=acao((51,11,24),(18,79,53),.857,6,-44,4,-121,-50,-14)
    alto=acao((70,12,40),(122,65,43),.909,-13,-27,9,-172,-15,-12)
    aviso=acao((59,20,49),(119,70,37),.92,-11,-25,8,-178,-14,-14)
    frente=acao((-27,4,62),(77,14,35),.795,29,6,2,-83,-17,0)
    bater=acao((-59,17,50),(31,45,26),.648,50,32,-13,-3,-8,14,desloc=-.069)
    fim=acao((-63,21,36),(28,52,27),.675,48,31,-9,-12,-11,15,desloc=-.048)
    cansado=acao((-25,21,23),(13,36,28),.709,43,19,-6,-25,-21,19)
    if arq:
        abrir=acao(None,(-49,39,67),.835,11,-39,12,-63,-56)
        alto=acao(None,(47,102,61),.896,-14,-36,8,-68,-63,-13)
        aviso=acao(None,(54,99,55),.902,-12,-36,8,-65,-66,-13)
        frente=acao(None,(79,34,55),.829,14,17,-5,-29,-42,-8)
        bater=acao(None,(76,6,12),.81,23,27,-4,17,-9,0)
        fim=acao(None,(50,27,12),.818,28,31,-7,24,9,18)
        cansado=acao(None,(24,15,28),.796,28,15,-4,12,-14,16)
        yield 'arremesso',False,list(heroi.transicao([(0,aviso),(.28,alto),(.56,frente),(.68,bater),(.85,fim),(1,inicio)],16))
    recuo=acao((-21,49,45),(-38,21,78),.853,-29,-32,-17,-66,-82,-18,desloc=-.048)
    tonto=acao((19,31,51),(-31,52,42),.813,13,16,14,-49,-43,11)
    suspenso=gesto(.88,-26,104,-14,(-22,20,57),(-38,23,66),pe(-.33,.1,.28,66),pe(.18,-.21,.46,46),pano=48,vento=-49,bacia=89,pulso=-12,inclinacao=-72,olhar=-16)
    giro=gesto(.924,-8,239,-12,(-25,46,59),(40,13,73),pe(-.09,-.28,.36,23),pe(.3,.17,.31,62),pano=40,vento=42,bacia=242,pulso=-44,inclinacao=-73,olhar=7)
    voo=flutuar.copy()
    voo[[2,23]]+=360
    torso=acao((32,12,51),(27,17,56),.774,24,12,15,-64,-46,13)
    queda=acao((47,32,16),(37,26,42),.426,46,-22,-7,-50,-35,27)
    cair=acao((42,24,22),(34,26,49),.473,35,-8,-13,-54,-47,19)
    despedida=gesto(.91,-13,25,2,(2,37,67),(21,17,75),pano=-14,vento=12,bacia=21,pulso=-16,inclinacao=-62,olhar=-31)
    sumir=gesto(.919,-34,-48,-8,(49,12,93),(67,14,91),pano=43,vento=66,bacia=-33,pulso=-61,inclinacao=-50,olhar=-14)
    for nome,n,secoes in [
        ('aviso',18,[(0,inicio),(.19,carga),(.46,abrir),(.79,alto),(1,aviso)]),
        ('golpe',10,[(0,aviso),(.23,alto),(.51,frente),(.69,bater),(.88,fim),(1,fim)]),
        ('recuperar',20,[(0,fim),(.34,cansado),(.69,.23*cansado+.77*inicio),(1,inicio)]),
        ('dano',8,[(0,inicio),(.35,recuo),(.65,tonto),(1,inicio)]),
        ('lancado',12,[(0,inicio),(.2,recuo),(.47,suspenso),(.72,giro),(1,voo)]),
        ('cair',20,[(0,flutuar),(.27,torso),(.45,queda),(.58,cair),(.79,cansado),(1,inicio)]),
        ('morrer',30,[(0,inicio),(.21,recuo),(.52,despedida),(.84,sumir),(1,sumir)])]:
        yield nome,False,list(heroi.transicao(secoes,n))

def animar(rig,arq):
    dados=rig.animation_data_create()
    for nome,laco,amostras in clipes(arq):
        for b in rig.pose.bones:
            b.matrix_basis=Quaternion().to_matrix().to_4x4()
        acao=bpy.data.actions.new(nome)
        acao.use_fake_user=True
        acao.use_cyclic=laco
        dados.action=acao
        for k,p in enumerate(amostras):
            heroi.colocar(rig,k,p[:25])
            # O carimbo permanece legível quando o cotovelo vira.
            canal=rig.pose.bones['mao_d']
            eixo=rig.data.bones['mao_d'].matrix_local.to_quaternion()
            braco=rot(Z,p[2]*.74) @ rot(X,-p[9]) @ rot(Y,-p[7]-p[8])
            alvo=rot(Z,p[2]*.62) @ rot(X,p[26]) @ rot(Y,p[25])
            q=eixo.inverted() @ braco.inverted() @ alvo @ eixo
            if k and q.dot(ultimo)<0:q.negate()
            ultimo=q.copy()
            canal.rotation_quaternion=q
            canal.keyframe_insert('rotation_quaternion',frame=k,group='mao_d')
            if nome=='morrer':
                # A perda de volume avança da sola à cabeça. Fios dos ombros e da nuca são os últimos a sumir.
                for b in rig.pose.bones:
                    a,fim={'pe':(1,7),'canela':(4,11),'coxa':(8,15),'mao':(11,17),'antebraco':(13,20),'braco':(16,23),'tronco':(21,29),'cabeca':(25,30),'quadril':(20,30),'cachecol':(15,27),'ponta':(15,24)}[b.name.split('_')[0]]
                    r=1-.987*tecido.suave((k-a)/(fim-a))
                    if b.name=='quadril':
                        b.location.y+=.68*(1-r)
                        b.keyframe_insert('location',frame=k,group=b.name)
                        if k==30:r=.00001
                    b.scale=(r,r,r)
                    b.keyframe_insert('scale',frame=k,group=b.name)
        for curva in acao.fcurves:
            for chave in curva.keyframe_points:chave.interpolation='LINEAR'
    dados.action=None
    for b in rig.pose.bones:b.matrix_basis=Quaternion().to_matrix().to_4x4()
    bpy.context.view_layer.update()

def criar(nome,arq):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cena=bpy.context.scene
    cena.render.fps=30
    cena.frame_start=0
    rig=esqueleto()
    obj=Corte(arq).criar(rig,nome)
    animar(rig,arq)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active=rig
    bpy.ops.export_scene.gltf(filepath=str(PASTA/(nome+'.glb')),export_format='GLB',use_selection=True,export_yup=True,export_animations=True,export_animation_mode='ACTIONS',export_force_sampling=False,export_optimize_animation_size=False)

if __name__=='__main__':
    PASTA.mkdir(parents=True,exist_ok=True)
    criar('corretor',False)
    criar('arquivista',True)

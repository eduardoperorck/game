"""Mão da lembrança. Blender 4.3, sem dependências externas.

Palma para baixo, dedos apontando em +X. A raiz fica no alvo, ao nível
do chão. A descida inteira pertence ao osso da palma, em 14/30 segundos.
"""

from pathlib import Path
from tempfile import TemporaryDirectory
from math import sin, cos, pi, tau, copysign, radians
import random
import sys

import bpy
import numpy as np
from mathutils import Vector, Euler

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from heroi_3d import png, base

PASTA = Path(__file__).resolve().parents[1] / "entrada/a10/efeitos/magias"
# O papel recebe cinco tintas, uma das quais ainda retém a luz.
CORES = ("e3cfac", "a38870", "f6ebcf", "504453", "211d2d", "e1a958", "7f4a47", "a29bae")
PAPEL, DOBRA, OSSO, GRAFITE, NANQUIM, OURO, SELO, CINZA = range(len(CORES))


def papel(caminho):
    cores = np.stack([np.array(list(bytes.fromhex(t))) for t in CORES])
    amostras = []
    gen = np.random.default_rng(234)
    y, x = np.mgrid[0:128, 0:1024]
    luz = .36 + .73 * (x / 1024) ** 1.36
    for i, cor in enumerate(cores):
        ranhura = np.zeros_like(luz)
        for _ in range(230):
            dx = x - gen.uniform(-20, 1050)
            dy = y - gen.uniform(0, 128)
            a = dx / gen.uniform(6, 59)
            b = (dy - dx * gen.uniform(-.65, .40)) / gen.uniform(.35, 6)
            ranhura += (a*a+b*b < 1) * gen.uniform(-.085, .1)
        energia = luz + ranhura + gen.normal(0,.037,luz.shape)
        if i in (PAPEL, DOBRA, OSSO, CINZA):
            energia[(y % 13) == 5] *= .87
            energia[(x % 240 == 172) & (y > 16)] *= .78
        if i == OURO:
            energia += .105
        tinta = energia[:,:,None] * cor
        amostras.append(np.clip(tinta,1,254).astype("uint8"))
    png(caminho,np.vstack(amostras))


class Oficina:
    def __init__(self):
        self.pontos, self.faces, self.dados, self.grupos = [], [], [], []
        self.osso = 'palma'
        self.juntas = {'origem': ((0,0,0),None), 'palma': ((0,0,.28),'origem')}
        self.r = random.Random(802)

    def faixa(self, aneis, cor, liso=False, fechar=False, ciclico=False):
        n=len(aneis[0])
        i=len(self.pontos)
        def f(ids, c):
            self.faces.append(tuple(ids))
            self.dados.append((c, liso))
        for a, anel in enumerate(aneis):
            self.pontos.extend(anel)
            self.grupos.extend([self.osso]*n)
            if a==0 and fechar:
                f(reversed(range(i,i+n)),cor)
            if a:
                for k in range(n if ciclico else n-1):
                    j,k2=i+k,i+(k+1)%n
                    f((j-n,k2-n,k2,j), cor)
            i+=n
        if fechar:
            f(range(i-n,i),cor)

    def fita(self, centros, raios, c, eixo=(0,0,1), n=0, liso=True):
        pts=list(map(Vector,centros))
        aneis=[]
        u=Vector(eixo)
        for i,p in enumerate(pts):
            d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
            v=d.cross(u)
            if v.length<.001:
                v=d.orthogonal()
            v.normalize()
            u=v.cross(d)
            r=raios[i] if isinstance(raios,list) else raios
            a,b=r if isinstance(r,tuple) else (r,r)
            if n:
                anel=[p+u*(a*cos(tau*j/n))+v*(b*sin(tau*j/n)) for j in range(n)]
            else:
                anel=[p-u*a,p+u*a]
            aneis.append(anel)
        self.faixa(aneis,c,liso,bool(n),bool(n))

    def ponta(self, p, t, c, esp=.008):
        a,b,d,e=(Vector(x) for x in p)
        pts=[]
        for j in range(t+1):
            u=j/t
            pts.append(a*(1-u)**3+b*(3*u*(1-u)**2)+d*(3*(1-u)*u*u)+e*u**3)
        # Em seção triangular para o fio continuar legível de perfil.
        self.fita(pts,[esp*(1-.96*j/t) for j in range(t+1)],c,n=3)

    def texturizar(self,m):
        m.update()
        v=np.array(self.pontos)
        luz=np.array([-.42, -.54, .71])
        ids=np.empty(len(m.loops),dtype='i')
        m.loops.foreach_get("vertex_index",ids)
        n=np.empty((len(m.vertices),3),dtype='f')
        m.vertices.foreach_get("normal",n.ravel())
        q=np.empty((len(m.polygons),3),dtype='f')
        m.polygons.foreach_get("normal",q.ravel())
        k=np.repeat(np.arange(len(self.faces)),[len(f) for f in self.faces])
        tom=np.array([c for c,_ in self.dados])[k]
        x,y,z=v[ids].T
        estria=.16*np.sin(19*y+7*z+13*x)+.14*np.sin(34*y-19*x+7*z)+.05*np.sin(87*z+87*x)
        energia=.51+.26*(n[ids]@luz)+.16*(q[k]@luz)+.20*estria
        energia+=.045*np.sign(np.sin(8.3*x+3.1*y+np.sin(7*z)))
        energia+=.12*(tom==OURO)-.09*(tom==NANQUIM)
        energia+=.08*(tom==OSSO)-.08*(tom==DOBRA)
        uv=np.stack([np.clip(energia,.013,.985),1-(tom+.5+estria)/8],axis=1)
        m.uv_layers.new(name="fibra").data.foreach_set("uv",np.ascontiguousarray(uv,dtype='f').ravel())


def forma(o):
    # Os cinco dedos são rolos articulados. As superfícies do dorso se
    # sobrepõem como folhas de protocolo dobradas na direção dos tendões.
    aneis=[]
    for x,larg,alt,h in [
        (-1.31,.38,.45,.11),(-1.25,.55,.39,.22),(-1.07,.61,.34,.27),
        (-.81,.68,.33,.28),(-.59,.83,.32,.28),(-.39,.95,.315,.31),
        (-.02,1.02,.317,.28),(.24,1.035,.304,.254),(.55,1.008,.273,.251),
        (.75,.98,.255,.234),(.847,.91,.243,.155),(.90,.78,.23,.096)]:
        anel=[]
        for j in range(24):
            b=tau*j/24
            u=copysign(abs(cos(b))**.75,cos(b))
            v=copysign(abs(sin(b))**.78,sin(b))
            anel.append((x-.12*u*u,larg*u,alt+h*v+.041*v*(1-u*u)))
        aneis.append(anel)
    o.faixa(aneis,DOBRA,True,True,True)
    for j in range(7):
        t=(j-3)/3
        pts=[(-1.225,.43*t,.563),(-1.01,.57*t,.643),(-.48,.82*t,.669),(-.087,.9*t,.637),
             (.42,.85*t,.571),(.729,.794*t,.518),(.862,.773*t,.418)]
        pts=[(x-.14*t*t,y,z-.094*t*t+.011*sin(3*j+7*x)) for x,y,z in pts]
        o.fita(pts,[(.063,a) for a in [.11,.13,.178,.19,.168,.158,.103]],PAPEL if j%3 else OSSO,n=8)
        o.fita([(x,y-.083,z+.05) for x,y,z in pts],[.004,.01,.014,.008,.01,.016,.003],GRAFITE,n=4)

    # Coordenadas na palma direita da pintura, polegar afastado no plano radial.
    dedos=[
      ('minimo',(.67,.779,.264),1.12,.441,.196),
      ('anelar',(.791,.286,.281),1.44,.25,.226),
      ('medio',(.82,-.204,.28),1.60,-.14,.239),
      ('indicador',(.736,-.696,.306),1.50,-.414,.241),
      ('polegar',(-.59,-.65,.263),1.135,-1.115,.257),
    ]
    for i,(nome,(x,y,z),l,a,r) in enumerate(dedos):
        def centro(t):
            extra = sin(pi*t) if i==4 else 0
            return Vector((x+l*t-.19*extra, y+a*t-.205*extra,
                           z+.018*sin(2*pi*t)-.092*t+.021*sin(t*3*pi)))
        o.juntas[nome]=(centro(0),'palma')
        for j,(comeco,fim) in enumerate([(-.16,.366),(.328,.694),(.646,.991)]):
            if j==2:
                o.juntas[nome+'_ponta']=(centro(comeco),nome)
                o.osso=nome+'_ponta'
            else:
                o.osso=nome
            ts=[comeco+(fim-comeco)*t for t in (0,.09,.22,.77,.928,1)]
            pts=[centro(t) for t in ts]
            rs=[r*k*(1-.235*t) for t,k in zip(ts,(.79,1,1,.94,.918,.76))]
            if j==2:
                rs[-1]*=.51
                rs[-2]*=.85
            o.fita(pts,[(R*.96,R) for R in rs],PAPEL,n=12)
            # Bainha da folha e vinco em nanquim.
            for k,d,cor in [(1,.031,OURO if j==1 else GRAFITE),(2,.025,OSSO)]:
                ar=rs[k]*1.035
                u=ts[k]
                o.fita([centro(u-d),centro(u),centro(u+d*.45)],
                       [(ar*.951,ar),(ar*.972,ar*1.01),(ar*.946,ar*.985)],cor,n=12)
            topo=[p+Vector((0,0,.95*R)) for p,R in zip(pts,rs)]
            o.fita(topo,[(.031,.58*R) for R in rs],OSSO if j<2 else CINZA,n=7)
            o.fita([p+Vector((0,0,.031)) for p in topo],[.003,.008,.011,.012,.01,.001],
                   DOBRA if j!=2 else GRAFITE,n=4)
        # Tinta em fios longos e irregulares, saindo das pontas.
        p=centro(.945)
        for k in range(6):
            u=o.r.uniform(-1,1)
            v=o.r.uniform(0,1)
            q=p+Vector((.09,.18*u,.043+v*.09))
            f=Vector((.045+.146*v, .43*u,.12+.91*v))
            o.ponta([q-Vector((.14,0,.05)),q+Vector((.38+.14*v,.18*u,.05)),
                     p+f+Vector((.12,-.35*u,-.35)),p+f+Vector((-.41*v,.31*u,.01))],
                    11,[NANQUIM,OURO,GRAFITE,OSSO][k%4],.008 if k else .026)
        o.osso='palma'

    # Selo circular em arcadas, sobre o dorso.
    for j,(h,raio,esp,c) in enumerate([(.724,.465,.067,NANQUIM),(.76,.455,.021,OURO),
                                      (.773,.395,.019,OSSO),(.773,.35,.012,OURO)]):
        o.fita([(-.228+raio*cos(tau*k/48),raio*sin(tau*k/48),h) for k in range(49)],esp,c,n=6)
    o.fita([(-.228,0,.666),(-.228,0,.756)],.415,GRAFITE,n=32)
    for k in range(12):
        t=k*tau/12
        o.fita([(-.228+b*cos(t),b*sin(t),.774) for b in [.31,.24 if k%3==0 else .28]],.018,OURO,n=4)
    o.fita([(-.228,0,.762),(-.228,0,.816),(-.228,0,.854)],[.17,.11,.036],OURO,n=4)
    # Dossiê de mangas em folhas. As pontas assimétricas recortam o céu.
    for s in (-1,1):
        nome='folhas_'+('e' if s>0 else 'd')
        o.juntas[nome]=((-1,0,.34),'palma')
        o.osso=nome
        for i in range(10):
            f=i/9
            fase=o.r.uniform(-.5,.5)
            h=.35+1.28*f+o.r.uniform(-.15,.12)
            largura=.25+o.r.random()*.18
            def papel(t,u):
                return Vector((-1.026+.41*(f-.5)-.20*t-.39*sin(t*pi)+.28*t*t+largura*u*.57,
                               s*((.09+.45*f)*(1+.92*t)+.75*t+.16*sin(t*pi*1.8+fase)*t+largura*u),
                               .193+h*t+.14*t*t*u+.035*sin(u*4+t*8)))
            linhas=[[papel(j/8,k) for k in (-.96,-.23,.04,1)] for j in range(9)]
            o.faixa(linhas,[GRAFITE,DOBRA,PAPEL,OSSO,CINZA][i%5])
            for lateral in (-.963,.995):
                o.fita([papel(j/8,lateral) for j in range(9)], .008,OURO if i%3==0 else NANQUIM,n=3)
            for j in range(4):
                a=.54+j*.071
                o.fita([papel(a,k)+Vector((-.007,.003*s,.01)) for k in (-.66,-.17,.46)],
                       .009,DOBRA if i%3 else NANQUIM)
        for k in range(17):
            v=o.r.random()
            p=Vector((-1.1+o.r.uniform(-.15,.13),s*(.28+.38*v),.36))
            d=Vector((-.63-.1*v,s*(.99+.64*o.r.random()),1.05+1.42*o.r.random()))
            o.ponta([p,p+Vector((-.18,s*.67,.7)),p+d+Vector((-.41,.21*s,-.28)),p+d],
                    10,[NANQUIM,GRAFITE,OURO,OSSO][k%4],o.r.uniform(.013,.026))
        for j in range(17):
            t=j/16
            p=Vector((-1.14+o.r.uniform(-.67,.28),s*o.r.uniform(1.18,1.94),1.07+t*1.71))
            d=Vector((o.r.uniform(-.03,.12),.08*s,.038))
            b=Vector((-.08,s*.023,.13))
            o.faixa([[p-d,p+b*.46-d*.82,p+b*1.1-d],[p+d,p+b*.54+d,p+b+d*.86]],
                    o.r.choice([PAPEL,CINZA,OSSO,NANQUIM]))
    o.osso='palma'
    # Anéis de latão velho em volta do punho.
    for x,r,c in [(-1.07,.11,GRAFITE),(-1.17,.028,OURO),(-.987,.025,OSSO),(-.936,.029,OURO)]:
        o.fita([(x,.692*cos(tau*k/32),.385+.296*sin(tau*k/32)) for k in range(33)],r,c,n=6)


def montar(o,arquivo):
    pts=np.array(o.pontos)
    altura=pts[:,2].min()
    escala=3/(pts[:,2].max()-altura)
    def nivel(p):
        return Vector((p[0],p[1],(p[2]-altura)*escala))
    arm=bpy.data.armatures.new('lembranca')
    rig=bpy.data.objects.new('lembranca',arm)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active=rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    for n,(p,pai) in o.juntas.items():
        b=arm.edit_bones.new(n)
        b.head=nivel(p) if pai else Vector((0,0,0))
        b.tail=b.head+Vector((0,.14,0))
        if pai:
            b.parent=arm.edit_bones[pai]
    bpy.ops.object.mode_set(mode='OBJECT')
    m=bpy.data.meshes.new('mao')
    m.from_pydata([nivel(p) for p in pts],[],o.faces)
    m.polygons.foreach_set("use_smooth",np.array([l for _,l in o.dados],dtype=bool))
    o.texturizar(m)
    m.calc_loop_triangles()
    print('Triângulos',len(m.loop_triangles))
    assert len(m.loop_triangles)<=20000
    mesh=bpy.data.objects.new('mao',m)
    bpy.context.collection.objects.link(mesh)
    mesh.parent=rig
    mesh.modifiers.new('papel','ARMATURE').object=rig
    for n in o.juntas:
        grupo=mesh.vertex_groups.new(name=n)
        indices=[i for i,x in enumerate(o.grupos) if x==n]
        if indices:
            grupo.add(indices,1,'REPLACE')
    mat=base.material('papel_e_tinta','ffffff')
    mat.use_backface_culling=False
    tree=mat.node_tree
    tex=tree.nodes.new('ShaderNodeTexImage')
    tex.image=bpy.data.images.load(str(arquivo))
    tree.links.new(tex.outputs[0],tree.nodes['Principled BSDF'].inputs['Base Color'])
    m.materials.append(mat)
    return rig,mesh


def queda(rig):
    # Um breve acento para cima antecede a queda. Os dedos se estendem
    # em cascata a partir do punho e todos atingem o mesmo plano no 14.
    dados=rig.animation_data_create()
    acao=bpy.data.actions.new('cair')
    dados.action=acao
    for j in range(15):
        t=j/14
        impulso=sin(t*pi)
        for i,b in enumerate(rig.pose.bones):
            if b.name=='origem':
                continue
            if b.name=='palma':
                b.location=(0,0,7*(1-t**2.37)+.21*sin(2*pi*t))
                b.keyframe_insert('location',frame=j)
                ang=(8*(1-t), 24*(1-t)-16*impulso-7*sin(t*t*pi), -13*(1-t)+6*impulso)
            elif b.name.startswith('folhas'):
                s=1 if b.name.endswith('e') else -1
                ang=(s*(-8*impulso+3*sin(tau*t)),9*impulso,s*22*impulso)
            elif b.name.endswith('ponta'):
                ang=(0,14*(1-t)-18*sin(t*t*pi),3*sin(t*pi)*cos(i))
            else:
                ang=(0,6*(1-t)-12*impulso*cos(i), (6+2*sin(i))*impulso*cos(i))
            b.rotation_mode='QUATERNION'
            b.rotation_quaternion=Euler(tuple(map(radians,ang))).to_quaternion()
            b.keyframe_insert('rotation_quaternion',frame=j,group=b.name)
    for curva in acao.fcurves:
        for chave in curva.keyframe_points:
            chave.interpolation='LINEAR'
    acao.use_fake_user=True
    dados.action=None
    for b in rig.pose.bones:
        b.matrix_basis.identity()
    bpy.context.scene.frame_set(14)


def main():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    cena=bpy.context.scene
    cena.frame_start=0
    cena.frame_end=14
    cena.render.fps=30
    o=Oficina()
    forma(o)
    PASTA.mkdir(exist_ok=True,parents=True)
    with TemporaryDirectory() as tmp:
        arquivo=Path(tmp)/'fibra.png'
        papel(arquivo)
        rig,mesh=montar(o,arquivo)
        queda(rig)
        mesh.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(PASTA/'mao_da_lembranca.glb'),export_format="GLB",
            use_selection=True,export_yup=True,export_animations=True,export_animation_mode="ACTIONS",
            export_force_sampling=False,export_optimize_animation_size=False)


if __name__=='__main__':
    main()

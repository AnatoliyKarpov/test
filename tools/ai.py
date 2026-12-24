# скульптурные модели: свой скелет, веса, поза покоя, анимации из rig.py
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from rig import *
import ailook,cv2,bpy
SRC='/home/claude/src/fal/m3/'
def nrmz(v):v=np.array(v,float);return v/(np.linalg.norm(v)+1e-12)
def rot_between(a,b):q=Vector(a).rotation_difference(Vector(b));return np.array(q.to_matrix())
def heat(V,T,B,vox,skip=()):
    """веса bone heat на водонепроницаемой копии, затем перенос"""
    me=bpy.data.meshes.new('px');me.from_pydata(V.tolist(),[],T.tolist());o=bpy.data.objects.new('px',me);bpy.context.scene.collection.objects.link(o);m=o.modifiers.new('r','REMESH');m.mode='VOXEL';m.voxel_size=vox;s=o.modifiers.new('s','SMOOTH');s.iterations=2
    ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());m2=bpy.data.meshes.new_from_object(ev);p=bpy.data.objects.new('px2',m2);bpy.context.scene.collection.objects.link(p)
    # только крупные связные куски
    R=Rig(B);a=R.o
    for b in a.data.bones:b.use_deform=b.name not in('root',)+tuple(skip)
    bpy.ops.object.select_all(action='DESELECT');p.select_set(True);a.select_set(True);bpy.context.view_layer.objects.active=a;bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    names=[g.name for g in p.vertex_groups];W=np.zeros((len(m2.vertices),len(names)));PV=np.array([v.co for v in m2.vertices])
    for v in m2.vertices:
        for g in v.groups:W[v.index,g.group]=g.weight
    ok=W.sum(1)>.01;print('heat ok',round(ok.mean(),3),len(PV));
    if ok.mean()<.3:raise SystemExit('heat failed')
    t=cKDTree(PV[ok]);d,i=t.query(V,k=6);w=1/(d+vox*.3)**2;w/=w.sum(1)[:,None];X=(W[ok][i]*w[:,:,None]).sum(1);X/=X.sum(1)[:,None]
    bpy.ops.wm.read_factory_settings(use_empty=True);return names,X
def geo(V,T,B,vox,skip=(),p_=3.2):
    """веса по геодезическому расстоянию до кости внутри залитого объёма"""
    from scipy import ndimage as nd;from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import dijkstra
    r=np.random.default_rng(0);P=V[T];ar=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1);t=r.choice(len(T),600000,p=ar/ar.sum());b=r.random((600000,2));q=b.sum(1)>1;b[q]=1-b[q];S_=(P[t]*np.c_[1-b.sum(1),b][:,:,None]).sum(1)
    lo=V.min(0)-vox*4;n=np.ceil((V.max(0)+vox*4-lo)/vox).astype(int);G=np.zeros(n,bool);ix=((S_-lo)/vox).astype(int);G[tuple(ix.T)]=True
    F=nd.binary_dilation(G,iterations=2)
    for ax in range(3):F|=np.array(nd.binary_fill_holes(F))
    for ax in range(3):
        for i in range(n[ax]):
            sl=[slice(None)]*3;sl[ax]=i;F[tuple(sl)]=nd.binary_fill_holes(F[tuple(sl)])
    F=nd.binary_erosion(F,iterations=1)|G;id_=-np.ones(n,int);id_[F]=np.arange(F.sum());N_=F.sum();rr=[];cc=[];ww=[]
    for d in((1,0,0),(0,1,0),(0,0,1),(1,1,0),(1,-1,0),(1,0,1),(1,0,-1),(0,1,1),(0,1,-1),(1,1,1),(1,1,-1),(1,-1,1),(-1,1,1)):
        a=np.roll(id_,tuple(-x for x in d),(0,1,2));m=(id_>=0)&(a>=0);rr.append(id_[m]);cc.append(a[m]);ww.append(np.full(m.sum(),vox*math.sqrt(sum(x*x for x in d))))
    A=coo_matrix((np.concatenate(ww),(np.concatenate(rr),np.concatenate(cc))),(N_,N_)).tocsr();C=np.argwhere(F);CW=lo+(C+.5)*vox;kt=cKDTree(CW);names=[b for b in B if b!='root' and b not in skip];vi=kt.query(V)[1];D_=np.zeros((len(V),len(names)))
    for j,bn in enumerate(names):
        a,b=np.array(B[bn][1]),np.array(B[bn][2]);sg=np.unique(kt.query(np.array([a+(b-a)*u for u in np.linspace(.08,.92,14)]))[1]);d=dijkstra(A,False,sg,min_only=True);d=np.where(np.isfinite(d),d,9.);D_[:,j]=d[vi]+vox
        far=d[vi]>8.9
        if far.any():
            u=np.clip(((V[far]-a)@(b-a))/((b-a)@(b-a)),0,1)[:,None];D_[far,j]=np.linalg.norm(V[far]-(a+(b-a)*u),axis=1)+vox
    W=1/D_**p_;W/=W.max(1)[:,None];W[W<.06]=0;W/=W.sum(1)[:,None]
    k=cKDTree(V);_,i=k.query(V,k=10)
    for _ in range(4):W=W[i].mean(1)*.6+W*.4
    print('geo',N_,'верш.',len(V));return names,W/W.sum(1)[:,None]
def refine(V,B,H):
    """центры запястий, скакательных суставов и лап — по реальным сечениям ног"""
    for k in('f','b'):
        for s,x in(('L',1),('R',-1)):
            for bn,z_ in((k+s+'L',2),(k+s+'F',2)):
                p=np.array(B[bn][z_]);m=(np.sign(V[:,0])==x)&(abs(V[:,2]-max(p[2],.05*H))<.03*H)&(abs(V[:,1]-p[1])<.22*H)
                if m.sum()<6:continue
                c=(V[m].min(0)+V[m].max(0))/2;q=p.copy();q[0]=c[0]
                if bn[2]=='L':q[1]=c[1]
                else:q[1]=c[1]-.02*H
                B[bn]=(B[bn][0],B[bn][1],tuple(q))
                if bn[2]=='L':B[k+s+'F']=(B[k+s+'F'][0],tuple(q),B[k+s+'F'][2])
            up=B[k+s+'U'];w=B[k+s+'L'];kx=(np.array(w[2])[0]*.7+np.array(up[1])[0]*.3);kn=np.array(up[2]);sh=(np.array(w[2])[1]-kn[1]);kn[0]=kx;B[k+s+'U']=(up[0],up[1],tuple(kn));B[k+s+'L']=(w[0],tuple(kn),w[2])
    return B
def tex(name,im,big,gain=1.,sat=1.,trellis=False):
    D_=os.path.join(OUT,'..','models');A=ailook.img(im[('Base Color','BSDF_PRINCIPLED')])[::-1,:,:3];
    A=np.clip(A,0,1)**(1/gain)
    if sat!=1:g=A.mean(2,keepdims=True);A=np.clip(g+(A-g)*sat,0,1)
    a8=(A[:,:,::-1]*255).astype(np.uint8);S_=2048 if big else 1024;cv2.imwrite(f'{D_}/{name}_a.webp',cv2.resize(a8,(S_,S_),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_WEBP_QUALITY,90])
    mr=ailook.img(im[('Color','SEPARATE_COLOR')])[::-1,:,:3];r8=(np.clip(mr[:,:,::-1],0,1)*255).astype(np.uint8);cv2.imwrite(f'{D_}/{name}_r.webp',cv2.resize(r8,(512,512),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_WEBP_QUALITY,88])
    n=im.get(('Color','NORMAL_MAP'))
    if n:N=ailook.img(n)[::-1,:,:3]
    else:
        l=cv2.cvtColor(a8,cv2.COLOR_BGR2GRAY).astype(np.float32)/255;h=cv2.GaussianBlur(l,(0,0),1.2)-cv2.GaussianBlur(l,(0,0),14);gx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3);gy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3);N=np.dstack([-gx*2.4,gy*2.4,np.ones_like(gx)]);N/=np.linalg.norm(N,axis=2)[:,:,None];N=N*.5+.5
    cv2.imwrite(f'{D_}/{name}_n.webp',cv2.resize((np.clip(N[:,:,::-1],0,1)*255).astype(np.uint8),(1024,1024),interpolation=cv2.INTER_AREA),[cv2.IMWRITE_WEBP_QUALITY,92])
def build(name,V,T,TL,uv,N,B,names,W,anim,eyes=(),ecol='#ffd45a',er=.02,extra=()):
    """собирает меш со скелетом, вешает анимации, экспортирует"""
    R=Rig(B);n0=len(V);VV=[V];FF=[tuple(t) for t in T];parts=[ell((er,er*.7,er*.8),ecol,9,7,bone='head',glow=True).tr(e) for e in eyes]+list(extra);off=n0;gl=[]
    for p in parts:VV.append(p.v);FF+=[tuple(i+off for i in f) for f in p.f];gl+=[(off,off+len(p.v),p)];off+=len(p.v)
    A=np.concatenate(VV);me=bpy.data.meshes.new('body');me.from_pydata(A.tolist(),[],FF);me.update();u=me.uv_layers.new(name='UVMap');L_=np.zeros((len(me.loops),2));L_[:len(TL)*3]=uv[TL.reshape(-1)];u.data.foreach_set('uv',L_.ravel())
    col=np.ones((len(A),4));
    for a,b,p in gl:col[a:b,:3]=p.c
    c=me.color_attributes.new('Col','FLOAT_COLOR','POINT');c.data.foreach_set('color',col.ravel());me.color_attributes.active_color=c;me.color_attributes.render_color_index=0
    for m in('tex','glow'):me.materials.append(bpy.data.materials.new(m))
    mi=np.zeros(len(me.polygons),int);mi[len(T):]=1;me.polygons.foreach_set('material_index',mi);me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
    ln=np.zeros((len(me.loops),3));me.corner_normals.foreach_get('vector',tmp:=np.zeros(len(me.loops)*3));ln=tmp.reshape(-1,3);ln[:len(TL)*3]=N[TL.reshape(-1)];me.normals_split_custom_set([tuple(x) for x in ln])
    o=bpy.data.objects.new('body',me);bpy.context.scene.collection.objects.link(o);gs={b:o.vertex_groups.new(name=b) for b in B}
    W=W.copy();keep=np.argsort(-W,1)[:,:4]
    for i in range(n0):
        w=W[i,keep[i]];w=w/w.sum()
        for j,x in zip(keep[i],w):
            if x>.02:gs[names[j]].add([i],float(x),'REPLACE')
    for a,b,p in gl:gs[p.bone].add(list(range(a,b)),1.,'REPLACE')
    o.parent=R.o;m=o.modifiers.new('a','ARMATURE');m.object=R.o;anim(R,B);export(name,True)
    P=os.path.join(OUT,'..','data','anims.json');J=json.load(open(P)) if os.path.exists(P) else {};J[name]={k[1]:round(v,3) for k,v in SPEED.items()};SPEED.clear();json.dump(J,open(P,'w'),sort_keys=True)
def boxw(names,W,V,rules):
    for sel,b in rules:
        m=np.array([sel(p) for p in V]);
        if b not in names:names.append(b);W=np.c_[W,np.zeros(len(W))]
        W[m]=0;W[m,names.index(b)]=1
    return names,W
# ---------------- звери ----------------
def quad(name,src,H,lm,kind,turn=False,ears=.09,big=False,rules=(),gain=1.25,sat=1.,eyes=(),ecol='#ffd45a',er=.012,tint=None):
    bpy.ops.wm.read_factory_settings(use_empty=True);o,V,T,TL,uv,N,im=ailook.load(SRC+f'{src}_model_glb.glb');tex(name,im,big,gain,sat)
    if turn:
        Q=np.array([[0,-1,0],[1,0,0],[0,0,1]]);V=V@Q.T;N=N@Q.T
    z0=V[:,2].min();sc=H/(lm['top']-z0);y0=(lm['fsh'][0]+lm['hip'][0])/2
    f=lambda p,x=0:tuple(np.array([x,p[0]-y0,p[1]-z0])*sc)
    V=(V-[0,y0,z0])*sc;bpy.ops.wm.read_factory_settings(use_empty=True);b=lm;B={'root':(None,(0,0,0),(0,0,.2))}
    def ch(ns,ps,par,xs=None):
        for i,n in enumerate(ns):B[n]=(par,f(ps[i],(xs or[0]*9)[i]),f(ps[i+1],(xs or[0]*9)[i+1]));par=n
    ch(['body','spine','chest'],b['sp'],'root');nx=b.get('nx');ch(['neck','neck2'],b['nk'],'chest',nx);hx=b.get('hx',(0,0));ch(['head'],b['hd'],'neck2',hx);ch(['jaw'],b['jw'],'head',hx)
    for s,x in(('L',1),('R',-1)):
        B['ear'+s]=('head',f(b['er'][0],x*ears+hx[0]),f(b['er'][1],x*ears*1.1+hx[0]))
        X=x*b['x'];ch(['f'+s+'U','f'+s+'L','f'+s+'F'],[b['fsh'],b['fel'],b['fwr'],b['fpw']],'chest',[X*.9,X,X,X]);X=x*b.get('xb',b['x']);ch(['b'+s+'U','b'+s+'L','b'+s+'F'],[b['hip'],b['kn'],b['hk'],b['hpw']],'body',[X*.9,X,X,X])
    ch(['tail1','tail2','tail3'],b['tl'],'body');B=refine(V,B,H);L=abs(B['fLU'][1][1]-B['bLU'][1][1])/.84
    names,W=(heat if src in(303,305) else geo)(V,T,B,.012*max(H,.6),('jaw',) if b.get('nojaw',True) else ());g=lambda q:(lambda p:q(p[0]/sc,p[1]/sc+y0,p[2]/sc+z0));names,W=boxw(names,W,V,[(g(q),n) for q,n in rules])
    build(name,V,T,TL,uv,N,B,names,W,lambda R,B:qanims(R,B,L,H,kind),[f(e[1:],e[0]) for e in eyes],ecol,er*sc);print('OK',name,len(T))
# ---------------- люди ----------------
MM_=dict(Hips='hips',Spine02='spine',Spine01='chest',Spine='chest',neck='neck',Head='head',head_end='head',headfront='head',LeftShoulder='clav.L',LeftArm='armU.L',LeftForeArm='armL.L',LeftHand='hand.L',RightShoulder='clav.R',RightArm='armU.R',RightForeArm='armL.R',RightHand='hand.R',LeftUpLeg='legU.L',LeftLeg='legL.L',LeftFoot='foot.L',LeftToeBase='toe.L',RightUpLeg='legU.R',RightLeg='legL.R',RightFoot='foot.R',RightToeBase='toe.R')
def biped(name,src,h,style,J=None,arm=8.,leg=.45,big=False,gain=1.2,sat=1.,eyes=(),ecol='#cfe8ff',er=.012,fingers=True,rules=()):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if J is None:
        o,V,T,TL,uv,N,im=ailook.load(SRC+f'{src}_rigged_character_glb.glb');tex(name,im,big,gain,sat);A=[a for a in bpy.data.objects if a.type=='ARMATURE'][0];hd={b.name:np.array(A.matrix_world@b.head_local) for b in A.data.bones};s=h/(V[:,2].max());V=V*s;hd={k:v*s for k,v in hd.items()}
        names=[];W=np.zeros((len(V),30));me=o.data;gn=[g.name for g in o.vertex_groups]
        for v in me.vertices:
            for g in v.groups:
                b=MM_.get(gn[g.group])
                if b:
                    if b not in names:names.append(b)
                    W[v.index,names.index(b)]+=g.weight
        W=W[:,:len(names)];W[W.sum(1)<1e-4,names.index('chest')]=1;W/=W.sum(1)[:,None]
        P={'hips':hd['Hips'],'spine':hd['Spine02'],'chest':hd['Spine01'],'neck':hd['neck'],'head':hd['Head'],'top':hd['head_end']}
        for a,b in(('L','Left'),('R','Right')):
            hn=hd[b+'Hand'];d=nrmz(hn-hd[b+'ForeArm']);P.update({'clav.'+a:hd[b+'Shoulder'],'armU.'+a:hd[b+'Arm'],'armL.'+a:hd[b+'ForeArm'],'hand.'+a:hn,'legU.'+a:hd[b+'UpLeg'],'legL.'+a:hd[b+'Leg'],'foot.'+a:hd[b+'Foot'],'toe.'+a:hd[b+'ToeBase']});P['fing.'+a]=hn+d*.055*h;P['tip.'+a]=hn+d*.11*h;P['toee.'+a]=P['toe.'+a]+[0,-.045*h,-.01*h]
        bpy.ops.wm.read_factory_settings(use_empty=True)
    else:
        o,V,T,TL,uv,N,im=ailook.load(SRC+f'{src}_model_glb.glb');tex(name,im,big,gain,sat);z0=V[:,2].min();s=h/(V[:,2].max()-z0);V=(V-[0,0,z0])*s;P={}
        for k,p in J.items():
            if k[-2:]=='.*':
                for a,x in(('L',1),('R',-1)):P[k[:-1]+a]=np.array([p[0]*x,p[1],p[2]-z0])*s
            else:P[k]=np.array([p[0],p[1],p[2]-z0])*s
        bpy.ops.wm.read_factory_settings(use_empty=True)
    def mkB(P):
        B={'root':(None,(0,0,0),(0,0,.2))};t=lambda n,p,a,b:B.__setitem__(n,(p,tuple(P[a]),tuple(P[b])))
        t('hips','root','hips','spine');t('spine','hips','spine','chest');t('chest','spine','chest','neck');t('neck','chest','neck','head');t('head','neck','head','top');q=P['head'];B['jaw']=('head',tuple(q+np.array([0,-.02,.01])*h),tuple(q+np.array([0,-.07,-.01])*h))
        for a in'LR':
            t('clav.'+a,'chest','clav.'+a,'armU.'+a);t('armU.'+a,'clav.'+a,'armU.'+a,'armL.'+a);t('armL.'+a,'armU.'+a,'armL.'+a,'hand.'+a);t('hand.'+a,'armL.'+a,'hand.'+a,'fing.'+a);t('fing.'+a,'hand.'+a,'fing.'+a,'tip.'+a);t('legU.'+a,'hips','legU.'+a,'legL.'+a);t('legL.'+a,'legU.'+a,'legL.'+a,'foot.'+a);t('foot.'+a,'legL.'+a,'foot.'+a,'toe.'+a);t('toe.'+a,'foot.'+a,'toe.'+a,'toee.'+a)
        return B
    B=mkB(P)
    if J is not None:names,W=geo(V,T,B,.013*h,('jaw',))
    if rules:names,W=boxw(names,W,V/ s,rules)
    if J is None and fingers: # пальцы отдельно от ладони
        for a in'LR':
            if 'hand.'+a not in names:continue
            i=names.index('hand.'+a);d=nrmz(P['fing.'+a]-P['hand.'+a]);u=((V-P['fing.'+a])@d)/(.02*h);k=np.clip(u*.5+.5,0,1);names.append('fing.'+a);W=np.c_[W,W[:,i]*k];W[:,i]*=1-k
    # поза покоя: руки вниз, ноги ближе
    M={};Q=dict(P)
    def seg(n,a,b,par,tgt):
        r0,p0=M[par];o_=r0@(P[a]-p0[0])+p0[1];d=r0@nrmz(P[b]-P[a]);r=rot_between(d,nrmz(tgt(d)))@r0 if tgt else r0;M[n]=(r,(P[a],o_));Q[a]=o_;Q[b]=r@(P[b]-P[a])+o_
    I=np.eye(3)
    for n in('root','hips','spine','chest','neck','head'):M[n]=(I,(np.zeros(3),np.zeros(3)))
    for a,x in(('L',1),('R',-1)):
        r=math.radians(arm);seg('clav.'+a,'clav.'+a,'armU.'+a,'chest',None);seg('armU.'+a,'armU.'+a,'armL.'+a,'clav.'+a,lambda d:[x*math.sin(r),.03,-math.cos(r)]);seg('armL.'+a,'armL.'+a,'hand.'+a,'armU.'+a,lambda d:[x*math.sin(r*.6),-.09,-math.cos(r)]);seg('hand.'+a,'hand.'+a,'fing.'+a,'armL.'+a,lambda d:[x*math.sin(r*.2),-.12,-1]);seg('fing.'+a,'fing.'+a,'tip.'+a,'hand.'+a,None)
        lx=lambda d:[d[0]*leg,d[1],d[2]];seg('legU.'+a,'legU.'+a,'legL.'+a,'hips',lx);seg('legL.'+a,'legL.'+a,'foot.'+a,'legU.'+a,lambda d:[P['foot.'+a][0]*0+x*abs(nrmz(P['foot.'+a]-P['legL.'+a])[0])*leg,nrmz(P['foot.'+a]-P['legL.'+a])[1],nrmz(P['foot.'+a]-P['legL.'+a])[2]]);seg('foot.'+a,'foot.'+a,'toe.'+a,'legL.'+a,lambda d:nrmz(P['toe.'+a]-P['foot.'+a])*[.5,1,1]);seg('toe.'+a,'toe.'+a,'toee.'+a,'foot.'+a,None)
    VN=np.zeros_like(V);RB=np.zeros((len(V),3,3))
    for j,n in enumerate(names):r,(p,q)=M[n];VN+=W[:,j:j+1]*((V-p)@r.T+q);RB+=W[:,j][:,None,None]*r
    vl=np.zeros(TL.max()+1,int);vl[TL.reshape(-1)]=T.reshape(-1);N2=np.einsum('nij,nj->ni',RB[vl],N[:len(vl)]);N2/=np.linalg.norm(N2,axis=1)[:,None]+1e-9
    dz=VN[:,2].min();VN[:,2]-=dz;Q={k:np.array(v)-[0,0,dz] for k,v in Q.items()};cy=Q['hips'][1];VN[:,1]-=cy
    for k in Q:Q[k]=Q[k]-[0,cy,0]
    B=mkB(Q);ey=[np.array(e)*s-[0,cy,dz]-([0,0,z0*s] if J is not None else 0) for e in eyes];build(name,VN,T,TL,uv,N2,B,names,W,lambda R,B:human_anims(R,B,style),ey,ecol,er*h);print('OK',name,len(T),'рост',round(VN[:,2].max(),2))
LMK=dict(
 wolf=dict(top=.19,sp=[(.36,.1),(.1,.12),(-.08,.12),(-.2,.11)],nk=[(-.2,.13),(-.27,.2),(-.32,.25)],hd=[(-.32,.25),(-.5,.17)],jw=[(-.37,.2),(-.48,.15)],er=[(-.34,.31),(-.35,.38)],tl=[(.39,.13),(.44,.03),(.46,-.1),(.48,-.27)],x=.095,fsh=(-.15,.03),fel=(-.11,-.07),fwr=(-.13,-.27),fpw=(-.17,-.37),hip=(.32,.05),kn=(.27,-.08),hk=(.39,-.23),hpw=(.35,-.37)),
 boss1=dict(top=.12,sp=[(.36,0),(.12,.02),(-.06,.02),(-.2,0)],nk=[(-.2,.03),(-.26,.07),(-.31,.1)],hd=[(-.31,.12),(-.45,.06)],jw=[(-.34,.08),(-.43,.04)],er=[(-.27,.14),(-.25,.17)],tl=[(.4,.03),(.43,0),(.42,-.05),(.41,-.1)],x=.055,fsh=(-.1,-.08),fel=(-.045,-.18),fwr=(-.06,-.33),fpw=(-.09,-.46),hip=(.33,-.05),kn=(.29,-.18),hk=(.4,-.28),hpw=(.35,-.46)),
 bear=dict(top=.29,sp=[(.36,.1),(.12,.13),(-.05,.13),(-.18,.12)],nk=[(-.18,.14),(-.24,.15),(-.3,.15)],hd=[(-.3,.16),(-.48,.07)],jw=[(-.34,.09),(-.45,.04)],er=[(-.32,.23),(-.33,.27)],tl=[(.46,.12),(.47,.1),(.48,.07),(.49,.04)],x=.13,fsh=(-.1,.06),fel=(-.04,-.06),fwr=(-.08,-.22),fpw=(-.11,-.31),hip=(.33,.04),kn=(.29,-.09),hk=(.36,-.22),hpw=(.29,-.31)),
 boar=dict(top=.28,sp=[(.34,.1),(.1,.13),(-.05,.13),(-.17,.11)],nk=[(-.17,.13),(-.22,.13),(-.26,.12)],hd=[(-.26,.13),(-.48,.01)],jw=[(-.32,.04),(-.45,-.02)],er=[(-.28,.19),(-.29,.23)],tl=[(.42,.15),(.45,.08),(.46,0),(.48,-.1)],x=.075,fsh=(-.1,.02),fel=(-.05,-.06),fwr=(-.07,-.18),fpw=(-.1,-.29),hip=(.31,.04),kn=(.27,-.07),hk=(.37,-.17),hpw=(.31,-.29)),
 deer=dict(top=.12,sp=[(.36,.04),(.12,.04),(-.06,.04),(-.2,.02)],nk=[(-.22,.05),(-.29,.12),(-.34,.18)],nx=[0,.01,.02],hx=(.03,.09),hd=[(-.34,.2),(-.45,.12)],jw=[(-.36,.15),(-.43,.1)],er=[(-.3,.24),(-.28,.27)],tl=[(.42,.07),(.44,.03),(.44,0),(.43,-.03)],x=.07,fsh=(-.12,-.05),fel=(-.07,-.15),fwr=(-.09,-.32),fpw=(-.12,-.47),hip=(.32,-.02),kn=(.3,-.17),hk=(.42,-.24),hpw=(.36,-.47)))
JB=dict(hips=(0,.02,-.08),spine=(0,.02,.03),chest=(0,.03,.15),neck=(0,-.01,.3),head=(0,-.05,.35),top=(0,-.07,.48))
JB.update({'clav.*':(.05,.03,.3),'armU.*':(.2,.04,.27),'armL.*':(.28,.04,.07),'hand.*':(.33,-.02,-.12),'fing.*':(.33,-.05,-.19),'tip.*':(.31,-.06,-.26),'legU.*':(.08,.02,-.1),'legL.*':(.135,-.02,-.28),'foot.*':(.16,.04,-.43),'toe.*':(.18,-.06,-.48),'toee.*':(.19,-.12,-.49)})
JD=dict(hips=(0,0,0),spine=(0,0,.06),chest=(0,.01,.17),neck=(0,0,.32),head=(0,-.02,.37),top=(0,-.03,.5))
JD.update({'clav.*':(.03,.0,.31),'armU.*':(.125,.0,.29),'armL.*':(.185,.0,.17),'hand.*':(.27,-.07,.085),'fing.*':(.31,-.1,.05),'tip.*':(.34,-.12,.0),'legU.*':(.055,0,-.03),'legL.*':(.13,-.01,-.22),'foot.*':(.195,.02,-.44),'toe.*':(.215,-.06,-.485),'toee.*':(.23,-.1,-.49)})
ALL=dict(
 wolf=lambda:quad('wolf',305,.8,LMK['wolf'],'dog',True,.1,gain=1.05),
 wolf2=lambda:quad('wolf2',305,.98,LMK['wolf'],'dog',True,.1,gain=1.8,sat=.4,eyes=[(-.047,-.425,.232),(.047,-.425,.232)],ecol='#6fd8ff',er=.009),
 boss1=lambda:quad('boss1',303,2.45,LMK['boss1'],'elk',True,.06,True,[(lambda x,y,z:(z>.17 and y<.12) or(y<-.33 and z>.0),'head')],gain=1.05),
 bear=lambda:quad('bear',306,1.05,LMK['bear'],'bear',ears=.12,gain=1.2),
 boar=lambda:quad('boar',307,.68,LMK['boar'],'boar',ears=.1,gain=1.25),
 deer=lambda:quad('deer',308,1.05,LMK['deer'],'deer',ears=.05,rules=[(lambda x,y,z:z>.27 and y<0,'head')],gain=1.05),
 husk=lambda:biped('husk',304,1.8,'zombie',gain=.95),
 boss3=lambda:biped('boss3',301,4.2,'brute',arm=24,leg=.8,big=True,gain=1.0),
 boss5=lambda:biped('boss5',302,5.2,'brute',arm=20,leg=.75,big=True,gain=.95),
 brute=lambda:biped('brute',309,2.7,'brute',JB,arm=14,leg=.7,gain=1.0),
 drowned=lambda:biped('drowned',310,1.85,'zombie',JD,gain=1.2))
if __name__=='__main__':
    for n in(sys.argv[1:] or ALL):ALL[n]()

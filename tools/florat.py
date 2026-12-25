# 1.7: текстуры коры и веток. Исходники лежат вне игры (src/flora), сюда попадают только готовые листы
import cv2,numpy as np,sys
S='/home/claude/src/flora/';O=__file__.rsplit('/',2)[0]+'/tex/';rg=np.random.default_rng(5);K=1024
rd=lambda n:cv2.imread(S+n+'.png').astype(np.float32)/255
def wrapblur(a,s):   # размытие с заворотом
    p=int(s*3);b=cv2.copyMakeBorder(a,p,p,p,p,cv2.BORDER_WRAP);return cv2.GaussianBlur(b,(0,0),s)[p:-p,p:-p]
def flat(a,s=90):   # убрать тень круглого ствола
    m=cv2.GaussianBlur(a,(0,0),s);g=a.mean((0,1));return np.clip(a/np.maximum(m,.03)*g,0,1)
def tile(a,ov=.24):   # бесшовно: край перетекает в край по самому незаметному пути
    for ax in(1,0):
        if ax==0:a=a.transpose(1,0,2)
        h,w=a.shape[:2];o=int(w*ov);L=a[:,:o];R=a[:,w-o:];e=((L-R)**2).sum(2);D=e.copy()
        for y in range(1,h):
            q=np.pad(D[y-1],1,constant_values=1e9);D[y]+=np.minimum(np.minimum(q[:-2],q[1:-1]),q[2:])
        c=np.zeros(h,int);c[-1]=int(np.argmin(D[-1][8:-8]))+8
        for y in range(h-2,-1,-1):
            l=max(0,c[y+1]-1);c[y]=l+int(np.argmin(D[y][l:c[y+1]+2]))
        m=np.clip((np.arange(o)[None]-c[:,None])/14+.5,0,1)[:,:,None].astype(np.float32);b=R*(1-m)+L*m;a=np.concatenate([b,a[:,o:w-o]],1)
        if ax==0:a=a.transpose(1,0,2)
    return cv2.resize(np.ascontiguousarray(a),(K,K),interpolation=cv2.INTER_AREA)
def bark(n,gain=1.,sat=1.,col=None,inv=0.,hs=1.,crop=None):
    a=rd(n)
    if crop:y0,y1,x0,x1=crop;a=a[y0:y1,x0:x1];a=cv2.resize(a,(1024,1024),interpolation=cv2.INTER_CUBIC)
    a=tile(flat(a));l=a.mean(2);g=l[...,None];a=np.clip(g+(a-g)*sat,0,1)*gain
    if col is not None:a=a*(1-.35)+(l/l.mean())[...,None]*np.array(col[::-1],np.float32)*.35
    f=wrapblur(l,1.2);b=wrapblur(l,26);h=np.clip((f-b)/(4.2*(f-b).std())+.5,0,1);big=wrapblur(l,9);big=np.clip((big-wrapblur(l,60))/(4.2*(big-wrapblur(l,60)).std())+.5,0,1);h=h*.55+big*.45
    if inv:
        for dx,dy,fl in((410,520,1),(690,210,0),(180,760,1)):q=np.roll(a[:,::-1] if fl else a,(dy,dx),(0,1));a=np.minimum(a,q+(.05 if dx!=690 else 0))
        l=a.mean(2);h=np.clip(1-(1-l/l.max())*1.6,0,1);h=wrapblur(h,1.)
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5*K;gy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5*K   # наклон на единицу листа
    s=1/160.;N=np.dstack([np.clip(h,0,1),np.clip(gy*s*.5+.5,0,1),np.clip(gx*s*.5+.5,0,1)])   # b=h g=dh/dv r=dh/du (в BGR)
    cav=np.clip(.45+.75*h,0,1.05)[...,None];return np.clip(a*cav,0,1),N
def key(a):   # белый фон прочь, цвет под каймой чистый
    m=a.min(2);sat=a.max(2)-m;al=np.maximum(np.clip((sat-.09)*9,0,1),np.clip((.40-m)*8,0,1)) # тень на белом листе серая и светлая: в неё не попадаем
    k=al>.9;q=np.where(k[...,None],a,0).astype(np.float32);w=k.astype(np.float32)
    for s in(2,6,20):
        qb=cv2.GaussianBlur(q,(0,0),s);wb=cv2.GaussianBlur(w,(0,0),s);f=qb/np.maximum(wb,1e-4)[...,None];hole=(w<.5)&(wb>.02);q=np.where(hole[...,None],f,q);w=np.where(hole,1.,w).astype(np.float32)
    return np.dstack([q,al.astype(np.float32)])
def trim(s,t=.3):
    ys,xs=np.where(s[...,3]>t);cx=None;return s[ys.min():ys.max()+1,xs.min():xs.max()+1]
NB=[None]
def put(dst,s,x,y,ang,sc,br=1.,ax=.5,ay=1.,flip=False,hue=None):
    """кладёт веточку: её основание в точке x,y, рост вдоль угла ang (0: вверх)"""
    if flip:s=s[:,::-1]
    h,w=s.shape[:2];a=np.deg2rad(ang);c,n=np.cos(a)*sc,np.sin(a)*sc;M=np.array([[c,-n,x-(c*ax*w-n*ay*h)],[n,c,y-(n*ax*w+c*ay*h)]],np.float32)
    pm=np.dstack([s[...,:3]*s[...,3:],s[...,3]]);fl=cv2.INTER_AREA if sc<.5 else cv2.INTER_LINEAR
    if sc<.6:k=.42/sc;pm=cv2.GaussianBlur(np.ascontiguousarray(pm),(0,0),k)
    t=cv2.warpAffine(np.ascontiguousarray(pm),M,(dst.shape[1],dst.shape[0]),flags=cv2.INTER_LINEAR);b=np.array([br]*3 if np.isscalar(br) else br[::-1],np.float32);al=t[...,3:]
    if NB[0] is None or NB[0].shape[:2]!=dst.shape[:2]:NB[0]=np.zeros((*dst.shape[:2],2),np.float32)
    a_=np.ascontiguousarray(al[...,0]);big=cv2.GaussianBlur(a_,(0,0),dst.shape[0]*.016);lum=cv2.GaussianBlur(np.ascontiguousarray(t[...,:3].mean(2)),(0,0),1.6);gx,gy=[cv2.Sobel(big,cv2.CV_32F,*o,ksize=3)*dst.shape[0]*.010+cv2.Sobel(lum,cv2.CV_32F,*o,ksize=3)*1.1 for o in((1,0),(0,1))]   # округлость веточки и рельеф листьев
    tl=rg.normal(size=2)*.30;NB[0]=NB[0]*(1-al)+np.dstack([np.clip(-gx+tl[0],-1,1),np.clip(-gy+tl[1],-1,1)])*al
    sh=cv2.GaussianBlur(cv2.warpAffine(a_,np.float32([[1,0,5],[0,1,8]]),(dst.shape[1],dst.shape[0])),(0,0),7);dst[...,:3]*=(1-.42*sh*(1-a_))[...,None]   # тень на то, что ниже
    dst[...,:3]=dst[...,:3]*(1-al)+t[...,:3]*b;dst[...,3:]=dst[...,3:]*(1-al)+al
def stick(dst,p,r0,r1,c):   # веточка-основа
    p=np.array(p,np.float32);n=len(p)
    for i in range(n-1):
        t=i/(n-1);r=max(1,int(round(r0*(1-t)+r1*t)));k=np.array(c[::-1],np.float32);cv2.line(dst,tuple(int(v*8) for v in p[i]),tuple(int(v*8) for v in p[i+1]),(*[float(v) for v in k],1.),r,cv2.LINE_AA,3)
NL=[]
def limb(sp,W=1024,n=9,sc=.5,c=(.23,.17,.12),spread=(62,30),w0=1.,dark=.55,wob=0.,side=1.):
    """лапа: ось снизу вверх, боковые побеги попарно, у ствола темнее"""
    NB[0]=None;d=np.zeros((W,W,4),np.float32);h=sp.shape[0];ax=lambda t:(W*.5+wob*W*np.sin(t*3.)*.05,W*(1-.02-.80*t));P=[ax(t) for t in np.linspace(0,1,14)]
    order=[]
    for i in range(n):
        t=.10+.80*i/(n-1);L=(1.02-t)**.55*w0
        for s in(-1,1):order.append((t,s,L))
    for t,s,L in order:
        x,y=ax(t);an=s*(spread[0]*(1-t)+spread[1]*t)+rg.uniform(-7,7);put(d,sp,x,y,an,W/h*sc*L*rg.uniform(.85,1.12),(dark+(1.05-dark)*t)*rg.uniform(.85,1.12),flip=rg.random()<.5)
    stick(d,P,W*.014,W*.005,c);x,y=ax(.93)
    put(d,sp,*ax(.84),rg.uniform(-4,4),W/h*sc*.62,1.05);NL.append(NB[0]);return d
def clump(sps,W=1024,n=26,sc=.36,R=.40,c=(.25,.2,.15),hues=None,tw=7):
    """облачко листвы: сзади тёмные, спереди светлые"""
    NB[0]=None;d=np.zeros((W,W,4),np.float32)
    for k in range(tw):a=rg.uniform(-75,75);q=np.deg2rad(a);stick(d,[(W*.5,W*.985),(W*.5+np.sin(q)*W*.2,W*.72-np.cos(q)*W*.12),(W*.5+np.sin(q)*W*.36,W*.52-np.cos(q)*W*.30)],W*.010,W*.003,c)
    for i in range(n):
        t=i/(n-1);a=rg.uniform(0,6.283);r=R*np.sqrt(rg.uniform(.0,1))*(1.04-.30*t);x=W*(.5+r*np.cos(a));y=W*(.52+r*.96*np.sin(a));o=np.rad2deg(np.arctan2(x-W*.5,W*.80-y))+rg.uniform(-38,38)
        sp=sps[i%len(sps)];b=.52+.44*t**.8;b*=rg.uniform(.9,1.1);hh=np.array(hues[rg.integers(len(hues))] if hues else (1,1,1));put(d,sp,x,y,o,W/sp.shape[0]*sc*rg.uniform(.75,1.15),hh*b,ay=.55,flip=rg.random()<.5)
    NL.append(NB[0]);return d
def tint(s,m,sat=1.):
    s=s.copy();g=s[...,:3].mean(2,keepdims=True);s[...,:3]=np.clip((g+(s[...,:3]-g)*sat)*np.array(m[::-1],np.float32),0,1);return s
if __name__=='__main__':
    B=[bark('bk0',.92),bark('bk1',.95,.95),bark('bk2',.86,1.,None,1),bark('bk3',1.05),bark('bk4',.9,.6,(.40,.36,.31),crop=(300,960,430,600)),bark('bk5',.85)]
    A=np.concatenate([b[0] for b in B]);N=np.concatenate([b[1] for b in B]);cv2.imwrite(O+'bark_a.webp',(A*255).astype(np.uint8));cv2.imwrite(O+'bark_n.webp',(N*255).astype(np.uint8))
    br=[trim(key(rd('br%d'%i))) for i in range(7)];sp,pi,bi,oa,ma,la,wi=br;sp=tint(sp,(.80,.86,.80),.85);pi2=tint(pi,(.92,1.10,.86),1.);pi2=tint(pi,(.86,1.0,.70),.8);pi2[...,:3]*=np.array([.62,.86,.80],np.float32)
    L=[limb(sp,n=10,sc=.40),limb(pi2,n=6,sc=.44,spread=(58,26),c=(.42,.27,.17)),clump([bi],n=52,sc=.165,R=.43,hues=[(1.02,1.04,.86),(1.18,1.14,.72),(.9,1.,.86)]),clump([oa],n=58,sc=.155,R=.43,hues=[(.92,.98,.80),(1.1,1.06,.72),(.82,.92,.8)]),
       clump([ma],n=70,sc=.12,R=.44,hues=[(1,1,1),(.95,1.1,.9),(.80,.72,.85),(.9,1.1,.8)]),limb(la,n=9,sc=.42,c=(.36,.27,.19),dark=.7)]
    w=cv2.resize(key(rd('br6')),(1024,1024));w[...,:3]*=np.array([.78,.90,.92],np.float32);w=w[::-1];L.append(w);l_=cv2.GaussianBlur(np.ascontiguousarray(w[...,3]),(0,0),7);NL.append(np.dstack([np.clip(-cv2.Sobel(l_,cv2.CV_32F,1,0)*7,-1,1),np.clip(-cv2.Sobel(l_,cv2.CV_32F,0,1)*5,-1,1)]))   # ива: корень внизу листа, концы вверху; сама свисает
    s=limb(sp,n=10,sc=.40);hl=cv2.GaussianBlur(s[...,3],(0,0),9);nz=cv2.resize(rg.random((26,26)).astype(np.float32),(1024,1024),interpolation=cv2.INTER_CUBIC);sn=np.clip((nz-.40)*4.5+(hl-.55)*1.5,0,1)*np.clip(s[...,3]*1.6,0,1);sn=cv2.GaussianBlur(sn,(0,0),2.2);k=sn[...,None];s[...,:3]=s[...,:3]*(1-k)+np.array([.97,.93,.89],np.float32)*(.72+.3*s[...,:3].mean(2,keepdims=True)*2)*k;s[...,3]=np.maximum(s[...,3],np.clip((sn-.35)*3,0,1));L.append(s)
    T=[]
    for l in L:
        l=cv2.resize(l,(512,512),interpolation=cv2.INTER_AREA);rgb=l[...,:3];al=l[...,3];q=np.where((al>.5)[...,None],rgb/np.maximum(al,1e-3)[...,None],0).astype(np.float32);w=(al>.5).astype(np.float32)
        for z in(1.5,4,12,40):
            qb=cv2.GaussianBlur(q,(0,0),z);wb=cv2.GaussianBlur(w,(0,0),z);m=(w<.5)&(wb>.01);q=np.where(m[...,None],qb/np.maximum(wb,1e-4)[...,None],q);w=np.where(m,1,w).astype(np.float32)
        T.append(np.dstack([np.clip(q,0,1),al]))
    M=[]
    for n_ in NL:n_=cv2.resize(n_,(512,512),interpolation=cv2.INTER_AREA);M.append(np.dstack([np.ones((512,512),np.float32),-n_[...,1]*.5+.5,n_[...,0]*.5+.5]))
    cv2.imwrite(O+'leaf_n.webp',(np.clip(np.concatenate(M),0,1)*255).astype(np.uint8));cv2.imwrite('/tmp/fl/leafn.jpg',np.vstack([np.hstack(M[:4]),np.hstack(M[4:])])*255)
    T=np.concatenate(T);cv2.imwrite(O+'leaf_a.webp',(T*255).astype(np.uint8))
    pv=[]
    for i in range(8):t=T[i*512:i*512+512];pv.append(t[...,:3]*t[...,3:]+(1-t[...,3:])*np.array([.75,.7,.62]))
    cv2.imwrite('/tmp/fl/leaf.jpg',np.vstack([np.hstack(pv[:4]),np.hstack(pv[4:])])*255)
    bb=[cv2.resize(np.hstack([np.vstack([b[0]]*1),b[0]]),(640,320),interpolation=cv2.INTER_AREA) for b in B];nn=[cv2.resize(b[1],(320,320)) for b in B];cv2.imwrite('/tmp/fl/bark.jpg',np.vstack([np.hstack([bb[i],nn[i],bb[i+1],nn[i+1]]) for i in(0,2,4)])*255)

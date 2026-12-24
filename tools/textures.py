# Наборы материалов: фото ambientCG (CC0) + бесшовные процедурные. На выходе два атласа-ленты: детали моделей и земля.
# *_a.webp: RGB цвет (среднее = 0.5), A шероховатость. *_n.webp: RG наклон, B высота
import numpy as np,cv2,os,sys
S=os.environ.get('CGTEX','/home/claude/src/tex/');O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','tex/')
R=np.random.default_rng(3)
def noise(n,fr,aniso=(1,1),seed=0,pw=1.6):
    q=np.random.default_rng(seed).normal(size=(n,n));f=np.fft.fft2(q);y,x=np.meshgrid(np.fft.fftfreq(n)*n,np.fft.fftfreq(n)*n,indexing='ij');r=np.hypot(x*aniso[0],y*aniso[1])
    k=np.exp(-((np.log(r+1e-6)-np.log(fr))/.55)**2) if pw==0 else np.where(r>=fr*.5,(np.maximum(r,1e-6)/fr)**-pw,0)*(r<n*.45)
    o=np.fft.ifft2(f*k).real;return (o-o.mean())/o.std()
def voro(n,c,seed=0,jit=.9):
    q=np.random.default_rng(seed);P=[]
    for i in range(c):
        for j in range(c):P.append(((i+.5+q.uniform(-.5,.5)*jit)*n/c,(j+.5+q.uniform(-.5,.5)*jit)*n/c))
    P=np.array(P);A=np.concatenate([P+[a*n,b*n] for a in(-1,0,1) for b in(-1,0,1)])
    from scipy.spatial import cKDTree
    g=np.stack(np.meshgrid(np.arange(n),np.arange(n),indexing='ij'),-1).reshape(-1,2);d,i=cKDTree(A).query(g,k=2);return d[:,0].reshape(n,n)/(n/c),d[:,1].reshape(n,n)/(n/c),(i[:,0]%len(P)).reshape(n,n)
def nrm(h,s):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*s;gy=(np.roll(h,-1,0)-np.roll(h,1,0))*s;return np.stack([-gx,-gy],-1)/np.sqrt(1+gx*gx+gy*gy)[...,None]
n01=lambda x:(x-x.min())/(np.ptp(x)+1e-9)
N=512
def pack(col,rough,h,s=6.,nn=None):
    col=np.asarray(col,float);col=np.repeat(col[...,None],3,2) if col.ndim==2 else col
    return dict(c=col,r=np.clip(rough*np.ones(h.shape),0,1),n=nrm(h,s) if nn is None else nn,h=n01(h))
def photo(name,n,sat=.6,crop=1.,gain=1.,rot=0):
    c=cv2.imread(S+name+'_2K-JPG_Color.jpg')[...,::-1]/255.;m=cv2.imread(S+name+'_2K-JPG_NormalGL.jpg')[...,::-1]/255.;r=cv2.imread(S+name+'_2K-JPG_Roughness.jpg',0)/255.
    z=lambda x:cv2.resize(x,(n,n),interpolation=cv2.INTER_AREA);c,m,r=z(c),z(m),z(r)
    if rot:c,m,r=[np.rot90(x).copy() for x in(c,m,r)];m[...,:2]=np.stack([1-m[...,1],m[...,0]],-1)
    g=c.mean(2,keepdims=True);c=g+(c-g)*sat;nn=(m[...,:2]*2-1)*gain;nn[...,1]*=-1;return dict(c=c,r=r,n=nn,h=n01(cv2.GaussianBlur(g[...,0],(0,0),1.2)))
def plain():return pack(np.full((N,N),.5)+noise(N,30,seed=1)*.02,.75,noise(N,40,seed=1),.02)
def bark():
    w=noise(N,3,seed=11)*7;r=noise(N,9,(.16,1),12,1.3);y,x=np.mgrid[0:N,0:N];r=cv2.remap(r.astype('f4'),((x+w)%N).astype('f4'),y.astype('f4'),cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP);h=np.tanh(np.abs(r)*1.9)-.25*np.exp(-(noise(N,14,(1,.25),13)/.18)**2)+noise(N,60,seed=14)*.05
    return pack(.24+.36*n01(h)+noise(N,8,seed=15)*.03,.92,h,5.)
def leather():
    a,b,i=voro(N,46,21);h=np.minimum((b-a)*2.4,1)*.6+noise(N,5,seed=22)*.13+noise(N,60,seed=23)*.04;return pack(.42+.16*n01(h)+noise(N,3,seed=24)*.045,.62+.2*(1-n01(h)),h,3.4)
def cloth():
    y,x=np.mgrid[0:N,0:N];k=N/64;u,v=x/k,y/k;ov=((np.floor(u)+np.floor(v))%2);tu=np.sin(np.pi*(u%1));tv=np.sin(np.pi*(v%1));h=np.where(ov>0,tu*(.55+.45*tv),tv*(.55+.45*tu))+noise(N,70,seed=31)*.07;f=noise(N,3,seed=32)*.022
    return pack(.36+.2*h+f+.018*np.random.default_rng(3).normal(size=(64,))[np.floor(u).astype(int)%64],.95,h,2.2)
def fur():
    h=np.zeros((N,N))
    for s,(fr,a) in enumerate(((22,.12),(46,.1),(80,.12))):h+=noise(N,fr,(a,1),40+s,1.1)*(1,.8,.5)[s]
    w=noise(N,3,seed=44)*16;y,x=np.mgrid[0:N,0:N];h=cv2.remap(h.astype('f4'),((x+w)%N).astype('f4'),y.astype('f4'),cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP);c=noise(N,7,(.4,1),45);h=h+c*.8;return pack(.3+.36*n01(np.tanh(h*.5)),.9,h,1.5)
def skin():
    a,b,i=voro(N,70,51);h=np.minimum((b-a)*2,1)*.35+noise(N,9,seed=52)*.12;return pack(.49+noise(N,4,seed=53)*.022+.03*n01(h),.6,h,1.6)
def leaf():
    h=noise(N,16,seed=61)*.4+noise(N,60,(.4,1),62)*.2;return pack(.42+.2*n01(noise(N,5,seed=63))+.05*n01(h),.7,h,1.2)
def ice():
    a,b,i=voro(N,7,71);cr=np.exp(-((b-a)/.03)**2);a2,b2,_=voro(N,19,72);cr2=np.exp(-((b2-a2)/.05)**2);h=-cr*.7-cr2*.25+noise(N,5,seed=73)*.25;return pack(.42+.22*cr+.1*cr2+.09*n01(noise(N,3,seed=74)),.18+.3*cr,h,3.)
def chitin():
    a,b,i=voro(N,15,81,.6);h=(1-a)**.6+np.minimum((b-a)*3,1)*.3+noise(N,50,seed=82)*.03;return pack(.36+.24*n01(h)+(np.random.default_rng(8).random(300)[i%300]-.5)*.07,.38,h,7.)
def bone():
    h=noise(N,18,(.2,1),91)*.3-np.exp(-(noise(N,7,(.3,1),92)/.05)**2)*.4;return pack(.44+.14*n01(h)+noise(N,3,seed=93)*.03,.7,h,1.8)
def moss():
    h=noise(N,26,seed=101)+noise(N,70,seed=102)*.6;return pack(np.stack([.36+.2*n01(h),.42+.24*n01(h),.3+.1*n01(h)],-1),.97,h,1.6)
def planks():
    p=photo('Wood092',N,.12,gain=1.5);q=photo('Wood094',N,.1,gain=1.,rot=1);p['c']=p['c']*.6+q['c']*.4;g=noise(N,24,(.06,1),121,1.);p['c']=p['c']*(1-.16*np.clip(-g,0,2)[...,None]*.6);p['n']=p['n']+nrm(g,.55);return p
def rusty():return photo('Metal063',N,.9,gain=1.6)
def metal():
    p=photo('Metal055A',N,.3,gain=1.5);sc=noise(N,40,(.05,1),111,1.);p['h']=n01(sc);p['n']=p['n']+nrm(sc,.35);p['c']=p['c']*.6+.25+.05*n01(sc)[...,None];p['r']=np.clip(.32+.22*n01(noise(N,5,seed=112))+.1*n01(sc),0,1);return p
def mail():  # кольчуга: ряды колец внахлёст
    y,x=np.mgrid[0:N,0:N];k=16;p=N/k;h=np.zeros((N,N))
    for row in range(-1,2*k+2):
        for sgn in(0,):
            cy=row*p/2;ox=(row%2)*p/2;dx=((x-ox+p/2)%p)-p/2;dy=((y-cy+N/2)%N)-N/2;r=np.hypot(dx,dy*1.05);t=np.clip(1-np.abs(r-p*.36)/(p*.13),0,1);z=np.sqrt(np.clip(1-(1-t)**2,0,1))*(.62+.38*np.clip(.5+(dy*(1 if row%2 else -1)+dx*.4)/p,0,1));m=np.abs(dy)<p*.6;h=np.where(m,np.maximum(h,z),h)
    return pack(.16+.5*h+noise(N,6,seed=171)*.02,.34+.4*(1-h),h,3.2)
def linen():  # тонкое сукно: саржа и ворс
    y,x=np.mgrid[0:N,0:N];w=noise(N,5,seed=181)*.6;d=np.sin((x+y*.5+w)/N*6.2832*48);e=np.sin((y+w)/N*6.2832*96);h=d*.5+e*.28+noise(N,120,seed=182)*.35;return pack(.45+.05*n01(h)+noise(N,4,seed=183)*.003,.93,h,.75)
def scalemail():  # чешуя внахлёст
    y,x=np.mgrid[0:N,0:N];k=8;p=N/k;rh=p*.62;R_=round(N/rh/2)*2;rh=N/R_;h=np.zeros((N,N));c=np.zeros((N,N));q=np.random.default_rng(4).random(4096)
    for row in range(R_+1,-3,-1):
        ox=(row%2)*p/2;u=((x-ox)%p)/p-.5;ci=np.floor((x-ox)/p).astype(int)%k;v=(y-row*rh)/rh;ed=1.75*np.sqrt(np.clip(1-(u*1.9)**2,0,1))**.7;m=(v>=-.1)&(v<=ed)&(np.abs(u)<.49);b=np.clip((ed-v)/.16,0,1);z=.35+.4*np.clip(v/1.7,0,1)+.18*(1-(u*2)**2);z=z*(.55+.45*b)-.12*np.exp(-(((u)**2+((v-.25)*.6)**2)/.004));h=np.where(m,z,h);c=np.where(m,q[(row%R_)*k+ci],c)
    h=h[::-1];c=c[::-1]
    return pack(.3+.3*n01(h)+.12*(c-.5),.3+.25*(1-n01(h)),h,5.5)
def concrete():return photo('Concrete048',N,.5,gain=1.4)
def stone():return photo('Rock058',N,.18,gain=1.3)
def mossy():return photo('Rock063',N,.75,gain=1.2)
M=[plain,planks,bark,stone,mossy,metal,leather,cloth,fur,skin,leaf,ice,concrete,bone,chitin,moss,rusty,mail,linen,scalemail]
G=1024
def g_grass():return photo('Grass004',G,.8,gain=1.2)
def g_moss():return photo('Ground037',G,.8,gain=1.3)
def g_forest():
    p=photo('Ground103',G,.8,gain=1.3);im=np.zeros((G,G,3),'f4');hh=np.zeros((G,G),'f4');q=np.random.default_rng(5)
    for i in range(5200):
        x,y=q.integers(0,G,2);a=q.uniform(0,6.28);L=q.uniform(9,26);c=[(.42,.27,.13),(.5,.33,.16),(.33,.21,.11),(.36,.35,.15)][q.integers(0,4)]
        for ox in(-G,0,G):
            for oy in(-G,0,G):
                if -40<x+ox<G+40 and -40<y+oy<G+40:
                    A=(int(x+ox),int(y+oy));B=(int(x+ox+L*np.cos(a)),int(y+oy+L*np.sin(a)));cv2.line(im,A,B,c,1,cv2.LINE_AA);cv2.line(hh,A,B,float(q.uniform(.5,1)),1,cv2.LINE_AA)
    m=np.clip(hh*1.3,0,1)[...,None];p['c']=p['c']*(1-m)+im*m;p['n']=p['n']*(1-m*.5)+nrm(hh,1.2);p['h']=np.clip(p['h']*.6+hh*.4,0,1);return p
def g_dirt():
    p=photo('Ground103',G,.7,gain=1.);h=noise(G,14,seed=202);p['n']+=nrm(h,.5);p['c']=p['c']*.7+photo('Ground054',G,.7)['c']*.3
    im=np.zeros((G,G),'f4');q=np.random.default_rng(6);sh=np.zeros((G,G),'f4')
    for i in range(420):
        x,y=q.integers(0,G,2);r=q.integers(3,13);v=float(q.uniform(.45,.75))
        for ox in(-G,0,G):
            for oy in(-G,0,G):cv2.ellipse(im,(int(x+ox),int(y+oy)),(int(r),max(2,int(r*q.uniform(.7,.95)))),float(q.uniform(0,180)) if 0 else i*37%180,0,360,v,-1,cv2.LINE_AA)
    b=cv2.GaussianBlur(im,(0,0),1.6);m=np.clip(im*2,0,1)[...,None];p['c']=p['c']*(1-m)+(im[...,None]*np.array([1,.97,.92]))*m;p['n']+=nrm(b,7.);p['h']=np.clip(p['h']*.5+b,0,1);return p
def g_sand():
    p=photo('Ground054',G,.8,gain=1.);y,x=np.mgrid[0:G,0:G];rp=np.sin(y/G*6.2832*22+noise(G,3,seed=211)*2.2+np.sin(x/G*6.2832*2)*1.2);p['n']+=nrm(rp,.9);p['h']=n01(rp);p['c']=p['c']*(1+.06*rp[...,None]);return p
def g_rock():return photo('Rock058',G,.2,gain=1.5)
def g_snow():
    h=noise(G,4,seed=221)*1.4+noise(G,14,(1,.5),222)*.5+noise(G,110,seed=223)*.1;return pack(np.stack([.47+.05*n01(h),.49+.05*n01(h),.52+.03*n01(h)],-1),.55+.2*n01(noise(G,60,seed=224)),h,2.6)
def g_ash():
    p=photo('Rock058',G,.5,gain=1.1);a,b,i=voro(G,9,231);cr=np.exp(-((b-a)/.035)**2);h=-cr+noise(G,30,seed=232)*.12;p['c']=p['c']*.5+.22+noise(G,7,seed=233)[...,None]*.03-cr[...,None]*.25;p['n']=p['n']*.5+nrm(h,5.);p['h']=n01(h);p['r']=np.full((G,G),.93);return p
def g_mud():
    p=photo('Ground103',G,.6,gain=.8);h=noise(G,5,seed=241)+noise(G,16,seed=242)*.3;w=np.clip(-h*1.1,0,1);p['n']=p['n']*(1-w[...,None]*.85)+nrm(h,2.2)*(1-w[...,None]);p['r']=np.clip(.85-w*.75,.08,1);p['c']=p['c']*(1-.45*w[...,None]);p['h']=n01(h);return p
def g_ice():
    a,b,i=voro(G,6,251);cr=np.exp(-((b-a)/.018)**2);a2,b2,_=voro(G,17,252);c2=np.exp(-((b2-a2)/.03)**2);cl=n01(noise(G,3,seed=253));h=-cr*.6-c2*.15+cl*.2;return pack(np.stack([.36+.3*cr+.12*c2+.12*cl,.42+.28*cr+.12*c2+.12*cl,.48+.25*cr+.1*c2+.1*cl],-1),.1+.35*cl+.3*cr,h,3.)
T=[g_grass,g_moss,g_forest,g_dirt,g_sand,g_rock,g_snow,g_ash,g_mud,g_ice]
def build(L,name,n,only=None):
    A=[];B=[]
    for f in L:
        p=f();c=p['c'];mu=c.mean((0,1)).mean();c=np.clip(c/mu*.5,0,1);a=np.dstack([c,np.clip(p['r'],.03,1)]);nn=np.clip(p['n']*.5+.5,0,1);A.append(a);B.append(np.dstack([nn,p['h']]))
    A=np.concatenate(A);B=np.concatenate(B);k=len(L)
    for i in range(k):
        if only and i not in only:continue
        a=(A[i*n:(i+1)*n]*255).astype('u1');b=(B[i*n:(i+1)*n]*255).astype('u1')
        from PIL import Image
        Image.fromarray(a,'RGBA').save(f'{O}{name}{i:02d}_a.dat',format='WEBP',quality=(84 if n==512 else 74),method=5,exact=True);Image.fromarray(b).save(f'{O}{name}{i:02d}_n.dat',format='WEBP',quality=(88 if n==512 else 72),method=5)
    s=cv2.resize(A[...,:3],(256,256*k));sn=cv2.resize(np.clip(B,0,1),(256,256*k));w=np.concatenate([np.concatenate([s[i*256:(i+1)*256],sn[i*256:(i+1)*256]],0) for i in range(k)],1);cv2.imwrite(f'/tmp/s/{name}.png',(cv2.resize(w,None,fx=.42,fy=.42,interpolation=cv2.INTER_AREA)[...,::-1]*255).astype('u1'))
if __name__=='__main__':
    if sys.argv[1:]:build(M,'m',N,[int(q) for q in sys.argv[1:]])
    else:build(M,'m',N);build(T,'g',G)

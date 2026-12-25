# 1.7: земля и трава. Слои земли из снимков сверху (src/flora), кустики травы рисуем сами
import cv2,numpy as np
from florat import rd,flat,tile,wrapblur,O,K
rg=np.random.default_rng(11)
def layer(i,n,rough,dep=1.,sat=1.,hi=1.9):
    a=rd(n);a=tile(flat(a,120),.2);l=a.mean(2);mx=l.mean()*hi;k=np.where(l>mx,(mx+(l-mx)*.18)/np.maximum(l,1e-3),1.);cm=a.mean((0,1));a=a*k[...,None];wh=np.clip((l-mx)/(.12),0,1)[...,None];a=a*(1-wh*.7)+cm*(a.mean(2,keepdims=True)/cm.mean())*wh*.7;l=a.mean(2);a=np.clip(l[...,None]+(a-l[...,None])*sat,0,1);f=wrapblur(l,.9);h=np.clip((f-wrapblur(l,34))/(4.4*(f-wrapblur(l,34)).std())+.5,0,1);b=wrapblur(l,14);b=np.clip((b-wrapblur(l,80))/(4.4*(b-wrapblur(l,80)).std())+.5,0,1);h=h*.62+b*.38
    hs=wrapblur(h,1.1);gx=(np.roll(hs,-1,1)-np.roll(hs,1,1));gy=(np.roll(hs,-1,0)-np.roll(hs,1,0));s=.235*dep/max(gx.std(),1e-5);N=np.dstack([h,np.clip(gy*s*.5+.5,0,1),np.clip(-gx*s*.5+.5,0,1)])
    a=np.clip(a,0,1);cv2.imencode('.webp',(np.dstack([a,np.clip(rough+.12*(.5-h),0,1)])*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,90])[1].tofile(O+'g%02d_a.dat'%i);cv2.imencode('.webp',(N*255).astype(np.uint8),[cv2.IMWRITE_WEBP_QUALITY,92])[1].tofile(O+'g%02d_n.dat'%i)
    q=a[...,::-1];lin=np.where(q<=.04045,q/12.92,((q+.055)/1.055)**2.4).reshape(-1,3).mean(0);print(i,'TM vec3(%.3f,%.3f,%.3f)'%tuple(lin));return a
def blade(im,x,h,bend,w,c,b0,W,tw=0.):
    """одна травинка: изогнутая полоска с жилкой, у корня тёмная, к кончику светлее"""
    n=16;t=np.linspace(0,1,n);X=x+bend*t**1.9*h;Y=W*.995-h*t*(1-.10*abs(bend)*t);X+=np.sin(t*3+tw)*h*.015;d=np.gradient(np.c_[X,Y],axis=0);d/=np.linalg.norm(d,axis=1,keepdims=True);s=np.c_[-d[:,1],d[:,0]];ww=w*np.clip(np.minimum(1,.62+t*1.6)*(1-t**2.6),.04,1)
    P=np.c_[X,Y];L=P-s*ww[:,None];R_=P+s*ww[:,None]
    for i in range(n-1):
        k=b0+(1.12-b0)*np.clip((t[i]+.03)*1.25,0,1)**.8
        for A,B_,m in((L,P,.80),(P,R_,1.10)):
            q=np.array([A[i],B_[i],B_[i+1],A[i+1]]);cv2.fillConvexPoly(im,(q*16).astype(np.int32),(*[float(v*k*m) for v in c[::-1]],1.),cv2.LINE_AA,4)
def tuft(kind,W=1024):
    im=np.zeros((W,W,4),np.float32);N,H,bw,b0=[(74,(.42,.94),(4.2,7.2),.34),(56,(.45,.90),(4.,6.6),.34),(120,(.22,.60),(4.,6.6),.40),(46,(.40,.90),(3.2,5.4),.46)][kind];o=np.argsort(-rg.uniform(H[0],H[1],N));hs=np.sort(rg.uniform(H[0],H[1],N))[::-1]
    pal=[[(1,1,1),(.90,1.02,.88),(1.10,1.04,.78),(.82,.96,.92)],[(1,1,1),(1.14,1.06,.74),(.92,1,.86)],[(1,1,1),(.88,1.02,.86),(1.12,1.08,.76)],[(1.35,1.16,.80),(1.2,1.08,.78),(1.45,1.2,.86),(1.0,1.0,.8)]][kind]
    for i in range(N):
        h=hs[i]*W;x=W*(.5+rg.normal()*.125);bend=np.clip((x/W-.5)*2.2+rg.normal()*.30,-.62,.62);x=np.clip(x,W*.12,W*.88)
        if abs(x+bend*h-W/2)>W*.47:bend=np.sign(bend)*(W*.47-abs(x-W/2)*np.sign((x-W/2)*bend))/h
        c=np.array(pal[rg.integers(len(pal))])*rg.uniform(.80,1.12)*(.72+.34*i/N);blade(im,x,h,bend,rg.uniform(*bw),c,b0,W,rg.uniform(0,6))
        if kind==1 and i%5==0:   # метёлка
            X=x+bend*h;Y=W*.995-h*(1-.10*abs(bend))
            for j in range(16):a=rg.normal()*.9;q=j/15;cv2.ellipse(im,(int((X-bend*h*.16*q+a*7*(1-abs(q-.5)))*16),int((Y+h*.15*q)*16)),(int(2.6*16),int(6*16)),float(np.degrees(np.arctan(bend))+a*22),0,360,(.66,1.02,1.30,1.),-1,cv2.LINE_AA,4)
    return im
if __name__=='__main__':
    P=[layer(0,'gd0',.80,1.05,.9),layer(1,'gd1',.86,1.35,.9),layer(2,'gd2',.88,1.15,1.,1.35),layer(3,'gd3',.84,1.1)]
    T=[]
    for k in range(4):
        l=tuft(k);l=cv2.resize(l,(512,512),interpolation=cv2.INTER_AREA);al=l[...,3];q=np.where((al>.5)[...,None],l[...,:3]/np.maximum(al,1e-3)[...,None],0).astype(np.float32);w=(al>.5).astype(np.float32)
        for z in(1.2,3,9,30):
            qb=cv2.GaussianBlur(q,(0,0),z);wb=cv2.GaussianBlur(w,(0,0),z);m=(w<.5)&(wb>.01);q=np.where(m[...,None],qb/np.maximum(wb,1e-4)[...,None],q);w=np.where(m,1,w).astype(np.float32)
        T.append(np.dstack([np.clip(q/1.6,0,1),al]))
    T=np.concatenate(T);cv2.imwrite(O+'tuft_a.webp',(np.clip(T,0,1)*255).astype(np.uint8))
    v=np.hstack([T[i*512:i*512+512,:,:3]*1.6*np.array([.10,.42,.34])*2*T[i*512:i*512+512,:,3:]+(1-T[i*512:i*512+512,:,3:])*.72 for i in range(4)]);g=np.hstack([cv2.resize(np.tile(p,(2,2,1)),(512,512),interpolation=cv2.INTER_AREA) for p in P]);cv2.imwrite('/tmp/fl/gr.jpg',np.clip(np.vstack([v,g]),0,1)*255)

# Контуры твёрдых предметов по их моделям: срез на высоте тела -> круги вдоль границы -> data/cols.json
import numpy as np, json, glob, os
from scipy.ndimage import distance_transform_edt as edt, label, binary_erosion
C=.1; R=.34
SKIP={'r_skel','bones','b_rug','flower1','rope_exit','pier','r_grave','bag','ribs','b_garden'}
KEEP={'door_ice':[[-3.4,0,1.3],[3.4,0,1.3]],'r_grave':[[0,-.75,.4]]}
out=dict(KEEP)
for f in sorted(glob.glob('/tmp/cols/*')):
    n=os.path.basename(f)
    if n in SKIP or n in KEEP: continue
    F=np.fromfile(f,np.float32).reshape(-1,3,3); y0,y1=.32,1.45
    F=F[(F[:,:,1].max(1)>y0)&(F[:,:,1].min(1)<y1)]
    if len(F)==0: print(n,'пусто'); continue
    P=[]
    for t in F:
        e=max(np.linalg.norm(t[1]-t[0]),np.linalg.norm(t[2]-t[0]),np.linalg.norm(t[2]-t[1])); k=min(160,max(2,int(e/.05)+1)); u=np.linspace(0,1,k); a,b=np.meshgrid(u,u); m=a+b<=1.0001; a,b=a[m],b[m]
        q=t[0]+np.outer(a,t[1]-t[0])+np.outer(b,t[2]-t[0]); P.append(q[(q[:,1]>y0)&(q[:,1]<y1)])
    P=np.concatenate(P)
    if len(P)==0: print(n,'пусто'); continue
    lo=P[:,[0,2]].min(0)-1.4; sz=((P[:,[0,2]].max(0)+1.4-lo)/C).astype(int)+1; g=np.zeros(sz,bool); i=((P[:,[0,2]]-lo)/C).astype(int); g[i[:,0],i[:,1]]=1
    free=edt(~g)*C>R+.02; L,_=label(free); reach=L==L[0,0]                 # куда вообще может дойти человек
    cov=edt(~reach)*C<=R+.05 if reach.any() else free                        # что он при этом заметает
    solid=~cov; solid|=g
    b=solid&~binary_erosion(solid,iterations=1); pts=np.argwhere(b)*C+lo+C/2; r=.16; sel=[]
    left=np.ones(len(pts),bool); d_in=edt(solid)*C
    order=np.lexsort((pts[:,1],pts[:,0]))
    for j in order:
        if not left[j]: continue
        sel.append(pts[j]); left&=np.hypot(*(pts-pts[j]).T)>.24
    # большие сплошные тела дополняем внутренними кругами, чтобы не провалиться внутрь
    big=[]; D=d_in.copy()
    while D.max()>.42 and len(big)<14:
        k=np.unravel_index(D.argmax(),D.shape); rr=D[k]; c=np.array(k)*C+lo+C/2; big.append([c[0],c[1],rr-.02]); X,Y=np.indices(D.shape); D[np.hypot(X-k[0],Y-k[1])*C<rr]=0
    keep=[p for p in sel if not any(np.hypot(p[0]-q[0],p[1]-q[1])<q[2]-.12 for q in big)]
    out[n]=[[round(float(p[0]),2),round(float(p[1]),2),r] for p in keep]+[[round(float(a),2) for a in q] for q in big]
    print(n,len(out[n]),'сторона',(sz*C-2.8).round(1))
json.dump(out,open(os.path.join(os.path.dirname(__file__),'..','data','cols.json'),'w'))

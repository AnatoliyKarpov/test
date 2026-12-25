# 1.7: костёр: закопчённые камни, зола, обугленные поленья шалашом; огонь отдельно: языки, угли, жар в трещинах
import sys;ARG=sys.argv[1:];sys.argv=[sys.argv[0]]
from trees7 import *
from trees7 import T as _T
import trees7
F7={}
def vp(f):F7[f.__name__]=f;return f
R=lambda s:np.random.default_rng(s)
def logq(a,b,r,k,heat=None,grow=0.,seg=9):
    """полено: снаружи кора, к огню обугливается; heat: сколько жара в трещинах у огня"""
    a=np.array(a,float);b=np.array(b,float);g=R(k);n=7;w=g.normal(size=3)*.012;P=[a+(b-a)*t+w*math.sin(t*3) for t in np.linspace(0,1,n)];rr=[r*(1+.10*math.sin(t*9+k))*(1-.12*t)+grow for t in np.linspace(0,1,n)];o=[]
    cut=3   # до середины кора, дальше уголь
    if heat is None:o+=[bt(P[:cut+1],rr[:cut+1],[SPR,OAK,SPR,PIN,BIR][k%5],1,.55,seg,(.95,.90,.84),(.22,.20,.19))]
    c=bt(P[cut:],[x*(.96 if heat is None else 1.) for x in rr[cut:]],CHR,1,.42,seg,(.95,.95,.95),(1.35,1.35,1.4) if heat is None else (.9,.9,.9))
    c.rp[:,:2]=c.rp[:,[1,0]]*[1.25,1.]+[k*.37,k*.21]   # трещины угля вдоль полена
    if heat is not None:c.rp[:,2]=heat*np.linspace(.12,1,n-cut).repeat(seg+1)
    o.append(c)
    if heat is None:
        for p,q_,x,cl,m_ in((P[0],P[1],rr[0],(1.05,.86,.60),'planks'),(P[-1],P[-2],rr[-1]*.96,None,None)):
            d=nz(p-q_);u=nz(np.cross(d,[.2,.3,.9]));v=np.cross(d,u);ring=[p+x*(math.cos(t)*u+math.sin(t)*v) for t in np.linspace(0,2*math.pi,seg+1)[:-1]];f=[(j,(j+1)%seg,seg) for j in range(seg)]
            if m_:E=Part(ring+[p+d*.004],f,'#c9a068',n=np.array([d]*(seg+1)),mat='planks',smooth=True);E.c[-1]=lin('#8a6238')
            else:E=part(ring+[p+d*.01],f,[(.8,.8,.8)]*(seg+1),[d]*(seg+1),[(.5+.4*math.cos(t),.5+.4*math.sin(t)) for t in range(seg)]+[(.5,.5)],[0]*(seg+1),CHR)
            o.append(E)
    return o
LG=[]   # шалаш: где лежат поленья
for i in range(6):a=i/6*6.283+[.0,.18,-.15,.1,-.12,.2][i];L_=[.62,.58,.66,.60,.55,.64][i];LG.append(((math.cos(a)*.40,math.sin(a)*.40,.045),(math.cos(a+.35)*-.05,math.sin(a+.35)*-.05,.40+.05*(i%3)),.050+.010*(i%3),i))
for i,(a,s) in enumerate(((.55,.30),(2.7,.28))):LG.append(((math.cos(a)*s*1.75,math.sin(a)*s*1.75,.055),(-math.cos(a)*s*.55,-math.sin(a)*s*.55,.07),.055,7+i))
@vp
def b_campfire():
    g=R(3);o=[];n=11;a=0
    for i in range(n):
        a=i/n*6.283+g.uniform(-.10,.10);r=g.uniform(.125,.185);st=rock(r,['#74746f','#66686a','#7d7a70','#5c5e60'][i%4],2,.30,(g.uniform(.85,1.25),g.uniform(.8,1.0),g.uniform(.62,.85)),i*3+1,'#5f7440' if i%4==1 else None);st.smooth=True
        d=np.array([math.cos(a),math.sin(a)]);st.tr((0,0,0),(g.uniform(-14,14),g.uniform(-14,14),g.uniform(0,360)));inn=np.clip(-(st.v[:,:2]@d)/r*.9+.25,0,1)*np.clip(.3+st.v[:,2]/r,0.15,1);st.c=st.c*(1-.82*inn)[:,None];st.tr((d[0]*g.uniform(.55,.62),d[1]*g.uniform(.55,.62),.045));o.append(st)
    # зола и угли: бугристый круг
    V=[(0,0,.075)];C=[lin('#8f8b86')];K=22
    for j,rr in enumerate((.10,.20,.31,.42,.52,.62)):
        for i in range(K):t=i/K*6.283;V.append((rr*math.cos(t)*(1+.05*math.sin(5*t)),rr*math.sin(t)*(1+.05*math.sin(5*t)),[.070,.058,.046,.030,.012,-.03][j]+g.uniform(-.010,.010)));k=g.uniform(.35,1);C.append(lin('#2a2624')*(1-k)+lin(['#a8a39c','#7d7872','#55504b','#3a3531','#332c26','#332c26'][j])*k)
    F=[(0,1+i,1+(i+1)%K) for i in range(K)]+[(1+j*K+i,1+j*K+(i+1)%K,1+(j+1)*K+(i+1)%K,1+(j+1)*K+i) for j in range(5) for i in range(K)];A=Part(V,[tuple(f) for f in F],'#fff',mat='plain');A.c=np.array(C);o.append(A)
    for i in range(16):t=g.uniform(0,6.28);r=g.uniform(.05,.36);s=g.uniform(.018,.040);p=rock(s,'#171514',2,.35,(1.2,.9,.8),40+i,mat='stone').tr((r*math.cos(t),r*math.sin(t),.075-.07*r));o.append(p)
    for a_,b_,r,k in LG:o+=logq(a_,b_,r,k)
    for i in range(5):t=g.uniform(0,6.28);r=g.uniform(.30,.46);d=g.uniform(0,6.28);o.append(bt([(r*math.cos(t),r*math.sin(t),.05),(r*math.cos(t)+.09*math.cos(d),r*math.sin(t)+.09*math.sin(d),.06),(r*math.cos(t)+.18*math.cos(d),r*math.sin(t)+.18*math.sin(d),.05)],[.012,.010,.004],CHR,1,.3,5))
    return o
def emb(g,n,R0,z,s=(.022,.045)):
    o=[]
    for i in range(n):
        t=g.uniform(0,6.28);r=R0*math.sqrt(g.uniform(0,1));x=g.uniform(*s);p=rock(x,'#fff',1,.35,(1.2,.9,.7),70+i);m=len(p.v);h=g.uniform(.5,1.)*(1-.5*r/R0);uv=np.c_[p.v[:,0]*9+i*.37,p.v[:,1]*9+p.v[:,2]*7];q=part(p.v+[r*math.cos(t),r*math.sin(t),z-.12*r],p.f,[(1.,.95,.9)]*m,[nz(v) for v in p.v],uv,[h]*m,CHR);o.append(q)
    return o
@vp
def fx_fire():
    g=R(8);o=[]
    for a_,b_,r,k in LG:o+=logq(a_,b_,r,k,1.,.0035)
    o+=emb(g,34,.30,.088)
    return o+[flames([(0,0,.10,1.02),(.10,.05,.10,.74),(-.09,.07,.10,.80),(.02,-.12,.09,.66),(-.15,-.05,.08,.48),(.17,-.04,.08,.46),(.04,.17,.08,.44)])]
if __name__=='__main__':
    for n in(ARG or F7):reset();trees7.q=np.random.default_rng(sum(map(ord,n)));P=F7[n]();to_mesh(P,n,n=='b_campfire',16,.35);export(n);print(n,sum(len(p.f)*2 for p in P))

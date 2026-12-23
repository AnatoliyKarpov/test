# синтез звуков: модальный синтез, шумы, форманты, свёрточная реверберация
import ctypes,numpy as np,soundfile as sf,os,sys
from scipy.signal import butter,sosfilt,sosfiltfilt,fftconvolve
_d=os.path.dirname(os.path.abspath(__file__));os.system(f'gcc -O3 -shared -fPIC -o /tmp/svf.so {_d}/svf.c');_c=ctypes.CDLL('/tmp/svf.so')
SR=44100;OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio','sfx');os.makedirs(OUT,exist_ok=True)
R=np.random.default_rng(5);T=lambda d:np.arange(int(d*SR))/SR;N=lambda d:R.normal(size=int(d*SR))
def f(x,lo=None,hi=None,o=2):
    if lo and hi:s=butter(o,[lo,hi],'band',fs=SR,output='sos')
    elif lo:s=butter(o,lo,'high',fs=SR,output='sos')
    else:s=butter(o,hi,'low',fs=SR,output='sos')
    return sosfilt(s,x)
def env(d,a=.003,k=6,p=1.):t=T(d);return np.minimum(1,t/a)*np.exp(-k*(t/d)**p)
def modes(d,fs,am,dec,a=.001):
    t=T(d);return sum(m*np.sin(6.2832*q*t+R.uniform(0,6))*np.exp(-t/c) for q,m,c in zip(fs,am,dec))*np.minimum(1,t/a)
def mix(*xs):
    n=max(len(x)+o for x,o in xs);y=np.zeros(n)
    for x,o in xs:y[o:o+len(x)]+=x
    return y
at=lambda x,s:(x,int(s*SR))
def verb(x,t=1.2,wet=.3,dark=4000):
    n=int(SR*t);ir=N(t)*np.exp(-6.5*np.arange(n)/n);ir=f(ir,120,dark);ir/=np.sqrt((ir**2).sum());y=np.r_[x,np.zeros(n)];return y+fftconvolve(y,ir)[:len(y)]*wet
def bell(fr,d,b=1.):
    r=[.5,1,1.19,1.5,2,2.52,2.66,3.01,4.1,5.4,6.8,8.2];a=[.6,1,.7,.35,.8,.3,.25,.3,.22,.16,.1,.07];return modes(d,[fr*q for q in r],a,[d*.42/(1+.55*i*b) for i in range(12)])+f(N(d),1500)*env(d,.001,160)*.35
def sav(n,x,q=4,pk=.85,st=False,loop=False):
    x=np.asarray(x);x=x/(abs(x).max()+1e-9)*pk
    if not loop:
        k=min(len(x)//4,int(.02*SR));w=np.linspace(1,0,k);x[-k:]*=w if x.ndim==1 else w[:,None]
    p=f'{OUT}/{n}';sf.write(p+'.wav',x,SR);os.system(f'ffmpeg -loglevel error -y -i {p}.wav -c:a libvorbis -q:a {q} {p}.ogg');os.remove(p+'.wav')
def loop(x,x_=2.):
    k=int(x_*SR);y=x[:-k].copy();w=np.sqrt(np.linspace(0,1,k));w=w if x.ndim==1 else w[:,None];y[:k]=y[:k]*w+x[-k:]*np.sqrt(1-w**2);return y
def slow(d,rate,lo=0,hi=1):
    n=int(d*rate)+4;return np.interp(np.linspace(0,n-3,int(d*SR)),np.arange(n),R.uniform(lo,hi,n))
def smooth(x,ms):k=max(1,int(ms*SR/1000));return np.convolve(x,np.hanning(k)/np.hanning(k).sum(),'same')
def svf(x,fc,res=.3):
    # простой резонансный фильтр с плавающей частотой
    x=np.ascontiguousarray(x,float);g=np.ascontiguousarray(2*np.sin(np.pi*np.minimum(np.broadcast_to(fc,x.shape),SR/6)/SR),float);y=np.zeros(len(x))
    P=ctypes.POINTER(ctypes.c_double);_c.svf(x.ctypes.data_as(P),g.ctypes.data_as(P),ctypes.c_double(res),y.ctypes.data_as(P),len(x));return y
def voice(d,f0,form,noise=.2,rough=0.,jit=.02):
    t=T(d);p=np.cumsum(np.broadcast_to(f0,t.shape)*(1+jit*(slow(d,28)-.5)*2))/SR;s=sum(np.sin(6.2832*p*k+R.uniform(0,.5))/k**.9 for k in range(1,26));
    if rough:s*=1+rough*np.sign(np.sin(6.2832*np.cumsum(np.broadcast_to(f0,t.shape)*.5*(1+.1*slow(d,40)))/SR))
    s=s/3+N(d)*noise;return sum(f(s,max(40,q-w),q+w)*a for q,w,a in form)
# ---- шаги ----
def crunch(d,n,lo,hi,a=1.):
    y=np.zeros(int(d*SR))
    for _ in range(n):
        p=int(R.beta(1.6,2.6)*len(y)*.8);q=f(N(.03),lo,hi)*env(.03,.001,7)*R.uniform(.3,1);y[p:p+len(q)]+=q[:len(y)-p]
    return y*a
for i in range(1,4):
    sav(f'step_grass{i}',crunch(.2,26,900,5200)*.6+f(N(.2),80,320)*env(.2,.004,14)*1.2,3,.5)
    sav(f'step_dirt{i}',crunch(.16,12,500,2600)*.5+f(N(.16),60,240)*env(.16,.003,12)*2,3,.55)
    sav(f'step_snow{i}',crunch(.26,60,1800,7500)*.8+f(N(.26),150,500)*env(.26,.03,8)*.8,3,.5)
    sav(f'step_wood{i}',modes(.2,[R.uniform(105,130),210,340,520],[1,.6,.35,.2],[.05,.035,.02,.012])+f(N(.2),400,2500)*env(.2,.001,40)*.4,3,.6)
    sav(f'step_stone{i}',f(N(.12),900,4200)*env(.12,.001,22)+modes(.12,[180,410],[.6,.3],[.02,.012]),3,.5)
    q=f(N(.4),350,2400)*env(.4,.02,7);sav(f'step_water{i}',mix((q,0),*[at(np.sin(6.28*np.cumsum(np.linspace(a,a*2,int(.05*SR)))/SR)*env(.05,.005,5)*.35,s) for s,a in((.08,420),(.17,610),(.24,520))]),3,.55)
    w=N(.3)*np.exp(-((T(.3)-.12)/.055)**2);sav(f'swing{i}',svf(w,400+1900*np.exp(-((T(.3)-.12)/.06)**2)*R.uniform(.8,1.2),.35),3,.55)
    sav(f'hit_flesh{i}',f(N(.25),60,300)*env(.25,.001,11)*3+f(N(.25),700,2600)*env(.25,.001,26)*.7+modes(.25,[R.uniform(70,95)],[1.6],[.05]),4,.8)
    b=R.uniform(.9,1.12);sav(f'chop{i}',modes(.4,[190*b,372*b,611*b,905*b,1420*b],[1,.8,.55,.35,.2],[.06,.045,.03,.02,.012])+f(N(.4),1200,5000)*env(.4,.0008,60)*.9+at(crunch(.3,10,900,4000,.3),0)[0][:1]*0,4,.85)
    b=R.uniform(.9,1.15);sav(f'mine{i}',modes(.5,[1180*b,1930*b,2870*b,4210*b],[.7,.6,.5,.3],[.05,.04,.03,.02])+f(N(.5),300,1500)*env(.5,.001,26)*1.4+np.r_[np.zeros(1500),crunch(.4,18,1500,6000,.5),np.zeros(9000)][:int(.5*SR)],4,.85)
    sav(f'thunder{i}',verb(f(N(4.5),30,170)*np.exp(-T(4.5)*.9)*(.35+slow(4.5,7)**2*1.8)*6+f(N(4.5),300,2200)*env(4.5,.004,30)*(.5 if i>1 else 1.6),3,.4,900),4,.95)
for i in(1,2):
    b=R.uniform(.9,1.1);sav(f'hit_metal{i}',verb(modes(.8,[620*b,1410*b,2390*b,3620*b,5210*b],[.7,.8,.6,.45,.3],[.16,.13,.1,.07,.05])+f(N(.8),1500,7000)*env(.8,.0008,70),.7,.15),4,.8)
    sav(f'hurt{i}',voice(.32,np.linspace(190,120,int(.32*SR))*(1 if i==1 else 1.15),((620,130,1.),(1150,160,.6),(2500,300,.22)),.25,.3)*env(.32,.012,4.5),4,.7)
    sav(f'growl{i}',voice(1.0,62+26*slow(1.,5),((340,140,1.),(780,200,.6),(1700,400,.25)),.5,.7,.06)*env(1.,.08,3.2),4,.8)
sav('parry',verb(bell(880,1.2,.8)+f(N(1.2),2500)*env(1.2,.001,70)*.8,1.,.25),4,.85)
sav('block',modes(.35,[140,265,430,690],[1,.8,.5,.3],[.07,.05,.03,.02])+f(N(.35),500,3000)*env(.35,.001,30),4,.8)
cr=np.zeros(int(2.6*SR));
for _ in range(46):
    p=int((1-R.beta(3,1.5))*0+R.uniform(0,1)**.7*1.5*SR);q=modes(.1,[R.uniform(250,900)],[1],[.012])+f(N(.1),800,4000)*env(.1,.001,30)*.5;cr[p:p+len(q)]+=q*R.uniform(.1,.7)
wh=f(N(2.6),200,1800)*np.exp(-((T(2.6)-1.45)/.25)**2)*.9;im=np.zeros(int(2.6*SR));q=f(N(.9),40,260)*env(.9,.002,8)*5+crunch(.9,60,900,5000,.8);im[int(1.62*SR):int(1.62*SR)+len(q)]+=q
sav('tree_fall',verb(cr+wh+im,1.2,.2,2500),4,.9)
sav('break_wood',mix(at(modes(.3,[160,300,520,830],[1,.8,.6,.4],[.07,.05,.03,.02]),0),at(crunch(.5,40,500,4200,1.),.01),at(modes(.2,[230,410],[.6,.4],[.04,.03]),.12)),4,.85)
sav('break_stone',mix(at(f(N(.8),60,400)*env(.8,.002,8)*3,0),at(crunch(.8,60,700,4000,.9),.02)),4,.9)
sav('bow_draw',crunch(.5,24,300,1200,.6)+f(N(.5),300,900)*np.linspace(0,.35,int(.5*SR)),3,.4)
sav('bow_shoot',modes(.3,[118,236,355],[1,.5,.3],[.06,.04,.03])+f(N(.3),900,5000)*env(.3,.002,18)*.6,4,.7)
sav('arrow_hit',modes(.25,[320,690,1100],[1,.6,.3],[.04,.02,.01])+f(N(.25),1000,5000)*env(.25,.0008,50),4,.7)
sav('roll',f(N(.45),150,1300)*np.exp(-((T(.45)-.17)/.09)**2)+crunch(.45,24,700,3200,.4),3,.5)
sav('death',verb(voice(1.1,np.linspace(170,70,int(1.1*SR)),((560,130,1.),(1000,160,.6)),.35,.3)*env(1.1,.03,3.4)+.5*np.sin(6.28*np.cumsum(np.linspace(90,35,int(1.1*SR)))/SR)*env(1.1,.01,3),2.2,.6,1500),4,.85)
sav('eat',mix(*[at(crunch(.13,16,600,3600,1.),s) for s in(0,.24,.47)]),3,.55)
sav('drink',mix(*[at(np.sin(6.28*np.cumsum(np.linspace(280,520,int(.09*SR)))/SR)*env(.09,.015,3)+f(N(.09),300,1500)*.12,s) for s in(0,.2,.4)]),3,.55)
sav('pickup',modes(.18,[520,780],[1,.7],[.05,.04],.004)+f(N(.18),1500,6000)*env(.18,.002,24)*.35,3,.45)
sav('craft',verb(mix(*[at(modes(.25,[290*q,560*q,980*q],[1,.6,.3],[.05,.035,.02])+f(N(.25),1200,5000)*env(.25,.0008,50)*.6,s) for s,q in((0,1),(.19,1.1),(.38,.95),(.52,1.2))]),.6,.15),4,.7)
def pluck(fr,d=1.6,br=.5):
    n=int(SR/fr);b=R.uniform(-1,1,n);y=np.zeros(int(d*SR));b=f(np.r_[b,b],None,min(9000,fr*12))[n:]
    for i in range(0,len(y),n):
        m=min(n,len(y)-i);y[i:i+m]=b[:m];b=.996*(b*(1-br*.5)+np.roll(b,1)*br*.5)
    return y
sav('learn',verb(mix(*[at(pluck(q)*.8+bell(q*2,1.6,1.2)*.22,s) for q,s in((293.7,0),(440,.13),(587.3,.26),(698.5,.39),(880,.56))]),2.2,.5),4,.75)
sav('quest',verb(mix(at(bell(196,3.2,.7),0),at(pluck(293.7,2.2),.05),at(pluck(440,2.2),.3)),2.6,.5,3000),4,.75)
sav('skill',verb(mix(at(pluck(587.3,1.),0),at(pluck(880,1.2),.12)),1.5,.4),4,.5)
sav('ui_click',modes(.07,[900,1500],[1,.5],[.012,.008]),3,.35);sav('ui_open',f(N(.22),500,3000)*np.exp(-((T(.22)-.09)/.04)**2)+modes(.22,[330],[.25],[.05]),3,.35);sav('ui_close',f(N(.18),300,2000)*np.exp(-((T(.18)-.05)/.03)**2),3,.3)
sav('ui_fail',modes(.3,[170,176],[1,.8],[.08,.08],.004),3,.5);sav('think',verb(modes(.9,[392,466.2],[.6,.5],[.3,.25],.03),1.6,.5),3,.45)
sav('build',modes(.35,[150,290,470],[1,.7,.4],[.08,.05,.03])+f(N(.35),500,3500)*env(.35,.001,35)*.7,4,.8)
t=T(.9);sav('door',svf(N(.9)*.3+np.sign(np.sin(6.28*np.cumsum(60+50*slow(.9,6))/SR))*.5,700+500*slow(.9,5),.12)*np.exp(-((t-.35)/.25)**2)+np.r_[np.zeros(int(.7*SR)),modes(.2,[120,240],[2,1],[.05,.03])*3,np.zeros(99)][:len(t)],4,.55)
sav('chest',mix(at(crunch(.35,18,300,1500,.5),0),at(modes(.3,[170,330],[1,.5],[.06,.04]),.22)),4,.6)
sav('bell_big',verb(mix(at(bell(73,9,.45),0),at(bell(146.5,7,.6)*.4,0)),5,.7,3000),5,.95);sav('chime',verb(bell(392,3.,.7),2.2,.4),4,.7);sav('bell_mid',verb(bell(147,5,.55),3.5,.6,3500),4,.85)
sav('radio',f(N(.7),700,3800)*(.3+(R.random(int(.7*SR))<.002)*8+.6*slow(.7,30)**3)*env(.7,.01,1.6),3,.5)
sav('teleport',verb(sum(np.sin(6.28*np.cumsum(q*(1+.9*T(1.6)**2))/SR)*a for q,a in((110,1),(165,.7),(220,.5),(331,.3)))*np.sin(np.pi*T(1.6)/1.6)**1.5+bell(294,1.6)*.5,3,.7),4,.75)
sav('reson',verb(np.sin(6.28*np.cumsum(900*np.exp(-T(.6)*7)+90)/SR)*env(.6,.002,5)+bell(700,.6)*.25,1.2,.35),4,.85)
sav('boom',verb(f(N(1.6),25,220)*env(1.6,.002,6)*5+f(N(1.6),400,3000)*env(1.6,.001,16)*1.3,1.8,.35,1500),4,.97)
sav('slam',verb(np.sin(6.28*np.cumsum(90*np.exp(-T(1.1)*5)+32)/SR)*env(1.1,.002,5)*1.6+f(N(1.1),60,600)*env(1.1,.002,9)*2+crunch(1.1,50,500,3000,.6),1.2,.3,1500),4,.97)
sav('cast',verb(svf(N(1.1)*.5,300+2200*(T(1.1)/1.1)**2,.12)*np.sin(np.pi*np.minimum(1,T(1.1)/1.1))**.7+sum(np.sin(6.28*q*T(1.1)*(1+.2*T(1.1))) for q in(220,277,330))*.12*T(1.1),1.6,.4),4,.7)
sav('fire_start',f(N(1.),200,2400)*np.exp(-((T(1.)-.25)/.18)**2)+crunch(1.,50,1000,6000,.6),4,.7)
def howl():
    d=2.8;t=T(d);p=300+190*np.sin(np.pi*np.minimum(1,t/1.1)*.5)-110*np.maximum(0,t-1.9);return verb(voice(d,p*(1+.012*np.sin(t*33)),((520,130,1.),(980,150,.5)),.06,0,.004)*np.sin(np.pi*t/d)**.6,3,.8,2500)
sav('howl',howl(),4,.7);sav('boar',voice(.7,85+40*slow(.7,14),((420,150,1.),(1250,260,.8),(2600,400,.4)),.9,.8,.09)*(.3+slow(.7,18)**2)*env(.7,.02,2.),4,.75)
sav('deer',voice(.9,np.linspace(420,330,int(.9*SR)),((700,140,1.),(1500,250,.5)),.25,.4,.03)*env(.9,.05,3),4,.5)
sav('moan',verb((f(N(2.2),500,1100)*.8+f(N(2.2),1800,3200)*.35)*(.2+slow(2.2,6)**2)*np.sin(np.pi*T(2.2)/2.2)+voice(2.2,88-20*T(2.2)/2.2,((420,90,1.),(800,120,.4)),.2,.1,.02)*np.sin(np.pi*T(2.2)/2.2)*.6,2.4,.6,3000),4,.7)
sav('creak',verb(svf(np.sign(np.sin(6.28*np.cumsum(26+22*slow(1.5,4))/SR)),420+420*slow(1.5,4),.06)*np.sin(np.pi*T(1.5)/1.5)+voice(1.5,55,((260,90,1.),),.3,.5)*.5*np.sin(np.pi*T(1.5)/1.5),1.6,.35,2500),4,.75)
sav('gurgle',verb(voice(1.3,70+20*slow(1.3,6),((380,110,1.),(720,150,.6)),.35,.6,.08)*(.35+.65*(np.sin(6.28*np.cumsum(9+8*slow(1.3,5))/SR)>0))*np.sin(np.pi*T(1.3)/1.3)**.6,1.,.25,2500),4,.75)
sav('beep',verb(mix(*[at(np.sign(np.sin(6.28*q*T(.07)))*env(.07,.002,1.5)*.4+np.sin(6.28*q*2*T(.07))*.3,s) for q,s in((740,0),(990,.1),(620,.2))]),.6,.3),3,.45);sav('shard',verb(mix(at(bell(1180,1.4,.9),0),at(bell(1770,1.1)*.5,0)),2,.5),4,.55)
def roar(d,b,ro,fm):
    t=T(d);p=b*(1+.5*np.sin(np.pi*np.minimum(1,t/d*1.4))+.15*slow(d,8));return verb(np.tanh((voice(d,p,fm,.7,ro,.07)+voice(d,p*.5,((180,80,1.),(420,120,.7)),.3,.4,.05))*1.6)*np.minimum(1,t/.12)*np.exp(-2.6*np.maximum(0,t/d-.45)),2.8,.5,2200)
sav('roar1',roar(2.6,95,.5,((480,150,1.),(1050,220,.7),(2300,400,.3))),4,.97);sav('roar2',roar(3.,48,.9,((260,110,1.),(610,160,.8),(1500,300,.3))),4,.97);sav('roar3',mix(at(roar(3.4,38,.7,((210,80,1.),(900,260,.5),(3100,500,.3))),0),at(verb(bell(55,3.4),2.8,.5)*.35,.2)),4,.97)
hb=mix(*[at(np.sin(6.28*np.cumsum(70*np.exp(-T(.2)*9)+40)/SR)*env(.2,.004,6)*g,s) for s,g in((0,1),(.22,.7))]);sav('heart',np.r_[hb,np.zeros(int(.4*SR))],3,.8)
d=5.;sav('hush_in',(np.cumsum(N(d))*0+f(N(d),40,6000)*(T(d)/d)**3*.8+np.sin(6.28*np.cumsum(420*np.exp(-T(d)*.6)+36)/SR)*.5*np.sin(np.pi*T(d)/d)),4,.85);sav('hush_out',verb(bell(110,4.,.6)+f(N(4.),200,3000)*env(4.,.4,5)*.4,3,.5),4,.75)
sav('drill',(np.sign(np.sin(6.28*np.cumsum(62+5*slow(1.2,9))/SR))*.4+f(N(1.2),600,3500)*.5)*np.sin(np.pi*T(1.2)/1.2)**.4,3,.5)
# ---- петли ----
def st(l,r):return np.stack([l,r],1)
def wind(d,lo,hi,res,g=.35):
    c=[];
    for k in range(2):
        fc=lo+(hi-lo)*smooth(slow(d,.45),900)**1.5;c.append(svf(N(d),fc,res)*(g+smooth(slow(d,.4),700)))
    return st(*c)
sav('amb_wind',loop(wind(30,220,620,.55)),3,.55,loop=True);w=wind(30,380,1150,.13,.2);sav('amb_snow',loop(w+wind(30,250,700,.6)*.7),3,.65,loop=True)
def birds():
    d=36;y=wind(d,300,900,.8)*.05
    for _ in range(34):
        s=R.uniform(0,d-3);k=R.integers(0,4);pan=R.uniform(.1,.9);g=R.uniform(.12,.5);o=[]
        base=R.uniform(2300,4300)
        for j in range(R.integers(2,8)):
            L=R.uniform(.05,.16);t=T(L);sw=R.uniform(-.25,.35);q=np.sin(6.28*np.cumsum(base*R.uniform(.9,1.15)*(1+sw*t/L+(.06*np.sin(t*260) if k==1 else 0)))/SR)*np.sin(np.pi*t/L);o+=[q,np.zeros(int(R.uniform(.03,.12)*SR))]
        q=verb(np.concatenate(o),1.4,.5,5000)*g;i=int(s*SR);q=q[:len(y)-i];y[i:i+len(q),0]+=q*(1-pan);y[i:i+len(q),1]+=q*pan
    return y
sav('amb_birds',loop(birds()),3,.5,loop=True)
def night():
    d=30;t=T(d);y=wind(d,180,420,.7)*.06
    for q,r,p in((4100,31,.3),(4480,27,.7),(3850,36,.5)):
        c=np.sin(6.28*q*t)*np.maximum(0,np.sin(6.28*r*t))**2*smooth((np.sin(6.28*t*R.uniform(.25,.5)+R.uniform(0,6))>-.2)*1.,40)*.05;y[:,0]+=c*(1-p);y[:,1]+=c*p
    for s,p in((5,.2),(17,.8),(24,.4)):
        o=np.concatenate([np.sin(6.28*np.cumsum(np.full(int(L*SR),390.)*(1-.05*np.linspace(0,1,int(L*SR))))/SR)*np.sin(np.pi*np.linspace(0,1,int(L*SR)))*.22 if L>0 else np.zeros(int(-L*SR)) for L in(.35,-.3,.16,-.08,.5)]);o=verb(o,2.5,.9,1800);i=int(s*SR);o=o[:len(y)-i];y[i:i+len(o),0]+=o*(1-p);y[i:i+len(o),1]+=o*p
    return y
sav('amb_night',loop(night()),3,.5,loop=True)
def sea():
    d=32;y=np.zeros((int(d*SR),2));t=T(d)
    for c in(0,1):
        for k,(P,ph) in enumerate(((8.,0),(10.67,2.),(6.4,4.))):
            e=np.maximum(0,np.sin(6.2832*t/P+ph+c*.4));y[:,c]+=f(N(d),120,900)*e**2*.7+f(N(d),900,6000)*np.maximum(0,np.sin(6.2832*t/P+ph-.7+c*.4))**5*.5
    return y
sav('amb_sea',loop(sea()),3,.6,loop=True)
def swamp():
    d=30;y=night()[:int(d*SR)]*.45
    for _ in range(46):
        s=R.uniform(0,d-1);p=R.uniform(.1,.9)
        if R.random()<.55:L=R.uniform(.15,.4);q=np.sin(6.28*np.cumsum(np.full(int(L*SR),R.uniform(170,420)))/SR)*(np.sin(6.28*R.uniform(22,38)*T(L))>0)*np.sin(np.pi*T(L)/L)*.3
        else:L=.09;q=np.sin(6.28*np.cumsum(np.linspace(180,560,int(L*SR)))/SR)*np.sin(np.pi*T(L)/L)*.4
        q=verb(q,.9,.4,2500);i=int(s*SR);q=q[:len(y)-i];y[i:i+len(q),0]+=q*(1-p);y[i:i+len(q),1]+=q*p
    return y
sav('amb_swamp',loop(swamp()),3,.55,loop=True)
def hum():
    d=24;t=T(d);c=[]
    for k in(0,1):
        x=sum(np.sin(6.2832*q*t+k*.7)*a for q,a in((45,1),(54,.8),(90.05,.4),(135,.18),(180.1,.1)))*(.6+.4*np.sin(6.2832*9*t+k))+wind(d,300,900,.35)[:,k]*.35
        for _ in range(9):
            i=int(R.uniform(0,d-3)*SR);q=verb(modes(.6,[R.uniform(500,1500),R.uniform(1500,2600)],[.2,.1],[.2,.12]),2,.8);q=q[:len(x)-i];x[i:i+len(q)]+=q
        c.append(x)
    return st(*c)
sav('amb_ash',loop(hum()),3,.55,loop=True)
def deep():
    d=30;t=T(d);y=np.stack([sum(np.sin(6.2832*q*t+k)*a*(.5+.5*np.sin(6.2832*t/P+k)) for q,a,P in((36,1,15),(54.1,.6,10),(72,.4,7.5),(108.2,.15,6)))+wind(d,120,300,.5)[:,k]*.5 for k in(0,1)],1)
    for _ in range(20):
        i=int(R.uniform(0,d-3)*SR);p=R.uniform(0,1);q=verb(np.sin(6.28*np.cumsum(R.uniform(900,2200)*(1+.4*np.exp(-T(.12)*40)))/SR)*env(.12,.001,6)*.3,2.6,.9);q=q[:len(y)-i];y[i:i+len(q),0]+=q*(1-p);y[i:i+len(q),1]+=q*p
    return y
sav('amb_deep',loop(deep()),3,.6,loop=True)
def rain(d,g):
    y=np.stack([f(N(d),900,9000)*.35+f(N(d),200,900)*.25 for _ in(0,1)],1)
    for _ in range(int(d*g)):
        i=int(R.uniform(0,d-.05)*SR);p=R.uniform(0,1);q=np.sin(6.28*np.cumsum(np.linspace(R.uniform(1500,5000),900,int(.012*SR)))/SR)*env(.012,.0005,5)*R.uniform(.2,1.3);y[i:i+len(q),0]+=q*(1-p);y[i:i+len(q),1]+=q*p
    return y
sav('amb_rain',loop(rain(20,120),1.),3,.55,loop=True);sav('amb_storm',loop(rain(20,260)*(.7+.5*smooth(slow(20,.6),500))[:,None]+wind(20,250,800,.4)*.8,1.5),3,.7,loop=True)
def firel():
    d=14;y=f(N(d),60,400)*(.4+.4*smooth(slow(d,5),120))*.5+f(N(d),400,2500)*.05
    for _ in range(170):i=int(R.uniform(0,d-.1)*SR);q=f(N(.02),900,7000)*env(.02,.0005,6)*R.exponential(.7);y[i:i+len(q)]+=q
    return y
sav('fire',loop(firel(),1.),3,.6,loop=True)
d=20;t=T(d);sav('amb_hush',np.stack([np.sin(6.2832*31*t)*.8+np.sin(6.2832*(62+.05*(1+2*k))*t)*.3+f(N(d),5000,9000)*.012*(1+np.sin(6.2832*t*.1)) for k in(0,1)],1),3,.6,loop=True)
print(len(os.listdir(OUT)))

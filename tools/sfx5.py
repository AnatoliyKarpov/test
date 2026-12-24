# Дождь трёх видов и дождь по крыше, шаги по траве, метки и фразы
import re,os
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'sfx3.py')).read().split("save('whale'")[0];exec(src.replace('__file__',repr(os.path.abspath(__file__))))
bp=lambda y,a,b,o=2:sosfilt(butter(o,[a,min(b,sr*.49)],'band',fs=sr,output='sos'),y)
lp=lambda y,a,o=2:sosfilt(butter(o,a,fs=sr,output='sos'),y)
def sv(n,y,pk=.8,q='4'):
    y=np.asarray(y);y=y/np.abs(y).max()*pk;y=y if y.ndim==2 else np.stack([y,y]);y=y.T
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(sr),'-ac','2','-i','-','-c:a','libvorbis','-q:a',q,O+n+'.ogg'],input=y.astype('<f4').tobytes());print(n,flush=True)
def slow(n,per,lo=.7,hi=1.):
    k=max(4,int(n/sr/per)+3);p=rg.uniform(lo,hi,k);x=np.linspace(0,k-1,n);i=x.astype(int).clip(0,k-2);u=x-i;u=u*u*(3-2*u);return p[i]*(1-u)+p[i+1]*u
def leaf():   # капля по листу или траве: короткий мягкий шлепок
    n=int(sr*rg.uniform(.006,.022));t=np.arange(n)/sr;f=rg.uniform(700,3600);return (bp(rg.normal(size=n+200),f*.6,f*1.9)[200:]*np.exp(-t*rg.uniform(220,650))+.35*np.sin(2*np.pi*f*.42*t)*np.exp(-t*260))*np.minimum(1,t*2500)
def ground(): # по мокрой земле: глуше
    n=int(sr*.03);t=np.arange(n)/sr;f=rg.uniform(170,520);return (np.sin(2*np.pi*f*t*(1-.25*t/.03))+.6*bp(rg.normal(size=n+200),300,1500)[200:])*np.exp(-t*190)*np.minimum(1,t*1800)
def plink():  # в лужу: пузырёк поёт вверх
    n=int(sr*rg.uniform(.03,.075));t=np.arange(n)/sr;f=rg.uniform(650,2300);return np.sin(2*np.pi*f*(t+2.6*t*t*rg.uniform(.5,1.6)))*np.exp(-t*rg.uniform(60,130))*np.minimum(1,t*900)
def roofd():  # по крыше: дерево и шкура гудят
    n=int(sr*.07);t=np.arange(n)/sr;f=rg.uniform(120,340);return (np.sin(2*np.pi*f*t)+.5*np.sin(2*np.pi*f*2.3*t)*np.exp(-t*60)+.5*lp(rg.normal(size=n),1300))*np.exp(-t*rg.uniform(70,130))*np.minimum(1,t*1500)
def scatter(L,dens,mk,nb,amp,mod=None):
    y=np.zeros((2,int(sr*(L+.5))));B=[mk() for _ in range(nb)];N=int(dens*L);T=rg.uniform(0,L,N);A=amp*rg.lognormal(0,.75,N)*.5;P=rg.uniform(-1,1,N);D=rg.uniform(.25,1,N)
    for i in range(N):
        g=B[rg.integers(nb)]*A[i]*D[i];k=int(T[i]*sr);
        if mod is not None:g=g*mod[k]
        a=.5+.5*P[i];d=int(abs(P[i])*26);y[0,k+(d if P[i]>0 else 0):][:len(g)]+=g*np.sqrt(1-a*.9);y[1,k+(d if P[i]<0 else 0):][:len(g)]+=g*np.sqrt(.1+a*.9)
    return y[:,:int(sr*L)]
def hiss(L,a,b,tilt):
    n=int(sr*L);o=[]
    for _ in range(2):
        w=rg.normal(size=n);X=np.fft.rfft(w);f=np.fft.rfftfreq(n,1/sr);X*=(np.maximum(f,30)/1000)**(-tilt)*(1/(1+(a/np.maximum(f,1))**4))*(1/(1+(f/b)**4));o.append(np.fft.irfft(X,n))
    y=np.array(o);return y/np.abs(y).std()
def loop(y,x=1.5):
    n=int(sr*x);u=np.linspace(0,1,n);z=y[:,:-n].copy();z[:,:n]=z[:,:n]*np.sin(u*np.pi/2)+y[:,-n:]*np.cos(u*np.pi/2);return z
def rains():
    L=25.5;n=int(sr*L)
    m=slow(n,2.6,.35,1.);y=scatter(L,46,leaf,90,.5,m)+scatter(L,16,ground,40,.35,m)+scatter(L,2.2,plink,24,.16)+hiss(L,700,5200,.75)*.010*slow(n,4,.6,1.);sv('amb_drizzle',loop(y),.62)
    m=slow(n,2.,.6,1.);y=scatter(L,420,leaf,140,.34,m)+scatter(L,190,ground,60,.30,m)+scatter(L,13,plink,40,.17)+hiss(L,380,6500,.72)*.052*slow(n,3,.72,1.);sv('amb_rain',loop(y),.72)
    m=slow(n,1.5,.55,1.);y=scatter(L,1500,leaf,160,.26,m)+scatter(L,800,ground,70,.30,m)+scatter(L,26,plink,40,.16)+hiss(L,170,7200,.62)*.125*m+hiss(L,45,240,.3)*.055*slow(n,1.7,.4,1.);sv('amb_pour',loop(y),.8)
    m=slow(n,2.2,.5,1.);y=scatter(L,210,roofd,90,.5,m)+scatter(L,30,leaf,40,.10)+hiss(L,120,1500,.9)*.040*m;sv('amb_roof',loop(y),.72)
def grass(i,L=.36):
    n=int(sr*L);t=np.arange(n)/sr;y=np.zeros(n);h2=rg.uniform(.085,.125)
    hump=lambda c,a,b:np.where(t<c,np.exp(-((t-c)/a)**2),np.exp(-((t-c)/b)))
    e=hump(.020,.012,.045)+rg.uniform(.55,.85)*hump(h2,.026,.055)
    y+=np.sin(2*np.pi*(rg.uniform(62,82)*t-22*t*t))*np.exp(-t*34)*np.minimum(1,t*220)*.52+lp(rg.normal(size=n),240)*np.exp(-t*30)*np.minimum(1,t*300)*1.5   # вес на землю
    y+=lp(bp(rg.normal(size=n),420,2300,1),3000)*e*.40                                                                                     # трава приминается
    for _ in range(int(rg.uniform(46,70))):                                                                                                     # стебельки по одному
        c=(.020 if rg.random()<.45 else h2)+rg.exponential(.032)-.008;k=int(max(0,c)*sr);m=int(sr*rg.uniform(.004,.014));
        if k+m>=n:continue
        tt=np.arange(m)/sr;f=rg.uniform(900,4300);g=bp(rg.normal(size=m+300),f*.7,f*1.5)[300:]*np.hanning(m)**.7;y[k:k+m]+=g*rg.uniform(.10,.42)
    if rg.random()<.5:k=int(sr*rg.uniform(.02,.12));m=int(sr*.012);tt=np.arange(m)/sr;y[k:k+m]+=np.sin(2*np.pi*rg.uniform(1300,2200)*tt)*np.exp(-tt*380)*.22       # сухой стебель хрустнул
    y=lp(y,6200,1)*np.minimum(1,(L-t)/.06);d=int(rg.uniform(3,9));sv(f'step_grass{i}',np.stack([y,np.r_[np.zeros(d),y[:-d]]*.94]),.62)
def bellt(f,L,dec,a=1.):t=np.arange(int(sr*L))/sr;return a*(np.sin(2*np.pi*f*t)+.42*np.sin(2*np.pi*f*2.76*t)*np.exp(-t*dec*1.8)+.16*np.sin(2*np.pi*f*5.4*t)*np.exp(-t*dec*4))*np.exp(-t*dec)*np.minimum(1,t*700)
def seqn(L,q):
    y=np.zeros(int(sr*L))
    for t0,s in q:k=int(t0*sr);y[k:k+len(s)]+=s[:len(y)-k]
    return y
def pings():
    sv('ping_here',rev(seqn(.9,[(0,bellt(587,.7,7)),(.11,bellt(880,.8,6))]),1.1,.18),.5)
    k=lambda f:(lambda t:(np.sin(2*np.pi*f*t)+.7*np.sin(2*np.pi*f*1.52*t))*np.exp(-t*17)*np.minimum(1,t*900)+.3*bp(rg.normal(size=len(t)),500,2500)*np.exp(-t*70))(np.arange(int(sr*.4))/sr)
    sv('ping_warn',rev(seqn(1.,[(0,k(233)),(.13,k(220)),(.34,k(185))]),1.,.2),.68)
    sv('ping_find',rev(seqn(1.1,[(0,bellt(784,.6,8)),(.08,bellt(988,.6,8)),(.16,bellt(1319,.9,5))]),1.2,.2),.46)
    sv('ping_help',rev(seqn(1.3,[(0,bellt(880,.5,7)),(.17,bellt(622,.5,7)),(.40,bellt(880,.5,7)),(.57,bellt(622,.7,6))]),1.1,.2),.58)
    t=np.arange(int(sr*.16))/sr;sv('say',(np.sin(2*np.pi*(330*t+900*t*t))*np.exp(-t*34)+.3*bp(rg.normal(size=len(t)),400,1800)*np.exp(-t*60))*np.minimum(1,t*400),.45)
if __name__=='__main__':
    pings();[grass(i) for i in range(1,9)];rains()

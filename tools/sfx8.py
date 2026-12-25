# мягкий прибой: волна подходит низким гулом, ложится на песок, шипит пеной и уходит. Кольцо без шва
import numpy as np,subprocess,sys
sr=44100;N=sr*48;q=np.random.default_rng(11);f=np.fft.rfftfreq(N,1/sr)
def noise(lo,hi,slope=1.,w=.35):
    """круговой шум в полосе с мягкими краями"""
    g=1/np.maximum(f,20)**(slope/2);e=lambda x:1/(1+np.exp(-x/w*4));lf=np.log2(np.maximum(f,1));g=g*e(lf-np.log2(lo))*e(np.log2(hi)-lf);x=np.fft.irfft(g*np.exp(2j*np.pi*q.random(len(f))),N);return x/x.std()
def env(t0,a,s,d,p=1.6):
    """плавно вверх a, держит s, вниз d; по кругу"""
    t=(np.arange(N)/sr-t0)%(N/sr);u=np.clip(t/a,0,1);v=np.clip((t-a-s)/d,0,1);return (np.sin(u*np.pi/2)**2)*((1-v)**p)*(t<a+s+d)
out=[]
base=[noise(45,220,2.),noise(160,650,1.4),noise(420,1700,1.3),noise(1100,3800,1.5),noise(2600,6500,2.)]
W=[(0.,1.0),(6.8,.72),(12.9,1.08),(20.2,.80),(26.4,.95),(33.6,.70),(39.8,1.0)]
for ch in(0,1):
    b=[.82*x+.57*noise(*r) for x,r in zip(base,((45,220,2.),(160,650,1.4),(420,1700,1.3),(1100,3800,1.5),(2600,6500,2.)))]
    y=b[0]*.05+b[1]*.022+b[2]*.006
    for i,(t0,k) in enumerate(W):
        t0=t0+(.12 if ch==(i%2) else 0.)
        y+=k*(b[0]*env(t0,2.6,.4,3.0)*.15+b[1]*env(t0+1.3,1.7,.3,3.2)*.095+b[2]*env(t0+2.1,1.1,.25,3.4,2.)*.050+b[3]*env(t0+2.5,.9,.5,4.2,2.2)*.020+b[4]*env(t0+2.9,1.0,.6,4.6,2.4)*.0065)
    # редкие пузырьки в уходящей пене
    for i,(t0,k) in enumerate(W):
        for _ in range(46):
            t=t0+3.4+abs(q.normal(0,1.5));n=int(sr*q.uniform(.012,.035));s=int(t*sr);fr=q.uniform(700,2100);z=np.sin(2*np.pi*fr*np.arange(n)/sr*(1+.25*np.arange(n)/n))*np.hanning(n)*q.uniform(.0015,.006)*k;ix=(s+np.arange(n))%N;y[ix]+=z*(q.uniform(.4,1.))
    out.append(y)
x=np.stack(out,1);x=np.tanh(x*1.15/np.abs(x).max())*.62
import wave
w=wave.open('/tmp/sea.wav','wb');w.setnchannels(2);w.setsampwidth(2);w.setframerate(sr);w.writeframes((x*32767).astype('<i2').tobytes());w.close()
subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/sea.wav','-c:a','libvorbis','-q:a','4',sys.argv[1] if len(sys.argv)>1 else 'audio/sfx/amb_sea.ogg'])
# --- резонатор, коса ---
O='audio/sfx/'
def sav(n,y,pk,q='5'):
    y=np.asarray(y);y=y if y.ndim==2 else np.stack([y,np.r_[np.zeros(9),y[:-9]]*.95],1);k=int(.03*sr);y[-k:]*=np.linspace(1,0,k)[:,None];y=y/np.abs(y).max()*pk
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ac','2','-ar',str(sr),'-i','-','-c:a','libvorbis','-q:a',q,O+n+'.ogg'],input=y.astype('<f4').tobytes())
def nz(n,lo,hi,sl=1.):
    f=np.fft.rfftfreq(n,1/sr);g=(f>lo*.5)/np.maximum(f,20)**(sl/2)/(1+(lo/np.maximum(f,1))**4)/(1+(f/hi)**4);x=np.fft.irfft(g*np.exp(2j*np.pi*q.random(len(f))),n);return x/x.std()
def rev(x,T=1.1,w=.3):
    n=len(x)+int(T*sr);o=[]
    for c in(0,1):h=q.normal(size=int(T*sr))*np.exp(-np.arange(int(T*sr))/sr*5.5/T);h=np.convolve(h,np.ones(6)/6,'same');h/=np.sqrt((h**2).sum());o.append(np.r_[x,np.zeros(n-len(x))]+w*np.fft.irfft(np.fft.rfft(x,2*n)*np.fft.rfft(h,2*n))[:n])
    return np.stack(o,1)
def tone(fs,L,at,de):
    t=np.arange(int(L*sr))/sr;y=0
    for i,(f0,a,d) in enumerate(fs):y=y+a*np.sin(2*np.pi*f0*t+.35*np.sin(2*np.pi*5.2*t+i))*np.exp(-t/(de*d))
    return y*np.minimum(1,t/at)
if len(sys.argv)<2:
    # клик: мягкое «вумм» и тёплый аккорд чаши
    t=np.arange(int(.9*sr))/sr;w=np.sin(2*np.pi*np.cumsum(62+95*np.exp(-t*16))/sr)*np.exp(-t*7)*np.minimum(1,t/.006);y=w*.9+tone([(220,.34,1.),(330,.22,.8),(440.6,.16,.7),(660,.07,.45)],.9,.012,.26);k=nz(len(t),300,1500);y+=k*.06*np.exp(-t*9)*np.minimum(1,t/.02);sav('reson',rev(y,1.2,.32),.72)
    # луч: глубокий удар, хор и долгий хвост
    t=np.arange(int(1.5*sr))/sr;w=np.sin(2*np.pi*np.cumsum(41+120*np.exp(-t*13))/sr)*np.exp(-t*3.6)*np.minimum(1,t/.005);y=w*1.1+tone([(146.8,.42,1.2),(220,.34,1.),(293.7,.24,.9),(440,.16,.7),(587.3,.08,.5)],1.5,.02,.42);y+=nz(len(t),180,1100)*.13*np.exp(-t*5)*np.minimum(1,t/.015);sav('reson2',rev(y,1.9,.45),.85)
    # накопление: чаша поёт всё выше
    t=np.arange(int(2.6*sr))/sr;f=110*(1+.5*np.minimum(1,t/.75)**1.4);ph=2*np.pi*np.cumsum(f)/sr;y=(np.sin(ph)+.5*np.sin(2*ph+.6*np.sin(2*np.pi*6*t))+.22*np.sin(3.01*ph)+.10*np.sin(4.02*ph))*np.minimum(1,t/.25)*np.exp(-np.maximum(0,t-1.4)/.8);sav('reson_ch',rev(y,.8,.25),.45)
    # коса: шелест стали и срезанных стеблей
    t=np.arange(int(.62*sr))/sr;e=np.exp(-((t-.27)/.12)**2);y=nz(len(t),900,4200,1.4)*e*.6+nz(len(t),2500,6500,1.2)*np.exp(-((t-.30)/.08)**2)*.22*(1+.8*np.sign(np.sin(2*np.pi*41*t)))+tone([(1870,.05,1.),(2790,.03,.7)],.62,.05,.12)*np.exp(-((t-.33)/.12)**2);sav('mow',y,.5)
def lpf(y,f):
    Y=np.fft.rfft(y);fr=np.fft.rfftfreq(len(y),1/sr);return np.fft.irfft(Y/(1+(fr/f)**4),len(y))
if len(sys.argv)<2:
    # кувырок: ткань шуршит, кожа скрипит, металл глухо позвякивает. Всё мягко
    for i in(1,2,3):
        n=int(.62*sr);t=np.arange(n)/sr;b=lambda c,w:np.exp(-((t-c)/w)**2);j=q.uniform(-.02,.02);p=q.uniform(.92,1.08)
        thud=(np.sin(2*np.pi*(74*p)*t)*np.exp(-np.maximum(0,t-.12-j)*22)*(t>.12+j)*.55+np.sin(2*np.pi*(62*p)*t)*np.exp(-np.maximum(0,t-.30+j)*20)*(t>.30-j)*.40);thud=lpf(thud,260)
        cl=nz(n,260,1900,1.3)*(b(.10+j,.07)*.5+b(.27,.09)*.65+b(.42-j,.08)*.35)*.16;base=thud+cl
        sav(f'roll_cloth{i}',lpf(base,4200),.42)
        cr=np.zeros(n)
        for c in(.14+j,.25,.38-j):
            f=q.uniform(210,330);L=int(.07*sr);k=int(c*sr);tt=np.arange(L)/sr;gr=np.sin(2*np.pi*np.cumsum(f*(1+.5*tt/.07))/sr)*(.5+.5*np.sign(np.sin(2*np.pi*68*tt)))*np.hanning(L);cr[k:k+L]+=gr
        sav(f'roll_leather{i}',lpf(base*1.05+lpf(cr,1400)*.11+nz(n,180,900,1.2)*(b(.16,.05)+b(.33,.06))*.07,3600),.44)
        jg=np.zeros(n)
        for c in q.uniform(.08,.45,9):
            k=int(c*sr);L=min(n-k,int(.09*sr));tt=np.arange(L)/sr;jg[k:k+L]+=sum(np.sin(2*np.pi*f*tt+q.uniform(0,6))*a for f,a in((q.uniform(1500,2100),.6),(q.uniform(2600,3400),.35),(q.uniform(4100,5000),.12)))*np.exp(-tt*q.uniform(38,60))*np.minimum(1,tt/.002)*q.uniform(.4,1)
        sav(f'roll_metal{i}',lpf(base*1.1+jg*.030+nz(n,500,2400,1.1)*b(.27,.10)*.05,5200),.46)
if len(sys.argv)<2:
    # замах: лёгкий клинок свистит коротко, тяжёлая вещь гудит низко и долго
    for nm,L,c,w,lo,hi,g in(('swing_l',.26,.11,.040,700,3600,.42),('swing_m',.40,.17,.060,330,2300,.55),('swing_h',.62,.27,.095,120,1300,.75)):
        for i in(1,2,3):
            n=int(L*sr);t=np.arange(n)/sr;p=q.uniform(.92,1.09);e=np.exp(-((t-c)/(w*np.where(t<c,1.25,.85)))**2);x=np.zeros(n)
            for k,(a,b,v) in enumerate(((lo,lo*2.2,1.),(lo*1.8,hi*.7,.7),(hi*.55,hi,.30))):x+=nz(n,a*p,b*p,1.2)*v*np.exp(-((t-c-.012*k)/(w*(1.1-.18*k)))**2)
            f=np.interp(t,[0,c,L],[lo*.55,lo*1.05,lo*.6])*p;x+=np.sin(2*np.pi*np.cumsum(f)/sr)*e*(.35 if nm!='swing_l' else .08);sav(f'{nm}{i}',x*np.minimum(1,t/.01),g)
if len(sys.argv)<2:
    # весло входит в воду: мягкий всплеск и журчание
    n=int(.7*sr);t=np.arange(n)/sr;y=nz(n,260,1500,1.3)*np.exp(-((t-.07)/.045)**2)*.8+nz(n,400,2600,1.4)*np.exp(-np.maximum(0,t-.08)*6.5)*(t>.05)*.22
    for _ in range(26):
        k=int((.1+abs(q.normal(0,.17)))*sr);L=int(q.uniform(.015,.045)*sr);L=min(L,n-k-1);f=q.uniform(420,1300);y[k:k+L]+=np.sin(2*np.pi*f*np.arange(L)/sr*(1+.3*np.arange(L)/L))*np.hanning(L)*q.uniform(.05,.22)
    sav('oar',lpf(y,3800),.5)

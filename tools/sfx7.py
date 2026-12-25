# 1.6: шаги по воде, лужам и болоту из живых записей воды (Minetest Game, CC BY-SA 3.0) и живых шагов
import sys,subprocess,numpy as np
from scipy.signal import butter,sosfilt,resample
S=sys.argv[1] if len(sys.argv)>1 else '/tmp/snd/';O='/home/claude/game/audio/sfx/';sr=44100;rg=np.random.default_rng(16)
rd=lambda f:np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',f,'-f','f32le','-ac','1','-ar',str(sr),'-'],capture_output=True).stdout,'<f4').astype(float)
bp=lambda y,a,b,o=2:sosfilt(butter(o,[a/(sr/2),min(.98,b/(sr/2))],'band',output='sos'),y);lp=lambda y,f,o=2:sosfilt(butter(o,f/(sr/2),output='sos'),y);hp=lambda y,f,o=2:sosfilt(butter(o,f/(sr/2),'high',output='sos'),y)
W=[rd(S+f'water{i}.ogg') for i in(1,2,3)];W=[w/np.sqrt((w[int(.5*sr):int(1.5*sr)]**2).mean()) for w in W];D=[rd(S+f'dirt{i}.ogg') for i in(1,2)];D=[d/abs(d).max() for d in D]
GR=[rd(O+f'step_v1_{i}.ogg') for i in range(1,9)];GR=[g/abs(g).max() for g in GR]
def water(L,p=1.):
    w=W[int(rg.integers(3))];n=int(L*sr*p)+8;a=int(rg.uniform(.45,1.55-L*p*.3)*sr);y=w[a:a+n];y=np.r_[y,np.zeros(max(0,n-len(y)))];return resample(y,int(L*sr))
def env(n,at,de,p=1.):t=np.arange(n)/sr;return np.minimum(1,t/at)**1.3*np.exp(-np.maximum(0,t-at)/de)**p
def add(y,g,t):k=int(t*sr);m=min(len(g),len(y)-k);y[k:k+m]+=g[:m]
def save(n,y,pk):
    y=y*np.minimum(1,(len(y)-np.arange(len(y)))/sr/.06);y=y/abs(y).max()*pk;d=int(rg.uniform(5,14));st=np.stack([y,np.r_[np.zeros(d),y[:-d]]*.93],1).astype('<f4').tobytes()
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ac','2','-ar',str(sr),'-i','-','-c:a','libvorbis','-q:a','5',O+n+'.ogg'],input=st)
def puddle(i):
    n=int(sr*.46);y=np.zeros(n);add(y,lp(D[i%2][:int(.2*sr)],900)*.55,.0)
    a=hp(water(.30,rg.uniform(1.15,1.4)),380);add(y,a*env(len(a),.010,.055)*.34,.008);b=hp(water(.36,rg.uniform(.95,1.2)),500);add(y,b*env(len(b),.05,.085)*.15,.07);save(f'step_puddle{i}',lp(y,7500),.60)
def deep(i):
    n=int(sr*.62);y=np.zeros(n);a=water(.45,rg.uniform(.80,.95));add(y,a*env(len(a),.022,.11)*.36,.0);b=hp(water(.40,rg.uniform(.95,1.15)),300);add(y,b*env(len(b),.10,.13)*.20,.16);save(f'step_water{i}',lp(y,6000),.66)
def mud(i):   # болотная почва: мягкий тяжёлый шаг и немного воды под ногой, без чавканья
    n=int(sr*.42);y=np.zeros(n);d=D[i%2];p=rg.uniform(.82,.98);d=resample(d[:int(.30*sr)],int(.30*sr/p));d=d*np.minimum(1,(len(d)-np.arange(len(d)))/sr/.05);add(y,lp(d,1500)*.95,.0);a=bp(water(.26,rg.uniform(.75,.9)),220,2300);add(y,a*env(len(a),.018,.06)*.13,.015);save(f'step_mud{i}',y,.60)
def wet(i):   # мокрая трава и мох: живой шаг по траве, чуть воды
    n=int(sr*.40);y=np.zeros(n);g=GR[(i-1)%8];add(y,lp(g[:n],5200)*.80,.0);a=hp(water(.24,rg.uniform(1.,1.25)),500);add(y,lp(a,4800)*env(len(a),.014,.05)*.085,.012);save(f'step_wet{i}',y,.56)
for i in range(1,7):puddle(i);mud(i)
for i in range(1,5):deep(i)
for i in range(1,9):wet(i)

# обработка живых голосов: рация, плёнка, эхо, страж, глубина. Источник: raw/N.mp3
import json,subprocess,os,sys,numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt,fftconvolve,resample_poly
S='/home/claude/src/fal/';OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio','vo');M=json.load(open(S+'vo.json'));sr=44100;r=np.random.default_rng(3)
W={};
for i in M.values():W[i]='V' if i[0] in'vanrhb' else 'V0' if i in('t01','t03','t04','t08','e1','e2') else {'t':'T','s':'S','k':'K','l':'L'}[i[0]]
def bp(x,a,b,o=4):return sosfilt(butter(o,[a,b],'band',fs=sr,output='sos'),x)
def lp(x,f,o=2):return sosfilt(butter(o,f,fs=sr,output='sos'),x)
def verb(x,t,wet,dark=3000,pre=.02):
    n=int(sr*t);ir=r.normal(size=n)*np.exp(-6.5*np.arange(n)/n);ir=lp(ir,dark);ir=np.r_[np.zeros(int(pre*sr)),ir];ir/=np.sqrt((ir**2).sum());x=np.r_[x,np.zeros(len(ir))];return x*(1-wet*.4)+fftconvolve(x,ir)[:len(x)]*wet
def pitch(x,f):  # тон ниже без растяжения речи — рубербанд ffmpeg
    p=subprocess.run(['ffmpeg','-v','error','-f','f32le','-ar',str(sr),'-ac','1','-i','-','-af',f'rubberband=pitch={f}:formant=shifted','-f','f32le','-'],input=x.astype(np.float32).tobytes(),capture_output=True)
    y=np.frombuffer(p.stdout,np.float32).astype(float)
    if len(y)<100:y=np.interp(np.arange(0,len(x),f),np.arange(len(x)),x)
    return y
def comp(x,th=.25,ra=3.):
    e=np.sqrt(np.maximum(lp(x*x,12),1e-9));e=np.maximum(e,1e-4);g=np.where(e>th,(th+(e-th)/ra)/e,1);return x*g
ONLY=sys.argv[1:]
for k,i in M.items():
    if ONLY and i not in ONLY:continue
    f=S+f'raw/{k}.mp3'
    if not os.path.exists(f):print('нет',i);continue
    x=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f,'-ar',str(sr),'-ac','1','-f','f32le','-'],capture_output=True).stdout,np.float32).astype(float)
    a=np.where(abs(x)>.012)[0];x=x[max(0,a[0]-800):a[-1]+4000];x=sosfilt(butter(2,70,'high',fs=sr,output='sos'),x);x/=abs(x).max();x=comp(x)*1.35;w=W[i]
    if w=='V':
        x=np.r_[np.zeros(int(.22*sr)),x,np.zeros(int(.25*sr))];n=len(x);t=np.arange(n)/sr;y=bp(x,320,3600,3);y=np.tanh(y*2.2)*.62;y=y*.86+lp(x,5000)*.16
        h=bp(r.normal(size=n),900,5000,2)*.016*(1+.7*np.sin(t*1.7));c=(r.random(n)<.00018)*r.uniform(-1,1,n)*.5;y=y*(1-.18*(np.sin(t*2.3+1)>.975))+h+bp(c,600,5000,2)
        q=int(.045*sr);b=r.normal(size=q)*np.linspace(.22,0,q);b=bp(b,700,4500,2);y[:q]+=b;y[-q:]+=b[::-1];x=y
    elif w in('T','V0') and i[0]=='t':
        n=len(x);t=np.arange(n)/sr;y=np.interp(t+.0018*np.sin(t*3.1)+.0003*np.sin(t*43),t,x);y=np.tanh(bp(y,130,6500,2)*1.5)*.72;y=verb(y,.3,.13,4000)+0;y+=bp(r.normal(size=len(y)),1800,8000,2)*.007;q=int(.05*sr);c=np.zeros(int(.12*sr));c[:300]=r.normal(size=300)*np.linspace(.3,0,300);x=np.r_[c,y,c]
    elif w=='V0':x=verb(x,2.4,.26,6000)
    elif w=='S':x=verb(x+.25*lp(pitch(x,.5)[:len(x)] if 0 else x,300),2.4,.34,3600)
    elif w=='K':
        y=pitch(x,.72);n=min(len(x),len(y));d=pitch(x,.5);d=np.r_[d,np.zeros(n)][:n];y=np.tanh((y[:n]+.55*d)*1.6)*.7;x=verb(y,2.4,.34,2800)
    elif w=='L':
        y=pitch(x,.8);d=pitch(x,.56);u=pitch(x,1.12);n=len(x);z=lambda q,s:np.r_[np.zeros(s),q,np.zeros(n)][:n+6000];o=z(x,0)*.75+z(y,500)*.6+z(d,900)*.55+z(u,2600)*.22;o=np.tanh(o*1.05)*(1+.12*np.sin(np.arange(len(o))/sr*6.283*9));rv=verb(o[::-1],1.2,.5,3000)[::-1];o=np.r_[np.zeros(len(rv)-len(o)),o]*.9+rv*.35;x=verb(o,3.0,.36,4200)
    x=np.r_[x[:-2000],x[-2000:]*np.linspace(1,0,2000)];x=x/abs(x).max();rms=np.sqrt((x[abs(x)>.03]**2).mean());x=np.tanh(x*(.2/rms)*1.02);x*=.89/max(.89,abs(x).max())
    sf.write('/tmp/_v.wav',x,sr);subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/_v.wav','-ar','44100','-c:a','libvorbis','-q:a','4',f'{OUT}/{i}.ogg'],check=True)
print('ok',len(os.listdir(OUT)))

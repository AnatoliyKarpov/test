# озвучка: Piper-голоса через sherpa-onnx + обработка
import sys,os;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np,sherpa_onnx,soundfile as sf
from scipy.signal import butter,sosfilt,fftconvolve,resample_poly
import story_pack as story
T=os.environ.get('PIPER','./') # папка с моделями vits-piper-ru_RU-*;OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio','vo');os.makedirs(OUT,exist_ok=True)
def mk(n):
    d=T+f'vits-piper-ru_RU-{n}-medium/';return sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(vits=sherpa_onnx.OfflineTtsVitsModelConfig(model=d+f'ru_RU-{n}-medium.onnx',tokens=d+'tokens.txt',data_dir=d+'espeak-ng-data',noise_scale=.75,noise_scale_w=.9),num_threads=2),max_num_sentences=1))
irina=mk('irina');dmitri=mk('dmitri');denis=mk('denis');r=np.random.default_rng(3)
def bp(x,sr,a,b,o=4):return sosfilt(butter(o,[a,b],'band',fs=sr,output='sos'),x)
def verb(x,sr,t,wet,dark=2500):
    n=int(sr*t);ir=r.normal(size=n)*np.exp(-6*np.arange(n)/n);ir=sosfilt(butter(2,dark,fs=sr,output='sos'),ir);ir/=np.sqrt((ir**2).sum());x=np.r_[x,np.zeros(n)];return x*(1-wet*.5)+fftconvolve(x,ir)[:len(x)]*wet
def pitch(x,f):
    k=int(1000*f);return resample_poly(x,1000,k)
C=dict(V=(irina,.92,1.),V0=(irina,.86,.97),S=(dmitri,.8,.88),M=(denis,.95,.98),D=(dmitri,.98,1.03),K=(denis,.82,.78),L=(irina,.8,.82))
for i,q in story.load()['lines'].items():
    t,sp,p=C[q['w']];txt=q['t'].replace('«','').replace('»','').replace('…',', ')
    a=t.generate(txt,sid=0,speed=sp/p if p<1 else sp);x=np.array(a.samples,float);sr=a.sample_rate;x/=abs(x).max()+1e-6
    if p!=1:x=pitch(x,p)
    n=len(x);w=q['w'];tt=np.arange(n)/sr
    if w=='V':
        x=np.r_[np.zeros(int(.25*sr)),x,np.zeros(int(.3*sr))];n=len(x);tt=np.arange(n)/sr
        x=np.tanh(bp(x,sr,340,3100)*2.3)*.6;hs=bp(r.normal(size=n),sr,900,4200)*.022*(1+.7*np.sin(tt*1.7)+(r.random(n)<.0004)*20);x=x*(1-.25*(np.sin(tt*2.3)>.97))+hs
        k=np.r_[r.normal(size=int(.05*sr))*np.linspace(.35,0,int(.05*sr))];x[:len(k)]+=k;x[-len(k):]+=k[::-1]
    elif w in('V0','M','D') and i[0]=='t':
        wow=np.interp(tt+.0022*np.sin(tt*3.1)+.0005*np.sin(tt*41),tt,x);x=np.tanh(bp(wow,sr,150,5200,2)*1.6)*.7+bp(r.normal(size=n),sr,2000,7000,2)*.012;x=verb(x,sr,.35,.18)
        c=np.zeros(int(.12*sr));c[:200]=r.normal(size=200)*.4;x=np.r_[c,x,c]
    elif w=='V0':x=verb(x,sr,2.6,.4,4500)
    elif w=='S':x=verb(x*(1+.0*tt),sr,2.2,.34,3200);h=pitch(x,.5)[:len(x)] if 0 else 0
    elif w=='K':
        d=pitch(x,.5);d=np.interp(np.linspace(0,1,n),np.linspace(0,1,len(d)),d);x=np.tanh((x+.4*sosfilt(butter(2,400,fs=sr,output='sos'),x))*1.5)*.7;x=verb(x,sr,2.0,.3,2800)
    elif w=='L':
        o=np.zeros(n+4000)
        for dl,g in((0,1),(700,.3),(1900,.2),(3600,.14)):o[dl:dl+n]+=x*g
        o=np.tanh(o*1.2)*(1+.18*np.sin(np.arange(len(o))/sr*6.28*9));x=verb(o,sr,2.6,.34,3600)
    x=x/abs(x).max()*.86;sf.write(f'{OUT}/{i}.wav',x,sr);os.system(f'ffmpeg -loglevel error -y -i {OUT}/{i}.wav -ar 32000 -c:a libvorbis -q:a 4 {OUT}/{i}.ogg');os.remove(f'{OUT}/{i}.wav')
print('done','ok')

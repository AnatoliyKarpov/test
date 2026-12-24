# Синтез: песня кита, шкатулка, капли, мухи
import numpy as np,subprocess,os
from scipy.signal import fftconvolve,butter,sosfilt
sr=44100;O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio','sfx','')
def save(n,y):
    y=np.nan_to_num(np.asarray(y));y=y/np.abs(y).max()*.8;y=y.T if y.ndim==2 and y.shape[0]==2 else np.stack([y,y],1)
    p=subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(sr),'-ac','2','-i','-','-c:a','libvorbis','-q:a','4',O+n+'.ogg'],input=y.astype('<f4').tobytes());print(n,p.returncode)
rg=np.random.default_rng(3)
def rev(y,t=3.,w=.5):
    n=int(sr*t);ir=rg.normal(size=(2,n))*np.exp(-np.arange(n)/sr*5/t);ir=sosfilt(butter(2,2600,fs=sr,output='sos'),ir);L=np.array([fftconvolve(y,q) for q in ir]);d=np.pad(y,(0,L.shape[1]-len(y)));return d*(1-w)+L/np.abs(L).max()*w*np.abs(d).max()
def whale():
    y=np.zeros(int(sr*11))
    for t0,d,f0,f1,f2 in((.1,2.6,95,180,120),(3.0,2.2,150,330,240),(5.6,3.2,240,110,85),(9.,1.7,300,420,380)):
        n=int(sr*d);t=np.arange(n)/sr;u=t/d;f=np.where(u<.5,f0+(f1-f0)*np.sin(u*np.pi)**1.3,f1+(f2-f1)*(np.maximum(0,u-.5)*2)**1.2)*(1+.012*np.sin(2*np.pi*5.2*t));ph=2*np.pi*np.cumsum(f)/sr;e=np.maximum(0,np.sin(np.pi*u))**.7
        s_=sum(np.sin(ph*k)/k**1.7*(1+.4*np.sin(t*(3+k))) for k in range(1,7))*e;i=int(t0*sr);m=min(n,len(y)-i);y[i:i+m]+=s_[:m]
    return rev(y,4.,.6)
def mbox():
    y=np.zeros(int(sr*14));N=[76,79,83,81,79,76,74,76,72,74,76,79,76,74,71,72];T=0
    for i,m in enumerate(N):
        f=440*2**((m-69)/12);t=np.arange(int(sr*2.4))/sr;s_=np.sin(2*np.pi*f*t)*np.exp(-t*2.6)+.5*np.sin(2*np.pi*f*3.01*t)*np.exp(-t*6)+.2*np.sin(2*np.pi*f*5.4*t)*np.exp(-t*11);k=int((T+.05)*sr);y[k:k+len(s_)]+=s_[:len(y)-k]
        if i%4==0:fb=440*2**(([57,53,60,55][i//4]-69)/12);sb=.5*np.sin(4*np.pi*fb*t)*np.exp(-t*1.8);y[k:k+len(sb)]+=sb[:len(y)-k]
        T+=.62 if i%4!=3 else .95
    return rev(y,2.2,.35)
save('whale',whale());save('musicbox',mbox())
for i in range(4):
    t=np.arange(int(sr*.35))/sr;f=(900+300*i)*(1+.5*np.exp(-t*60));save('drip%d'%(i+1),rev(np.sin(2*np.pi*np.cumsum(f)/sr)*np.exp(-t*(24+4*i)),2.5,.55))
t=np.arange(sr*6)/sr;y=sum(np.sin(2*np.pi*np.cumsum(190+k*13+9*np.sin(t*(2+k)))/sr)*(.5+.5*np.sin(t*(1.3+k*.7)+k))**2 for k in range(5));w=int(sr*.3);y=np.sign(y)*np.abs(y)**.7;y[:w]*=np.linspace(0,1,w);y[-w:]*=np.linspace(1,0,w);save('flies',y)

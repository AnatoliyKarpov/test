# Голоса героев для жестов и меток: Piper dmitri/denis (CC0). Женский получен из мужского вокодером WORLD.
# python3 voice3.py /путь/к/vits-piper-ru_RU-dmitri-medium
import sys,os,subprocess,numpy as np,sherpa_onnx,pyworld as pw
from scipy.signal import butter,sosfilt,resample
M=sys.argv[1];O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio','sfx/');n=[f for f in os.listdir(M) if f.endswith('.onnx')][0]
T=sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(vits=sherpa_onnx.OfflineTtsVitsModelConfig(model=M+'/'+n,lexicon='',data_dir=M+'/espeak-ng-data',tokens=M+'/tokens.txt',noise_scale=.8,noise_scale_w=.9),num_threads=2)))
W=dict(p0=['Идите сюда!','Сюда, сюда!'],p1=['Осторожно!'],p2=['Смотри, нашёл!','Я нашёл!'],p3=['Помоги!','Помоги мне!'],s0=['Привет!'],s1=['Давай за мной!','Иди за мной!'],s2=['Подожди здесь.','Жди меня здесь.'],s3=['Спасибо!'],s4=['Да, хорошо.','Да, конечно.'],s5=['Нет, нет.','Нет.'],s6=['Всё, уходим!','Уходим отсюда!'],s8=['Ура! Ура!','Ура-а!'],s9=['Молодец!'],s11=['Присядем?'])
F=dict(p2=['Смотри, нашла!','Я нашла!'])
def trim(x):a=np.where(abs(x)>.015*abs(x).max())[0];return x[max(0,a[0]-200):a[-1]+900]
def conv(x,sr,p,f,rng=1.):
    x=x.astype(np.float64);f0,t=pw.harvest(x,sr,f0_floor=60,f0_ceil=420);sp=pw.cheaptrick(x,f0,t,sr);ap=pw.d4c(x,f0,t,sr);v=f0>0
    if v.any():m=np.exp(np.log(f0[v]).mean());f0=np.where(v,np.exp(np.log(np.maximum(f0,1)/m)*rng)*m*p,0)
    k=sp.shape[1];ix=np.clip(np.arange(k)/f,0,k-1);i=ix.astype(int).clip(0,k-2);u=ix-i;sp2=np.exp(np.log(sp[:,i])*(1-u)+np.log(sp[:,i+1])*u);ap2=ap[:,i]*(1-u)+ap[:,i+1]*u;return pw.synthesize(f0,np.ascontiguousarray(sp2),np.ascontiguousarray(ap2),sr)
def fin(x,sr,name,pk=.8):
    x=sosfilt(butter(2,95,'high',fs=sr,output='sos'),x);x=x/abs(x).max();x=np.tanh(x*1.9)/np.tanh(1.9);x=x*np.minimum(1,np.arange(len(x))/60)*np.minimum(1,(len(x)-np.arange(len(x)))/500)*pk
    subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(sr),'-ac','1','-i','-','-ar','44100','-c:a','libvorbis','-q:a','4',O+name+'.ogg'],input=x.astype('<f4').tobytes());print(name,round(len(x)/sr,2),flush=True)
sys.path.insert(0,'/home/claude/tts');from asr import hear   # берём ту запись, которую распознаватель понял лучше всего
import difflib,re
cl=lambda q:re.sub('[^а-я ]','',q.lower().replace('ё','е')).strip()
for k,L in W.items():
    for g in'mf':
        B=(-1,None)
        for t in F.get(k,L) if g=='f' else L:
            for sp in(.78,.88,.98):
                a=T.generate(t,sid=0,speed=sp);sr=a.sample_rate;x=trim(np.array(a.samples));y=conv(x,sr,.97,1.0,1.25) if g=='m' else conv(x,sr,1.72,1.17,1.15);q=difflib.SequenceMatcher(None,cl(hear(y,sr)),cl(t)).ratio()
                if q>B[0]:B=(q,y,sr,t)
        print('%.2f'%B[0],B[3],end=' ');fin(B[1],B[2],f'v{g}_{k}')
for g in'mf': # смех: слоги «ха» с угасанием
    a=T.generate('Ха!',sid=0,speed=.9);sr=a.sample_rate;x=trim(np.array(a.samples))[:int(sr*.17)];y=np.zeros(int(sr*1.5))
    for i in range(6):
        z=conv(np.r_[x,np.zeros(400)],sr,(1.25-.055*i)*(1. if g=='m' else 1.62),1. if g=='m' else 1.17,1.3);z=z*np.hanning(len(z))**.35*(1-.12*i)*(1 if i else .8);p=int(sr*(.02+.185*i+.006*i*i));m=min(len(z),len(y)-p);y[p:p+m]+=z[:m]
    fin(y,sr,f'v{g}_s7',.62)
def rd(n):b=subprocess.run(['ffmpeg','-v','error','-i',O+n+'.ogg','-f','f32le','-ac','1','-ar','44100','-'],capture_output=True).stdout;return np.frombuffer(b,'<f4').astype(float)
for n in('hurt1','hurt2','hurt3','hurt4','death'):fin(conv(rd(n),44100,1.62,1.16),44100,'f_'+n,.75)

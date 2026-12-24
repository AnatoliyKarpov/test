# записи -> игровые звуки: нарезка одиночных ударов, петли, громкость
import json,subprocess,os,numpy as np,soundfile as sf
from scipy.signal import butter,sosfilt
S='/home/claude/src/fal/raw/';A=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio');sr=44100
def rd(k,ch=1):return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'{S}{k}.mp3','-ar',str(sr),'-ac',str(ch),'-f','f32le','-'],capture_output=True).stdout,np.float32).astype(float).reshape(-1,ch)
def wr(n,x,q=4,d='sfx'):
    sf.write('/tmp/_s.wav',np.clip(x,-1,1),sr);subprocess.run(['ffmpeg','-v','error','-y','-i','/tmp/_s.wav','-c:a','libvorbis','-q:a',str(q),f'{A}/{d}/{n}.ogg'],check=True)
def hp(x,f):return sosfilt(butter(2,f,'high',fs=sr,output='sos'),x,axis=0)
def env(x,w=.012):
    n=int(w*sr);e=np.convolve(np.abs(x).max(1),np.ones(n)/n,'same');return e
def norm(x,pk=.85,rms=None):
    x=x/(np.abs(x).max()+1e-9)
    if rms:
        e=env(x,.05);l=np.sqrt((x[e>.12*e.max()]**2).mean());x=np.tanh(x*rms/l*1.05)/1.02;x*=min(1,pk/np.abs(x).max())
        return x
    return x*pk
def fades(x,a=.003,b=.03):
    n=int(a*sr);m=min(int(b*sr),len(x)//2);x=x.copy();x[:n]*=np.linspace(0,1,n)[:,None];x[-m:]*=np.linspace(1,0,m)[:,None]**1.5;return x
def cut(k,num,mx=.9,pre=.012,gap=.22,th=.22):
    """находит отдельные удары и берёт лучшие num"""
    x=hp(rd(k),45);e=env(x);t=th*np.percentile(e,99.7);on=[];last=-1e9
    i=0;act=False
    while i<len(e):
        if not act and e[i]>t and i-last>gap*sr:on.append(i);act=True
        if act and e[i]<t*.45:act=False;last=i
        elif act:last=i
        i+=32
    seg=[]
    for j,o in enumerate(on):
        a=max(0,o-int(pre*sr)-300);b=min(len(x),o+int(mx*sr));
        if j+1<len(on):b=min(b,on[j+1]-int(.03*sr))
        s=x[a:b];ee=env(s);q=np.where(ee>.02*ee.max())[0];s=s[:min(len(s),q[-1]+int(.05*sr))]
        if len(s)>.06*sr:seg.append((e[o:b].max(),s))
    m=np.median([s[0] for s in seg]) if seg else 0;seg.sort(key=lambda s:abs(np.log(s[0]/m)) if m else 0);return [s for _,s in seg[:num]],len(on)
SETS={100:('step_grass',.55,.11),101:('step_dirt',.5,.12),102:('step_snow',.6,.13),103:('step_wood',.5,.13),104:('step_stone',.45,.12),105:('step_water',.7,.12),106:('chop',1.1,.24),107:('mine',1.0,.2),108:('hit_flesh',.7,.24),109:('hit_metal',1.3,.2),110:('swing',.6,.16),111:('hurt',.8,.2),129:('growl',1.8,.2),140:('thunder',7.,.26)}
NUM={'hit_metal':2,'growl':3,'hurt':4,'step_grass':5,'step_dirt':5,'step_snow':5,'step_wood':5,'step_stone':5,'step_water':4,'chop':4,'mine':4,'hit_flesh':4,'swing':4,'thunder':3};VAR={}
for k,(n,mx,r) in SETS.items():
    c,on=cut(k,NUM[n],mx,gap=dict(chop=.6,mine=.6,hit_flesh=.5,hit_metal=.8,swing=.4,thunder=2.4,hurt=.35).get(n,.28))
    if n=='growl':
        x=rd(k)[:,0];L=len(x);c=[np.interp(np.arange(0,L*.8/1.,f),np.arange(L),x)[:,None][int(o*sr):int((o+1.5)*sr)] for f,o in((1.,0),(1.12,.9),(.88,1.8))]
    if len(c)<2:print('МАЛО',n,on,len(c))
    if not c:continue
    for i,s in enumerate(c,1):wr(f'{n}{i}',fades(norm(s,.9,r),.002,.05 if n!='thunder' else 1.2))
    VAR[n]=len(c);print(n,on,'->',len(c),[round(len(s)/sr,2) for s in c])
ONE={112:('break_wood',.2),113:('break_stone',.2),114:('tree_fall',.2),115:('build',.2),116:('door',.15),117:('chest',.15),118:('eat',.15),119:('drink',.15),120:('pickup',.14),121:('craft',.16),122:('bow_draw',.12),123:('bow_shoot',.18),124:('arrow_hit',.18),125:('block',.24),126:('parry',.18),127:('roll',.14),128:('fire_start',.18),130:('howl',.14),131:('boar',.18),132:('deer',.16),133:('moan',.15),134:('gurgle',.17),135:('roar1',.24),136:('roar2',.24),137:('roar3',.24),138:('slam',.28),139:('boom',.24),141:('bell_big',.22),142:('bell_mid',.18),143:('chime',.12),144:('creak',.12),145:('teleport',.18),146:('cast',.18),147:('reson',.2),161:('bear',.22),162:('hiss',.16),163:('snap',.2),164:('raven',.1),165:('owl',.1),166:('woodpecker',.1),167:('gulls',.1),168:('splash',.14),169:('twig',.12),170:('flutter',.12),171:('repair',.18),172:('equip',.14),173:('ui_pick',.12),174:('ui_drop',.12),175:('ui_open',.12),178:('probe',.15),179:('roar4',.26)}
for k,(n,r) in ONE.items():
    x=hp(rd(k),30);e=env(x);a=np.where(e>.03*e.max())[0];x=x[max(0,a[0]-200):min(len(x),a[-1]+int(.1*sr))];wr(n,fades(norm(x,.9,r),.002,min(.25,len(x)/sr*.25)))
LP={148:('amb_birds',.07),149:('amb_night',.06),150:('amb_rain',.09),151:('amb_storm',.11),152:('amb_sea',.09),153:('amb_snow',.08),154:('amb_swamp',.07),155:('amb_ash',.07),156:('amb_wind',.075),157:('amb_deep',.09),158:('fire',.1),159:('drill',.12),160:('heart',.16),176:('breath',.12),177:('amb_river',.08)}
for k,(n,r) in LP.items():
    x=rd(k,2 if n[:3]=='amb' else 1);x=x[int(.05*sr):-int(.05*sr)];xf=int(min(1.5,len(x)/sr*.12)*sr);w=np.linspace(0,1,xf)[:,None];y=x[:-xf].copy();y[:xf]=y[:xf]*np.sqrt(w)+x[-xf:]*np.sqrt(1-w);l=np.sqrt((y**2).mean());y=y*r/l;y=np.tanh(y*.9)/.9;y*=min(1,.9/np.abs(y).max());wr(n,y,3)
MU={61:'menu',60:'meadow',62:'forest',63:'swamp',64:'ash',65:'snow',66:'night',67:'deep',68:'fight',69:'boss_a',70:'boss_b',71:'boss_c',72:'ending'}
for k,n in MU.items():
    x=rd(k,2);e=env(x,.4);a=np.where(e>.04*e.max())[0];x=x[a[0]:a[-1]];l=np.sqrt((x**2).mean());g=.12 if n in('fight','boss_a','boss_b','boss_c') else .085
    if n!='ending':
        xf=int(3.5*sr);w=np.linspace(0,1,xf)[:,None];y=x[:-xf].copy();y[:xf]=y[:xf]*np.sqrt(w)+x[-xf:]*np.sqrt(1-w);x=y
    x=x*g/l;x=np.tanh(x*.9)/.9;x*=min(1,.92/np.abs(x).max());wr(n,x,2,'music');print(n,round(len(x)/sr))
json.dump(VAR,open('/tmp/var.json','w'));print(VAR)

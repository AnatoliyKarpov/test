# музыка: генеративная ладовая композиция -> MIDI -> FluidSynth -> свёрточная реверберация -> бесшовная петля
import mido,numpy as np,soundfile as sf,os,sys
from scipy.signal import fftconvolve,butter,sosfilt
SF='/usr/share/sounds/sf2/FluidR3_GM.sf2';OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','audio','music');os.makedirs(OUT,exist_ok=True);SR=44100
MODES=dict(aeol=[0,2,3,5,7,8,10],dor=[0,2,3,5,7,9,10],phr=[0,1,3,5,7,8,10],pent=[0,3,5,7,10],lyd=[0,2,4,6,7,9,11],loc=[0,1,3,5,6,8,10],maj=[0,2,4,5,7,9,11])
class Song:
    def __init__(s,bpm,seed):s.bpm=bpm;s.ev=[];s.ch={};s.r=np.random.default_rng(seed)
    def inst(s,name,prog,vol=90,pan=64,rev=0):
        c=9 if prog<0 else [i for i in range(16) if i!=9][len([k for k,v in s.ch.items() if v[0]!=9])];s.ch[name]=(c,prog,vol,pan)
    def note(s,n,beat,p,d,v):
        v=int(np.clip(v+s.r.normal(0,4),12,120));b=max(0,beat+s.r.normal(0,.012));c=s.ch[n][0];s.ev+=[(b,1,c,int(p),v),(b+d,0,c,int(p),0)]
    def bend(s,n,b0,b1,a):pass
    def cresc(s,n,b0,b1,v0,v1):
        for i in range(17):s.ev.append((b0+(b1-b0)*i/16,2,s.ch[n][0],11,int(v0+(v1-v0)*i/16)))
    def render(s,name,beats,wet=.35,dark=5000,tail=6.,gain=.8,loop=True,lp=None):
        m=mido.MidiFile(ticks_per_beat=480);t=mido.MidiTrack();m.tracks.append(t);t.append(mido.MetaMessage('set_tempo',tempo=mido.bpm2tempo(s.bpm)))
        for c,p,v,pan in s.ch.values():
            if p>=0:t.append(mido.Message('program_change',channel=c,program=p))
            for cc,x in((7,v),(10,pan),(91,0),(93,0)):t.append(mido.Message('control_change',channel=c,control=cc,value=x))
        last=0
        for b,k,c,p,v in sorted(s.ev,key=lambda e:(e[0],e[1])):
            tk=int(b*480);d=max(0,tk-last);last=max(last,tk);t.append(mido.Message('note_on' if k==1 else 'note_off',channel=c,note=p,velocity=v,time=d) if k<2 else mido.Message('control_change',channel=c,control=p,value=v,time=d))
        L=beats*60/s.bpm;t.append(mido.MetaMessage('end_of_track',time=480*12));m.save(f'/tmp/{name}.mid')
        os.system(f'fluidsynth -ni -q -g 0.7 -R 0 -C 0 -r {SR} -F /tmp/{name}.wav {SF} /tmp/{name}.mid >/dev/null 2>&1');x,_=sf.read(f'/tmp/{name}.wav');n=int(L*SR);T=int(tail*SR);x=np.r_[x,np.zeros((n+T,2))][:n+T]
        k=int(SR*3.6);r=np.random.default_rng(1);ir=r.normal(size=(k,2))*np.exp(-6*np.arange(k)/k)[:,None];ir=sosfilt(butter(2,[140,dark],'band',fs=SR,output='sos'),ir,axis=0);ir[:int(.02*SR)]*=.2;ir/=np.sqrt((ir**2).sum(0));w=np.stack([fftconvolve(x[:,c],ir[:,c])[:n+T] for c in(0,1)],1);y=x+w*wet
        if lp:y=sosfilt(butter(2,lp,fs=SR,output='sos'),y,axis=0)
        if loop:y[:T]+=y[n:n+T];y=y[:n]
        else:y[-int(2*SR):]*=np.linspace(1,0,int(2*SR))[:,None]
        y=np.tanh(y/abs(y).max()*1.5);y=y/abs(y).max()*gain;sf.write(f'/tmp/{name}.wav',y,SR);os.system(f'ffmpeg -loglevel error -y -i /tmp/{name}.wav -c:a libvorbis -q:a 3 {OUT}/{name}.ogg');print(name,round(L),flush=True)
def sc(mode,root,d):m=MODES[mode];return root+12*(d//len(m))+m[d%len(m)]
def melody(s,ins,mode,root,bars,bpb,start=0,dens=.6,lo=0,hi=9,v=70,rest=.3,long=False,motif=None):
    r=s.r;rh=motif or [list(x) for x in([(0,1.5),(1.5,.5),(2,2)],[(0,1),(1,1),(2,1.5),(3.5,.5)],[(0,3),(3,1)],[(0,.5),(.5,.5),(1,1),(2,2)],[(0,2),(2.5,.5),(3,1)])];A=[r.integers(0,len(rh)) for _ in range(2)];p=r.integers(2,5);mem={}
    for b in range(bars):
        ph=b%4;key=(b%8) if b%8<2 else None
        if r.random()<rest and ph!=0:continue
        if key is not None and key in mem and r.random()<.8:seq=mem[key]
        else:
            seq=[]
            for (o,d) in rh[A[ph%2]] if not long else [(0,bpb*.95)]:
                st=r.choice([-2,-1,-1,0,1,1,2,3],p=[.1,.2,.13,.09,.2,.13,.1,.05]);p=int(np.clip(p+st,lo,hi));seq.append((o,d,p))
            if ph==3:o,d,_=seq[-1];seq[-1]=(o,max(d,1.5),int(round(p/7)*7) if len(MODES[mode])==7 else p)
            if key is not None:mem[key]=seq
        for o,d,q in seq:
            if o<bpb:s.note(ins,start+b*bpb+o,sc(mode,root,q),d*.96,v+(6 if o==0 else 0))
def pads(s,ins,mode,root,prog,bpb,barsper,bars,start=0,v=52,voic=(0,2,4),oct_=0):
    for i in range(0,bars,barsper):
        c=prog[(i//barsper)%len(prog)]
        for k in voic:s.note(ins,start+i*bpb,sc(mode,root,c+k)+12*oct_,barsper*bpb*1.02,v)
def arp(s,ins,mode,root,prog,bpb,barsper,bars,start=0,v=56,step=.5,pat=(0,2,4,7,4,2),p=.85):
    for i in range(int(bars*bpb/step)):
        b=i*step;c=prog[int(b//(bpb*barsper))%len(prog)]
        if s.r.random()<p:s.note(ins,start+b,sc(mode,root,c+pat[i%len(pat)]),step*2.2,v+(8 if i%len(pat)==0 else 0))
def drums(s,bars,bpb,pat,start=0,ins='drum'):
    for b in range(bars):
        for o,p,v in pat[b%len(pat)]:s.note(ins,start+b*bpb+o,p,.4,v)
def menu():
    s=Song(66,11);s.inst('pad',89,70);s.inst('cello',42,96,50);s.inst('harp',46,84,80);s.inst('choir',52,66);s.inst('bell',14,70,40);s.inst('fl',77,80,74)
    P=[0,5,3,4];pads(s,'pad','aeol',38,P,4,2,32,0,50,(0,4,7));arp(s,'harp','aeol',50,P,4,2,32,0,54,.5,(0,4,7,9,7,4,2,4),.8);melody(s,'cello','aeol',50,24,4,32,v=78,rest=.12);pads(s,'choir','aeol',50,P,4,2,16,64,46);melody(s,'fl','aeol',62,8,4,96,v=60)
    for i in range(0,32,8):s.note('bell',i*4,50,6,70);s.note('bell',i*4+16,45,6,56)
    s.render('menu',128,.5)
def meadow():
    s=Song(84,21);s.inst('gtr',24,84,54);s.inst('dul',15,60,84);s.inst('fid',110,58,70);s.inst('str',48,56);s.inst('fl',74,72,44);s.inst('bs',32,70);P=[0,6,3,4,0,2,6,0]
    arp(s,'gtr','dor',50,P,4,2,48,0,56,.5,(0,4,7,9,7,4),.8);pads(s,'str','dor',50,P,4,2,40,32,40);melody(s,'fl','dor',62,16,4,32,v=64,rest=.22);melody(s,'dul','dor',62,16,4,96,v=60,rest=.15);melody(s,'fid','dor',62,12,4,132,v=58,rest=.2)
    for i in range(0,48,2):s.note('bs',i*4,sc('dor',26,P[(i//2)%8])+12,7,58)
    s.render('meadow',192,.35)
def forest():
    s=Song(62,31);s.inst('cel',42,84,44);s.inst('kal',108,72,86);s.inst('pad',95,62);s.inst('cb',43,86);s.inst('fl',75,66,70);s.inst('wd',115,40,30);P=[0,1,0,5,0,3,4,0]
    pads(s,'pad','aeol',45,P,4,2,36,0,46,(0,4,8));arp(s,'kal','aeol',57,P,4,2,30,16,48,.75,(0,7,4,9,2),.5);melody(s,'cel','aeol',45,20,4,32,v=72,rest=.25,long=False);melody(s,'fl','aeol',69,12,4,96,v=52,rest=.45)
    for i in range(0,36,2):s.note('cb',i*4,sc('aeol',33,P[(i//2)%8]),7.5,62)
    for i in range(60):s.note('wd',s.r.uniform(0,140),s.r.integers(50,70),.2,s.r.integers(20,46))
    s.render('forest',144,.55,3800)
def swamp():
    s=Song(52,41);s.inst('pad',101,54);s.inst('bar',109,30);s.inst('cb',43,88);s.inst('mar',12,60,30);s.inst('fl',77,74,84);s.inst('ch',53,50);P=[0,1,0,4]
    pads(s,'pad','phr',40,P,4,2,28,0,46,(0,3,7));arp(s,'mar','phr',52,P,4,2,28,0,40,.75,(0,1,4,7,5),.42);melody(s,'fl','phr',64,20,4,24,v=62,rest=.4);pads(s,'ch','phr',52,P,4,4,12,56,40,(0,4))
    for i in range(0,28):s.note('cb',i*4,sc('phr',28,P[(i//2)%4]),3.8,64 if i%2==0 else 46)
    s.render('swamp',112,.6,2800)
def ash():
    s=Song(70,51);s.inst('syn',81,34,40);s.inst('pad',92,64);s.inst('ep',88,58,80);s.inst('sub',38,76);s.inst('bell',98,54,30);s.inst('str',44,48);P=[0,0,1,5]
    pads(s,'pad','loc',42,P,4,2,36,0,50,(0,2,6));arp(s,'syn','phr',42,P,4,2,24,32,34,.25,(0,7,4,7,1,7,4,9),.6);arp(s,'bell','phr',66,P,4,2,34,0,44,1.5,(0,4,1,7,5),.5);pads(s,'str','phr',54,P,4,2,16,80,44,(0,1,4))
    for i in range(72):s.note('sub',i*2,sc('phr',30,P[(i//4)%4]),1.6,60 if i%4==0 else 40)
    s.render('ash',144,.5,3500)
def snow():
    s=Song(56,61);s.inst('pad',89,60);s.inst('ch',52,70);s.inst('cel',8,66,84);s.inst('vln',48,66,40);s.inst('horn',60,70,60);s.inst('harp',46,60,90);P=[0,5,2,6,3,0,4,4]
    pads(s,'pad','aeol',45,P,4,2,32,0,48,(0,4,9));pads(s,'ch','aeol',57,P,4,2,16,32,44);arp(s,'cel','aeol',69,P,4,2,30,0,42,.5,(0,4,7,2,9,4,7,11),.45);melody(s,'horn','aeol',45,12,4,64,v=66,rest=.2);melody(s,'vln','aeol',57,14,4,68,v=54,rest=.3,long=True)
    s.render('snow',128,.65,6000)
def deepm():
    s=Song(46,71);s.inst('ch',52,72);s.inst('pad',94,64);s.inst('cb',43,96);s.inst('bell',14,80);s.inst('v',53,60,84);s.inst('tr',44,54);P=[0,1,0,1]
    pads(s,'ch','phr',38,P,4,4,24,0,48,(0,4,8));pads(s,'pad','loc',50,P,4,4,24,0,42,(0,1,4));melody(s,'v','phr',62,16,4,24,v=54,rest=.4,long=True)
    for i in range(0,24,2):s.note('bell',i*4,38 if i%4==0 else 39,7,74);s.note('cb',i*4,26,7.8,80)
    for i in range(8,24,4):s.note('tr',i*4,62,8,40);s.note('tr',i*4,63,8,40)
    s.render('deep',96,.7,2600)
def nightm():
    s=Song(54,81);s.inst('pf',0,66);s.inst('pad',89,58);s.inst('vc',42,60,44);s.inst('mus',10,46,86);P=[0,3,5,4]
    pads(s,'pad','aeol',45,P,4,2,32,0,42,(0,4,7));melody(s,'pf','aeol',57,26,4,8,v=50,rest=.35);arp(s,'mus','aeol',69,P,4,2,24,24,34,1.,(0,4,2,7),.4);melody(s,'vc','aeol',45,12,4,64,v=54,rest=.3,long=True);s.render('night',128,.65,4200)
DK=lambda a:[[(0,41,112),(.75,41,70),(1.5,43,92),(2,41,104),(2.75,45,72),(3,43,96),(3.5,45,80)],[(0,41,112),(.5,45,64),(1,43,86),(1.75,41,74),(2,41,104),(2.5,43,80),(3,45,98),(3.25,45,70),(3.5,43,92)]]
def fight():
    s=Song(118,91);s.inst('tk',116,118);s.inst('str',48,84,50);s.inst('cb',43,100);s.inst('fid',110,72,76);s.inst('br',61,66);s.inst('tr',44,70,80);s.inst('drum',-1,96);P=[0,0,5,6,0,0,1,4]
    drums(s,32,4,DK(0),0,'tk')
    for i in range(256):s.note('cb',i*.5,sc('aeol',38,P[(i//8//1)%8 if 0 else (i//16)%8])-(12 if i%8==0 else 0),.4,88 if i%4==0 else 66)
    for i in range(128,256):s.note('str',i*.5,sc('aeol',50,P[(i//16)%8]+(0,2,4,2)[i%4]),.42,66)
    melody(s,'fid','aeol',62,14,4,32,v=78,rest=.1);melody(s,'br','aeol',50,14,4,72,v=74,rest=.15);pads(s,'tr','aeol',62,P,4,2,16,64,56,(0,2));s.render('fight',128,.25)
def boss(name,seed,bpm,mode,root,extra):
    s=Song(bpm,seed);s.inst('tk',116,122);s.inst('tim',47,104);s.inst('str',48,90,46);s.inst('cb',43,104);s.inst('br',61,84,74);s.inst('ch',52,96);s.inst('bell',14,86);s.inst('ld',extra,78,70);s.inst('drum',-1,92);P=[0,0,1,0,5,5,4,1];B=40
    drums(s,B,4,DK(1),0,'tk')
    for b in range(B):
        s.note('tim',b*4,root-12,1,96);
        if b%2:s.note('tim',b*4+3,root-5,.8,80);s.note('tim',b*4+3.5,root-12,.5,88)
        for k in(0,1,2,3):s.note('drum',b*4+k+.5,42,.1,44)
        if b%8==0:s.note('bell',b*4,root,6,96);s.note('drum',b*4,49,2,84)
    for i in range(B*8):
        g=(0,0,3,0,0,4,3,1)[i%8];s.note('cb',i*.5,sc(mode,root-12,P[(i//16)%8]),.38,96 if i%8 in(0,3,6) else 70)
        if i>=64:s.note('str',i*.5,sc(mode,root+12,P[(i//16)%8]+g),.4,72)
    pads(s,'ch',mode,root+12,P,4,2,B-8,32,78,(0,2,4));melody(s,'br',mode,root,16,4,64,v=92,rest=.08);melody(s,'ld',mode,root+24,12,4,112,v=82,rest=.08);s.render(name,B*4,.32)
def ending():
    s=Song(60,101);s.inst('pf',0,80);s.inst('str',48,80);s.inst('ch',52,70);s.inst('cel',42,92,46);s.inst('harp',46,72,84);s.inst('bell',14,70);P=[0,4,5,3,0,4,3,3]
    arp(s,'pf','maj',50,P,4,1,32,0,56,.5,(0,4,7,9,11,9,7,4),.92);pads(s,'str','maj',50,P,4,1,24,32,48);melody(s,'cel','maj',50,14,4,32,v=78,rest=.05);pads(s,'ch','maj',62,P,4,1,16,64,48);melody(s,'str','maj',62,14,4,72,v=70,rest=.08);s.note('bell',0,50,8,90);s.note('bell',64,50,8,90);s.render('ending',128,.5,loop=False)
def sting(name,notes,prog,bpm=80,wet=.6):
    s=Song(bpm,5);s.inst('a',prog[0],100);s.inst('b',prog[1],86);s.inst('t',47,110)
    for b,p,d,v,k in notes:s.note('ab'[k] if k<2 else 't',b,p,d,v)
    s.render(name,8,wet,loop=False,tail=4)
def stings():
    sting('st_place',[(0,38,5,80,1),(0,50,1.5,70,0),(1,57,1.5,72,0),(2,62,1,72,0),(2.5,65,1.2,74,0),(3.5,64,4,76,0),(3.5,45,4,70,1)],(42,52));sting('st_win',[(0,38,2,110,2),(0,50,6,100,1),(0,57,6,96,1),(0,62,1,96,0),(1,65,1,96,0),(2,69,1,100,0),(3,74,5,108,0),(3,38,2,110,2),(3,65,5,96,0)],(61,52),96);sting('st_boss',[(0,26,2,120,2),(0,38,7,110,1),(0,39,7,96,1),(1.5,26,2,120,2),(3,26,3,124,2),(0,50,3,100,0),(3,51,5,112,0),(3,45,5,104,0)],(61,53),90);sting('st_dread',[(0,38,7,80,1),(.5,39,7,72,1),(1,44,7,64,1),(2,74,5,46,0),(2.2,75,5,46,0)],(44,52),60)
for g in(menu,meadow,forest,swamp,ash,snow,deepm,nightm,fight,lambda:boss('boss_a',111,124,'aeol',38,110),lambda:boss('boss_b',121,112,'phr',36,81),lambda:boss('boss_c',131,136,'loc',37,53),ending,stings):g()

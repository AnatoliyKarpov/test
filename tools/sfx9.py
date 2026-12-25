# 1.7: живые записи из набора Sonniss GDC 2026 (royalty-free, можно в продаже) + своё. Исходники лежат отдельно, в игру идут только сведённые куски
import sys,subprocess,glob,numpy as np
from scipy.signal import butter,sosfilt,sosfiltfilt,resample,fftconvolve
SRC='/mnt/user-data/uploads/звуки/';O='/home/claude/game/audio/sfx/';sr=44100;rg=np.random.default_rng(1709);DO=sys.argv[1:]
def rd(f,a=0,d=None):
    c=['ffmpeg','-loglevel','error']+(['-ss',str(a)] if a else[])+(['-t',str(d)] if d else[])+['-i',f,'-map','0:a:0','-f','f32le','-ac','2','-ar',str(sr),'-'];return np.frombuffer(subprocess.run(c,capture_output=True).stdout,'<f4').reshape(-1,2).astype(float)
_c={}
def G(k,a=0,d=None):
    f=glob.glob(SRC+'**/*'+k+'*.wav',recursive=True)[0];return rd(f,a,d)
def flt(y,lo=None,hi=None,o=2):
    if lo:y=sosfilt(butter(o,lo/(sr/2),'high',output='sos'),y,axis=0)
    if hi:y=sosfilt(butter(o,min(.98,hi/(sr/2)),output='sos'),y,axis=0)
    return y
pit=lambda y,r:resample(y,max(8,int(len(y)/r)),axis=0)
def fade(y,a=.004,b=.06):
    y=y.copy();n=max(1,int(a*sr));m=min(len(y)//2,max(1,int(b*sr)));y[:n]*=np.linspace(0,1,n)[:,None];y[-m:]*=np.linspace(1,0,m)[:,None]**1.6;return y
def lay(L,*P):
    n=int(L*sr);o=np.zeros((n,2))
    for y,g,t in P:
        i=int(t*sr);m=min(len(y),n-i)
        if m>0:o[i:i+m]+=y[:m]/(np.abs(y).max()+1e-9)*g
    return o
def comp(y,k=1.6):y=y/(np.abs(y).max()+1e-9);return np.tanh(y*k)/np.tanh(k)
def mono(y,w=.35):m=y.mean(1,keepdims=True);return m+(y-m)*w
RMS={'step_puddle':-22.5,'step_water':-20.5,'step_mud':-23.5,'hit_metal':-18.5,'block':-15.8,'block_w':-20,'fire':-23,'sizzle':-27,'thunder':-15.5,'gnaw':-23,'cloth':-28,'latch':-25,'amb_sea':-21.5,'amb_lap':-24,'amb_howlw':-24,'wbark':-17,'jaws':-18,'page':-24}
def sv(n,y,pk=.7,q=5,loop=False):
    y=y/(np.abs(y).max()+1e-9)*pk;R=RMS.get(n,RMS.get(n.rstrip('0123456789')))
    if R is not None:
        T=10**(R/20);g=1.
        for _ in range(14):z=np.tanh(y*g/.9)*.9;g*=min(1.6,T/(np.sqrt((z**2).mean())+1e-9))
        y=z*(pk/max(pk,np.abs(z).max())) if False else z;pk=np.abs(z).max()
    y=y if loop else fade(y,.0015,.03);subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ac','2','-ar',str(sr),'-i','-','-c:a','libvorbis','-q:a',str(q),O+n+'.ogg'],input=y.astype('<f4').tobytes());print(n,round(len(y)/sr,2),end=' · ')
def loop(y,L,x=2.):
    n=int(L*sr);k=int(x*sr);a=y[:n].copy();t=np.linspace(0,1,k)[:,None];a[:k]=a[:k]*np.sqrt(t)+y[n:n+k]*np.sqrt(1-t);return a
want=lambda *k:not DO or any(x in DO for x in k)
exp_=lambda n,at,de:(np.minimum(1,np.arange(n)/sr/at)*np.exp(-np.maximum(0,np.arange(n)/sr-at)/de))[:,None]
W=None
def splash(i,L):
    """один всплеск из записи озера"""
    global W
    if W is None:W=flt(G('WATRLap'),160,9000)
    T=[29.02,21.70,33.26,24.70,26.28,20.34,25.24,7.24,93.46,30.88,15.02,10.38,7.84,96.10];return W[int((T[i%len(T)]-.0)*sr):int((T[i%len(T)]+L)*sr)]
kn=lambda n:rd('/home/claude/steps/kn_'+n+'.ogg')
if want('steps'):
    for i in range(6): # лужа
        a=pit(splash(i,.5),rg.uniform(1.15,1.4));b=pit(splash(i+5,.5),rg.uniform(1.0,1.2));s=flt(pit(kn('carpet%d'%(i%5)),.8),None,900);sv(f'step_puddle{i+1}',flt(mono(lay(.46,(s,.55,0),(flt(a,350)*exp_(len(a),.012,.09),.55,.006),(flt(b,500)*exp_(len(b),.05,.10),.26,.07))),None,8500),.60)
    for i in range(4): # по колено
        a=pit(splash(i,.7),rg.uniform(.80,.95));b=pit(splash(i+4,.7),rg.uniform(.95,1.15));sv(f'step_water{i+1}',flt(mono(lay(.62,(a*exp_(len(a),.03,.16),.8,0),(flt(b,300)*exp_(len(b),.10,.15),.45,.15))),None,7000),.64)
    M=flt(G('Eating Meat'),70,5200);TT=[6.72,16.03,1.10,13.02,5.52,15.16]
    for i in range(6): # болото: мягкий вес и чавк
        m=pit(M[int(TT[i]*sr):int((TT[i]+.3)*sr)],rg.uniform(.70,.82));s=flt(pit(kn('carpet%d'%(i%5)),.72),None,800);w=pit(splash(i+3,.4),.9);sv(f'step_mud{i+1}',flt(mono(lay(.44,(s,.8,0),(flt(m,None,2600)*exp_(len(m),.012,.10),.42,.012),(flt(w,300,3500)*exp_(len(w),.03,.08),.12,.03))),None,4200),.62)
    for i in range(8): # мокрая трава
        g=rd(O+f'step_v1_{i+1}.ogg');w=pit(splash(i+2,.4),rg.uniform(1.1,1.3));sv(f'step_wet{i+1}',mono(lay(.40,(flt(g,None,5400),.85,0),(flt(w,600,5500)*exp_(len(w),.014,.06),.13,.01))),.56)
if want('hits'):
    S=G('SWING IMPACTS');T=[.21,3.24,6.23,9.22,12.23,15.22,18.2,21.21,24.2,27.24,30.24,33.24]
    P=G('4 x Punch');PT=[.32,1.19,2.24,3.29]
    for i in range(4):
        p=P[int((PT[i]-.02)*sr):int((PT[i]+.42)*sr)];h=S[int((T[i*2]-.03)*sr):int((T[i*2]+.45)*sr)];m=G('Blood Spill') ;sv(f'hit_flesh{i+1}',comp(lay(.40,(flt(p,60,7000),.8,0),(flt(h,45,1800),.55,.0),(flt(pit(m,rg.uniform(.85,1.1)),500,6500),.35,.012)),1.8),.72)
    H=G('METAL SWING HIT')
    e=np.abs(H).mean(1);k=int(np.argmax(np.convolve(e,np.ones(400)/400,'same')));print('металл пик',k/sr)
    SS=G('Spear And Stick');ST=[2.59,7.09,2.01,5.06,9.35,8.60];SL=G('Sword Slide');LT=[4.35,10.83,6.35,8.49]
    for i in range(2):
        a=H[max(0,k-400):k+int(.9*sr)];sl=SL[int((LT[i]-.03)*sr):int((LT[i]+.4)*sr)];sv(f'hit_metal{i+1}',lay(.62,(flt(pit(a,[1.,1.12][i]),120,9500)*exp_(len(pit(a,[1.,1.12][i])),.001,.22),.7,0),(sl,.35,.0)),.62)
    sh=G('Shield Spin',30.0,3.0);w=SS[int(2.57*sr):int(2.95*sr)];sv('block',comp(lay(.46,(flt(w,70,6000),.8,0),(flt(sh[int(.44*sr):int(.9*sr)],200,6000),.35,.002)),1.5),.70)
    for i in range(4):q=SS[int((ST[i]-.02)*sr):int((ST[i]+.35)*sr)];sv(f'block_w{i+1}',flt(q,60,8000),.66)
    for i in range(3): # тяжёлый взмах из той же серии, до удара
        a=S[int((T[i+5]+1.2)*sr):int((T[i+5]+2.99)*sr)];e=np.convolve(np.abs(a).mean(1),np.ones(2000)/2000,'same');j=int(e[:int(1.6*sr)].argmax());print('взмах',round(j/sr,2),round(float(e.max()),4),end=' ')
if want('wolf'):
    B=G('Dog Barks');BT=[.28,1.66,3.54,4.94]
    for i in range(4):b=pit(B[int(BT[i]*sr):int((BT[i]+.55)*sr)],rg.uniform(.66,.76));sv(f'wbark{i+1}',flt(b,70,6500),.70)
    D=G('Dog Shuffle');E=G('Eating Meat')
    for i,(a,b) in enumerate(((.5,1.5),(3.4,5.3))):sv(f'wgrunt{i+1}',flt(pit(D[int(a*sr):int(b*sr)],.82),70,6000),.55)
    for i,(a,b) in enumerate(((.7,3.6),(4.8,7.9),(12.9,16.3))):sv(f'gnaw{i+1}',flt(pit(E[int(a*sr):int(b*sr)],.95),60,7500),.60)
    N=B[int(3.50*sr):int(3.80*sr)];j=G('Click Deep Mechanism');sv('jaws',lay(.34,(flt(pit(N,.8),200,5000),.55,0),(flt(pit(G('ice block snapping',0,.3),1.),400,7000),.35,.07)),.62)
if want('boss'):
    a=G('T Rex');b=G('Large Herbivore');c=G('Sea Beast');d=G('Orc Male Attack');e=G('Death Whistle Distortion');h=G('Raptor Flair');u=G('Flutter Death');z=G('Grim Pain');br=G('Braam Slow');bo=G('Booms_Vol2_075')
    sv('b_horn',lay(5.2,(flt(pit(b,.92),35,7000)[:int(5*sr)],.8,0),(flt(br,40,4000),.4,.0)),.78);sv('b_hoot',lay(3.4,(flt(pit(e,.62),90,5200),.7,0),(flt(pit(h,.6),80,4500),.35,.05)),.70)
    sv('b_tide',lay(4.8,(flt(pit(c,.86),40,7000),.85,0),(flt(pit(G('Gurgling'),.8),60,4000),.35,.1)),.76);sv('b_roar',lay(4.6,(flt(pit(a,.84),35,8000),.9,0),(flt(pit(d,.7),50,5000),.4,.05)),.80)
    sv('b_scream',lay(3.6,(flt(e,120,8000),.55,0),(flt(pit(z,.7),90,6000),.55,.1),(flt(pit(u,.8),80,5000),.3,.3)),.72);sv('b_boom',flt(bo,28,9000)[:int(4.5*sr)],.82)
    ic=G('surface cracking');ib=G('ice block snapping');ih=G('block of ice crushed');fr=G('Skill Freeze')
    sv('ice1',flt(ic,60,11000)[:int(2.2*sr)],.66);sv('ice2',flt(ib,60,11000)[:int(2.4*sr)],.66);sv('ice3',flt(ih,50,10000)[:int(1.8*sr)],.70);sv('ice_burst',flt(fr,50,11000),.70)
if want('amb'):
    w=G('Pebble Beach',8,72);sv('amb_sea',loop(flt(w,45,11000),48,4.),.62,4,True)
    c=flt(G('24 Campfire',30,60),60,9500);sv('fire',loop(c,18,2.),.60,4,True)
    p=G('Putting Out Fire');sv('sizzle',flt(p,120,9000)[int(.05*sr):int(4.8*sr)],.62)
    l=flt(G('WATRLap',36,60),60,8500);sv('amb_lap',loop(l,30,4.),.55,4,True)
    m=flt(G('Meadow Pip',4,80),180,10500);sv('amb_meadow',loop(m,40,5.),.50,4,True)
    v=flt(G('ChimneyWind',5,60),40,5200);sv('amb_howlw',loop(v,32,4.),.55,4,True)
if want('storm'):
    s=G('Texas',2.5,14);r=G('Interior Thunder');sv('thunder1',flt(s,28,11000)[:int(9.*sr)],.86);sv('thunder3',flt(r,25,5000)[:int(12*sr)],.74);s2=G('Texas',43.2,7.5);sv('thunder2',flt(s2,28,9000),.70)
if want('ui'):
    p=G('Slow Page Turns');e=np.convolve(np.abs(p).mean(1),np.ones(4000)/4000,'same');k=int(e.argmax());sv('page',flt(p[max(0,k-int(.7*sr)):k+int(.9*sr)],150,9000),.50);sv('latch',flt(G('Click Deep Mechanism'),60,9000),.55)
    c=[G('ClothMovement24'),G('ClothMovement29')]
    for i in range(3):sv(f'cloth{i+1}',flt(pit(c[i%2],[.9,1.,1.1][i]),120,7500)[:int(1.0*sr)],.42)
print()

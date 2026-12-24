# Шаги по мокрой траве, грязи, лужам и камню под открытым небом; лопата. Основа — живые записи шагов
import re,os
s5=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'sfx5.py')).read().split("if __name__=='__main__'")[0];exec(s5)
def rd(n):
    b=subprocess.run(['ffmpeg','-loglevel','error','-i',O+n+'.ogg','-f','f32le','-ac','1','-ar',str(sr),'-'],capture_output=True).stdout;return np.frombuffer(b,'<f4').astype(float)
def pad(y,n):return np.r_[y,np.zeros(max(0,n-len(y)))][:n]
def add_(y,g,t):
    k=int(max(0,t)*sr);m=min(len(g),len(y)-k)
    if m>0:y[k:k+m]+=g[:m]
def squish(d=.09,f=520,q=1.):   # мокрое чавканье: воздух и вода выходят из-под подошвы
    n=int(sr*d);t=np.arange(n)/sr;u=t/d;ph=2*np.pi*np.cumsum(f*(1+1.1*u**1.6))/sr;am=(.55+.45*np.sin(2*np.pi*rg.uniform(38,62)*t+rg.uniform(0,6)))*np.sin(np.pi*np.minimum(1,u*1.02))**1.3
    return q*(np.sin(ph)*.22+bp(rg.normal(size=n+400),f*.8,f*4.2)[400:]*.9)*am
def drop(a=1.):g=plink() if rg.random()<.55 else leaf();return g*a
def out(n,y,pk):
    y=y*np.minimum(1,(len(y)/sr-np.arange(len(y))/sr)/.05);d=int(rg.uniform(4,11));sv(n,np.stack([y,np.r_[np.zeros(d),y[:-d]]*.93]),pk)
def wetgrass(i):
    n=int(sr*.42);b=pad(rd(f'step_v1_{1+(i-1)%8}'),n);b=lp(b/np.abs(b).max(),4200);y=b*.62;t0=rg.uniform(.012,.03)
    add_(y,squish(rg.uniform(.07,.11),rg.uniform(480,760),.34),t0);add_(y,squish(rg.uniform(.05,.09),rg.uniform(700,1100),.24),t0+rg.uniform(.09,.13))
    for _ in range(int(rg.uniform(7,13))):add_(y,leaf()*rg.uniform(.10,.30),t0+rg.exponential(.055))
    for _ in range(int(rg.uniform(1,4))):add_(y,plink()*rg.uniform(.05,.13),t0+rg.uniform(.05,.25))
    out(f'step_wet{i}',y,.62)
def mud(i):
    n=int(sr*.46);t=np.arange(n)/sr;y=np.zeros(n);y+=(np.sin(2*np.pi*(74*t-60*t*t))*.8+lp(rg.normal(size=n),210)*1.7)*np.exp(-t*27)*np.minimum(1,t*240)
    add_(y,squish(rg.uniform(.11,.16),rg.uniform(230,340),.62),.02);r=squish(rg.uniform(.08,.12),rg.uniform(300,520),.5);add_(y,r,rg.uniform(.17,.22));p=int(sr*.02);tt=np.arange(p)/sr;add_(y,np.sin(2*np.pi*(260+5200*tt)*tt)*np.exp(-tt*150)*.55,rg.uniform(.27,.31)) # подошва отлипает
    for _ in range(5):add_(y,ground()*rg.uniform(.10,.25),rg.uniform(.02,.2))
    out(f'step_mud{i}',lp(y,3400,1),.66)
def puddle(i):
    n=int(sr*.52);t=np.arange(n)/sr;y=np.zeros(n);c=rg.uniform(1100,1700)
    y+=bp(rg.normal(size=n),380,c*2.6,1)*np.exp(-t*21)*np.minimum(1,t*260)*.95+bp(rg.normal(size=n),2200,7200,1)*np.exp(-((t-.045)/.035)**2)*.42+np.sin(2*np.pi*(120*t-90*t*t))*np.exp(-t*38)*.5
    for _ in range(int(rg.uniform(16,28))):add_(y,plink()*rg.uniform(.10,.42),.03+rg.exponential(.085))
    for _ in range(14):add_(y,leaf()*rg.uniform(.08,.26),.05+rg.exponential(.08))
    out(f'step_puddle{i}',y,.66)
def rock(i):   # камень под небом: сухой каблук и крошка, без эха
    n=int(sr*.30);t=np.arange(n)/sr;y=np.zeros(n)
    for k,(a,dt) in enumerate(((1.,.004),(rg.uniform(.45,.7),rg.uniform(.075,.105)))):
        u=np.maximum(0,t-dt);g=(t>=dt)*1.
        for f,q,am in((rg.uniform(170,230),62,.9),(rg.uniform(520,760),120,.5),(rg.uniform(1300,2100),210,.34),(rg.uniform(3000,4300),330,.16)):y+=a*am*np.sin(2*np.pi*f*u)*np.exp(-u*q)*g
        y+=a*bp(rg.normal(size=n),900,5200,1)*np.exp(-u*150)*g*.42
    for _ in range(int(rg.uniform(9,18))): # песчинки под подошвой
        m=int(sr*rg.uniform(.002,.007));add_(y,bp(rg.normal(size=m+200),1800,6800,1)[200:]*np.hanning(m)*rg.uniform(.10,.36),.01+rg.uniform(0,.15))
    out(f'step_rock{i}',y*np.minimum(1,t*900),.58)
def dig(i):
    n=int(sr*.62);t=np.arange(n)/sr;y=np.zeros(n)
    y+=(np.sin(2*np.pi*(92*t-50*t*t))*.7+lp(rg.normal(size=n),300)*1.3)*np.exp(-t*24)*np.minimum(1,t*500)+bp(rg.normal(size=n),1700,5200,1)*np.exp(-((t-.05)/.045)**2)*.55 # штык входит
    for _ in range(90):
        m=int(sr*rg.uniform(.004,.016));f=rg.uniform(350,2400);c=rg.uniform(.05,.16) if rg.random()<.4 else .27+abs(rg.normal(0,.07));add_(y,bp(rg.normal(size=m+300),f*.6,f*1.7)[300:]*np.hanning(m)*rg.uniform(.10,.5),c)
    y+=lp(rg.normal(size=n),260)*np.exp(-((t-.30)/.04)**2)*1.1;out(f'dig{i}',lp(y,5200,1),.7)
if __name__=='__main__':
    [wetgrass(i) for i in range(1,9)];[mud(i) for i in range(1,7)];[puddle(i) for i in range(1,7)];[rock(i) for i in range(1,7)];[dig(i) for i in range(1,5)]
def clap1():
    n=int(sr*.09);t=np.arange(n)/sr;f=rg.uniform(900,1500);return (bp(rg.normal(size=n+300),f*.55,f*2.1)[300:]*np.exp(-t*rg.uniform(70,95))+.5*bp(rg.normal(size=n+300),220,520)[300:]*np.exp(-t*110))*np.minimum(1,t*2500)
def claps():
    n=int(sr*1.75);y=np.zeros((2,n))
    for i in range(8):
        t0=.10+i*.196+rg.uniform(-.012,.012);g=clap1()*rg.uniform(.75,1.);k=int(t0*sr);m=min(len(g),n-k);y[0,k:k+m]+=g[:m];y[1,k+8:k+8+m-8]+=g[:m-8]*.92
    sv('clap',y,.6)
def cloth():
    n=int(sr*.42);t=np.arange(n)/sr;y=bp(rg.normal(size=n),500,4200,1)*(np.exp(-((t-.08)/.05)**2)+.7*np.exp(-((t-.23)/.07)**2))*slow(n,.03,.3,1.);sv('cloth',np.stack([y,np.r_[np.zeros(9),y[:-9]]]),.4)
def dance(): # притопы, хлопки и бубен
    L=4.8;n=int(sr*L);y=np.zeros(n);b=60/132
    for i in range(int(L/b*2)):
        t0=i*b/2
        if i%4==0:m=int(sr*.2);t=np.arange(m)/sr;add_(y,(np.sin(2*np.pi*(95*t-120*t*t))*1.1+lp(rg.normal(size=m),500)*.8)*np.exp(-t*26),t0)
        if i%4==2:add_(y,clap1()*.9,t0)
        m=int(sr*.12);t=np.arange(m)/sr;add_(y,sum(np.sin(2*np.pi*f*t+rg.uniform(0,6)) for f in(4100,5230,6470,7900))*np.exp(-t*(34 if i%2 else 20))*(.05 if i%2 else .10),t0+.004)
    sv('dance',np.stack([y,np.r_[np.zeros(13),y[:-13]]]),.6)
if __name__=='__main__':claps();cloth();dance()

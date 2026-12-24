# Шипение, рог, костяшки, звон в ушах, капкан
import re,os
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'sfx3.py')).read().split("save('whale'")[0];exec(src.replace('__file__',repr(os.path.abspath(__file__))))
bp=lambda y,a,b:sosfilt(butter(2,[a,b],'band',fs=sr,output='sos'),y)
t=np.arange(int(sr*2.2))/sr;y=bp(rg.normal(size=len(t)),1800,9000)*np.exp(-t*1.5)*np.minimum(1,t*30);y*=.75+.25*np.sin(2*np.pi*7*t+3*np.sin(t*9));
for _ in range(60):i=int(rg.uniform(0,1.6)*sr);n=int(sr*.006);y[i:i+n]+=rg.normal(size=n)*np.linspace(1,0,n)*rg.uniform(.4,1.6)
save('sizzle',rev(y,.6,.15))
y=np.zeros(int(sr*4.2))
for t0,d,f0 in((0,1.5,147),(1.35,2.4,196)):
    n=int(sr*d);t=np.arange(n)/sr;u=t/d;f=f0*(1-.09*np.exp(-t*9)+.004*np.sin(2*np.pi*5*t)-.05*np.maximum(0,u-.85)/.15);ph=2*np.pi*np.cumsum(f)/sr;e=np.minimum(1,t/.09)*np.minimum(1,(d-t)/.25);br=.25+.75*np.minimum(1,t/.4);s_=sum(np.sin(ph*k+.3*k)*k**-(1.9-.9*br) for k in range(1,14))*e;s_+=bp(rg.normal(size=n),300,1500)*.35*e;i=int(t0*sr);y[i:i+n]+=s_[:len(y)-i]
save('horn',rev(y,3.2,.42))
y=np.zeros(int(sr*1.3))
for i in range(26):
    a=int((rg.uniform(0,.85)**1.1)*sr);n=int(sr*.09);tt=np.arange(n)/sr;f=rg.uniform(900,2600);y[a:a+n]+=(np.sin(2*np.pi*f*tt)+.5*np.sin(2*np.pi*f*2.7*tt))*np.exp(-tt*70)*rg.uniform(.3,1.)
for i in range(4):a=int(rg.uniform(.05,.7)*sr);n=int(sr*.4);tt=np.arange(n)/sr;y[a:a+n]+=sum(np.sin(2*np.pi*f*tt)*np.exp(-tt*(12+k*5)) for k,f in enumerate((1240,2130,3370)))*.3
save('rattle',rev(y,.9,.2))
t=np.arange(int(sr*3.))/sr;save('ring_ear',(np.sin(2*np.pi*3150*t)+.6*np.sin(2*np.pi*3158*t)+.25*np.sin(2*np.pi*4720*t))*np.minimum(1,t*12)*np.exp(-t*1.25)+.15*bp(rg.normal(size=len(t)),100,500)*np.exp(-t*4))

# 1.6: цветы для полей. Лёгкие: их в кадре тысячи
import sys;ARG=sys.argv[1:];sys.argv=[sys.argv[0]]
from props import *
from mk import *
B={}
def vp(f):B[f.__name__]=f;return f
GR='#58793a'
def petal(p,a,l,w,up,c,droop=0.):
    d=np.array([math.cos(a),math.sin(a),0]);s=np.array([-d[1],d[0],0]);p=np.array(p,float);m=p+d*l*.55+[0,0,up*.7];e=p+d*l+[0,0,up-droop]
    return Part([p,m-s*w,e,m+s*w],[(0,1,2,3)],c,n=np.array([[0,0,1.]]*4))
def stem(x,y,h,lx,ly,r=.007,c=GR):return tube([(x,y,0),(x+lx*.4,y+ly*.4,h*.55),(x+lx,y+ly,h)],[r*1.3,r,r*.8],c,3)
def leaf(x,y,z,a,l,w,c=GR):return petal((x,y,z),a,l,w,l*.45,c,l*.25)
@vp
def fl_poppy():
    o=[]
    for i in range(3):
        x,y=U(-.22,.22),U(-.22,.22);h=U(.34,.52);lx,ly=U(-.05,.05),U(-.05,.05);o.append(stem(x,y,h,lx,ly));t=(x+lx,y+ly,h);c=['#c8301f','#d6432a','#b82a22'][i%3];a0=U(0,6)
        for j in range(4):o.append(petal(t,a0+j*1.57,.085,.062,.030 if j%2 else .045,c))
        o.append(ell(.016,'#1f1a18',5,3).tr((t[0],t[1],h+.012)));o.append(leaf(x,y,.03,U(0,6),.17,.022))
    return o
@vp
def fl_lupin():   # иван-чай: высокая свеча
    o=[]
    for i in range(2):
        x,y=U(-.2,.2),U(-.2,.2);h=U(.50,.74);lx,ly=U(-.06,.06),U(-.06,.06);o.append(stem(x,y,h,lx,ly,.009,'#6b5a3e'))
        for j in range(7):
            q=j/6;z=h*(.50+.48*q);k=1-q*.75;b=(x+lx*(.5+.5*q),y+ly*(.5+.5*q),z);a=j*2.4
            for g in(0,2.1,4.2):o.append(petal(b,a+g,.075*k+.012,.032*k+.006,.018,['#8c5a94','#9d6da4','#7a4d86'][(j+i)%3],.02))
        for j in range(4):o.append(leaf(x+lx*.3,y+ly*.3,h*(.12+.1*j),j*2.4+i,.15,.016))
    return o
@vp
def fl_corn():   # василёк
    o=[]
    for i in range(4):
        x,y=U(-.24,.24),U(-.24,.24);h=U(.30,.48);lx,ly=U(-.05,.05),U(-.05,.05);o.append(stem(x,y,h,lx,ly,.006,'#6d8468'));t=(x+lx,y+ly,h);a0=U(0,6)
        for j in range(6):o.append(petal(t,a0+j*1.047,.062,.024,.026,['#3a5cc4','#4a70d6','#3450ac'][j%3]))
        o.append(ell((.014,.014,.018),'#3b2f7a',5,3).tr((t[0],t[1],h+.006)))
    return o
@vp
def fl_daisy():
    o=[]
    for i in range(4):
        x,y=U(-.24,.24),U(-.24,.24);h=U(.24,.42);lx,ly=U(-.05,.05),U(-.05,.05);o.append(stem(x,y,h,lx,ly,.006));t=(x+lx,y+ly,h);a0=U(0,6)
        for j in range(7):o.append(petal(t,a0+j*.8976,.068,.020,.006,'#efece2'))
        o.append(ell((.021,.021,.013),'#e2a92c',6,3).tr((t[0],t[1],h+.006)))
    return o
@vp
def fl_butter():   # лютики
    o=[]
    for i in range(6):
        x,y=U(-.26,.26),U(-.26,.26);h=U(.18,.36);lx,ly=U(-.05,.05),U(-.05,.05);o.append(stem(x,y,h,lx,ly,.005));t=(x+lx,y+ly,h);a0=U(0,6)
        for j in range(5):o.append(petal(t,a0+j*1.2566,.040,.024,.020,'#e8bd25'))
    return o
if __name__=='__main__':
    for n in(ARG or B):
        reset();rng.bit_generator.state=np.random.default_rng(abs(sum(ord(c)*(i+7) for i,c in enumerate(n)))).bit_generator.state
        P=B[n]();to_mesh(P,n,True,14 if len(P)>30 else 20,.5);export(n);print('##',n,sum(len(p.f) for p in P),flush=True)

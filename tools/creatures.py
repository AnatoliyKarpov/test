import sys;sys.path.insert(0,__file__.rsplit('/',1)[0])
from mk import *
S=lambda t,p=0:math.sin(2*math.pi*(t+p))
def add(*ps):
    r={}
    for p in ps:
        for k,v in p.items():
            a=np.zeros(6);b=np.zeros(6);a[:len(r.get(k,()))]=r.get(k,());b[:len(v)]=v;r[k]=tuple(a+b)
    return r
# ---------- гуманоид ----------
def hum_bones(h=1.8,w=1.,arm=1.,leg=1.,hunch=0.):
    k=h/1.8;hip=.92*k*leg;sh=hip+.50*k;y=-hunch
    B={'root':(None,(0,0,0),(0,0,.2)),'hips':('root',(0,0,hip),(0,0,hip+.14*k)),'spine':('hips',(0,0,hip+.14*k),(0,y*.4,hip+.32*k)),'chest':('spine',(0,y*.4,hip+.32*k),(0,y,sh+.06*k)),'head':('chest',(0,y*1.15,sh+.1*k),(0,y*1.3,sh+.42*k))}
    for s,x in(('L',1),('R',-1)):
        ax=.21*w*k*x
        B['armU.'+s]=('chest',(ax,y,sh),(ax+.05*k*x,y,sh-.30*k*arm));B['armL.'+s]=('armU.'+s,(ax+.05*k*x,y,sh-.30*k*arm),(ax+.07*k*x,y-.02,sh-.58*k*arm));B['hand.'+s]=('armL.'+s,(ax+.07*k*x,y-.02,sh-.58*k*arm),(ax+.075*k*x,y-.03,sh-.70*k*arm))
        lx=.105*w*k*x
        B['legU.'+s]=('hips',(lx,0,hip),(lx*1.1,-.01,hip*.53));B['legL.'+s]=('legU.'+s,(lx*1.1,-.01,hip*.53),(lx*1.1,.02,.08*k));B['foot.'+s]=('legL.'+s,(lx*1.1,.02,.08*k),(lx*1.1,-.17*k,.03))
    return B
def hum_body(B,h,c,w=1.,bulk=1.):
    k=h/1.8*bulk;P=[];g=lambda n:(np.array(B[n][1]),np.array(B[n][2]))
    a,b=g('hips');P.append(ell((.165*w*k,.125*k,.14*k),c['pants'],bone='hips').tr(a+[0,0,.02]))
    a,b=g('spine');P.append(ell((.16*w*k,.12*k,.18*k),c['top'],bone='spine').tr((a+b)/2))
    a,b=g('chest');P.append(ell((.205*w*k,.145*k,.2*k),c['top'],bone='chest').tr((a+b)/2+[0,0,.02]))
    a,b=g('head');P.append(limb(a-[0,0,.08*k],a+[0,0,.05],.065*k,.06*k,c['skin'],bone='head'));P.append(ell((.115*k,.13*k,.15*k),c['skin'],bone='head').tr((a+b)/2+[0,-.015*k,.02*k]))
    for s in'LR':
        a,b=g('armU.'+s);P.append(limb(a,b,.075*k,.055*k,c['top'],bone='armU.'+s))
        a,b=g('armL.'+s);P.append(limb(a,b,.056*k,.042*k,c.get('sleeve',c['skin']),bone='armL.'+s))
        a,b=g('hand.'+s);P.append(ell((.036*k,.055*k,.075*k),c.get('glove',c['skin']),bone='hand.'+s).tr((a+b)/2))
        a,b=g('legU.'+s);P.append(limb(a,b,.092*k,.066*k,c['pants'],bone='legU.'+s))
        a,b=g('legL.'+s);P.append(limb(a,b,.068*k,.05*k,c.get('boots',c['pants']),bone='legL.'+s))
        a,b=g('foot.'+s);P.append(ell((.055*k,.125*k,.055*k),c.get('boots',c['pants']),bone='foot.'+s).tr((a+b)/2+[0,.0,0.02]))
    return P
def hum_anims(R,style='man',kh=1.):
    z=style=='zombie';br=style=='brute'
    base={'armU.L':(0,-6,0),'armU.R':(0,6,0),'armL.L':(-14,0,0),'armL.R':(-14,0,0)}
    if z: base={'spine':(12,0,0),'chest':(12,0,4),'head':(-8,0,12),'armU.L':(-24,-6,0),'armU.R':(-38,8,0),'armL.L':(-34,0,0),'armL.R':(-22,0,0),'legU.L':(-6,0,0),'legL.L':(10,0,0)}
    if br: base={'spine':(8,0,0),'chest':(8,0,0),'head':(-12,0,0),'armU.L':(-8,-14,0),'armU.R':(-8,14,0),'armL.L':(-24,0,0),'armL.R':(-24,0,0)}
    R.anim('idle',2.6,lambda t:add(base,{'chest':(1.6*S(t),0,0),'head':(-1.2*S(t,.1),0,3*S(t,.3)*(3 if z else 1)),'hips':(0,0,0,0,0,-.008*kh*(1+S(t))),'armU.L':(1.5*S(t,.2),0,0),'armU.R':(1.5*S(t,.25),0,0)}))
    def gait(amp,knee,armk,bob,lean,tw):
        def f(t):
            p=dict(base) if (z or br) else {}
            q={'hips':(0,0,tw*S(t),0,0,bob*kh*(abs(math.cos(2*math.pi*t))-.8)),'spine':(lean*.6,0,0),'chest':(lean*.5,0,-tw*1.7*S(t)),'head':(-lean*.8,0,tw*.8*S(t))}
            for s,ph in(('L',0),('R',.5)):
                a=S(t,ph);q['legU.'+s]=(-amp*a-lean*.35,0,0);q['legL.'+s]=(knee*max(0,S(t,ph+.22+.0))+6,0,0);q['foot.'+s]=(-10*S(t,ph+.1),0,0)
                sg=-6 if s=='L' else 6;q['armU.'+s]=(amp*armk*a,sg,0);q['armL.'+s]=(-16-armk*lean*3.5-armk*12*max(0,-a),0,0)
            if z or br:
                for s in'LR': q['armU.'+s]=tuple(np.array(q['armU.'+s])*(.35 if z else .7));q['armL.'+s]=(0,0,0)
            return add(p,q)
        return f
    if z: R.anim('walk',1.5,gait(17,22,.5,.02,2,5));R.anim('run',.8,gait(32,50,.6,.05,14,8))
    elif br: R.anim('walk',1.35,gait(22,28,.8,.04,3,8));R.anim('run',.85,gait(36,52,1.,.08,12,10))
    else: R.anim('walk',1.,gait(26,38,.8,.03,3,5));R.anim('run',.64,gait(44,78,.95,.06,13,8));R.anim('sneak',1.2,lambda t:add(gait(20,30,.4,.02,22,4)(t),{'hips':(0,0,0,0,0,-.13*kh),'legU.L':(-28,0,0),'legU.R':(-28,0,0),'legL.L':(48,0,0),'legL.R':(48,0,0),'foot.L':(-18,0,0),'foot.R':(-18,0,0)}))
    def K(name,L,ks): R.anim(name,L,lambda t:lerpk(t,[(a,add(base,p)) for a,p in ks]))
    st={'legU.L':(-24,0,0),'legL.L':(22,0,0),'legU.R':(16,0,0),'legL.R':(12,0,0)}
    K('attack1',.62,[(0,{}),(.3,{'chest':(-4,0,-38),'spine':(0,0,-16),'head':(0,0,42),'armU.R':(-62,58,0),'armL.R':(-62,0,0),'armU.L':(-30,-20,0),'legU.R':(12,0,0)}),(.48,{**st,'chest':(14,0,42),'spine':(8,0,18),'head':(-8,0,-46),'armU.R':(-82,-10,40),'armL.R':(-8,0,0),'armU.L':(24,-20,0)}),(.62,{**st,'chest':(16,0,56),'spine':(8,0,22),'head':(-8,0,-54),'armU.R':(-58,-34,58),'armL.R':(-18,0,0),'armU.L':(28,-20,0)}),(1,{})])
    K('attack2',.62,[(0,{}),(.3,{'chest':(4,0,46),'spine':(0,0,14),'head':(0,0,-46),'armU.R':(-66,-40,50),'armL.R':(-70,0,0)}),(.5,{**st,'chest':(12,0,-26),'spine':(6,0,-12),'head':(-6,0,30),'armU.R':(-78,34,-14),'armL.R':(-6,0,0),'armU.L':(-20,-30,0)}),(.66,{**st,'chest':(12,0,-40),'spine':(6,0,-16),'head':(-6,0,40),'armU.R':(-54,58,-20),'armL.R':(-12,0,0)}),(1,{})])
    K('chop',.8,[(0,{}),(.38,{'chest':(-20,0,-14),'spine':(-10,0,0),'head':(14,0,8),'armU.R':(-172,14,0),'armL.R':(-52,0,0),'armU.L':(-140,-10,0),'armL.L':(-60,0,0)}),(.54,{**st,'chest':(34,0,8),'spine':(22,0,0),'head':(-20,0,0),'armU.R':(-58,-6,0),'armL.R':(-10,0,0),'armU.L':(-60,10,0),'armL.L':(-14,0,0),'hips':(0,0,0,0,0,-.08*kh)}),(.7,{**st,'chest':(32,0,8),'spine':(20,0,0),'head':(-20,0,0),'armU.R':(-46,-6,0),'armL.R':(-14,0,0),'armU.L':(-48,10,0),'armL.L':(-18,0,0),'hips':(0,0,0,0,0,-.08*kh)}),(1,{})])
    K('stab',.6,[(0,{}),(.34,{'chest':(0,0,-34),'spine':(0,0,-14),'head':(0,0,40),'armU.R':(28,18,0),'armL.R':(-104,0,0),'armU.L':(-50,0,0)}),(.52,{**st,'chest':(12,0,34),'spine':(8,0,12),'head':(-8,0,-38),'armU.R':(-88,-8,0),'armL.R':(-4,0,0),'armU.L':(20,-16,0)}),(.68,{**st,'chest':(12,0,34),'spine':(8,0,12),'head':(-8,0,-38),'armU.R':(-86,-8,0),'armL.R':(-6,0,0)}),(1,{})])
    K('hurt',.36,[(0,{}),(.3,{'chest':(-18,0,14),'spine':(-10,0,0),'head':(-16,0,-12),'armU.L':(-30,-28,0),'armU.R':(-24,26,0),'hips':(0,0,0,0,.05,-.04*kh)}),(1,{})])
    K('death',1.1,[(0,{}),(.3,{'chest':(-14,0,18),'head':(-18,0,0),'legU.L':(-30,0,0),'legL.L':(60,0,0),'legU.R':(-10,0,0),'legL.R':(50,0,0),'hips':(-10,0,0,0,.05,-.28*kh)}),(.68,{'hips':(-84,0,8,0,.1,-.80*kh),'chest':(-6,0,8),'head':(6,0,20),'armU.L':(-20,-64,0),'armU.R':(-10,58,0),'legU.L':(-16,-8,0),'legL.L':(30,0,0),'legU.R':(4,8,0)}),(1,{'hips':(-88,0,8,0,.1,-.82*kh),'chest':(-3,0,8),'head':(2,0,26),'armU.L':(-10,-72,0),'armU.R':(-4,66,0),'legU.L':(-10,-8,0),'legL.L':(18,0,0),'legU.R':(4,8,0)})])
    if style=='man':
        K('block',.3,[(0,{}),(1,{'chest':(8,0,-22),'head':(0,0,22),'armU.L':(-78,24,0),'armL.L':(-76,0,24),'armU.R':(-20,20,0),'armL.R':(-60,0,0),'legU.L':(-22,0,0),'legL.L':(28,0,0),'hips':(0,0,0,0,0,-.05*kh)})])
        K('bow',.7,[(0,{}),(.35,{'chest':(0,0,-60),'head':(0,0,60),'armU.L':(-86,0,56),'armL.L':(-4,0,0),'armU.R':(-80,20,60),'armL.R':(-60,0,0)}),(1,{'chest':(-2,0,-66),'head':(0,0,64),'armU.L':(-88,0,62),'armL.L':(-2,0,0),'armU.R':(-86,60,30),'armL.R':(-128,0,0)})])
        R.anim('roll',.55,lambda t:{'hips':(360*t if t<1 else 360,0,0,0,0,-.45*kh*math.sin(math.pi*min(1,t*1.05))),'spine':(48*math.sin(math.pi*t),0,0),'chest':(40*math.sin(math.pi*t),0,0),'head':(40*math.sin(math.pi*t),0,0),'legU.L':(-112*math.sin(math.pi*t),0,0),'legU.R':(-104*math.sin(math.pi*t),0,0),'legL.L':(118*math.sin(math.pi*t),0,0),'legL.R':(112*math.sin(math.pi*t),0,0),'armU.L':(-80*math.sin(math.pi*t),0,0),'armU.R':(-80*math.sin(math.pi*t),0,0),'armL.L':(-80*math.sin(math.pi*t),0,0),'armL.R':(-80*math.sin(math.pi*t),0,0)},keys=[i/14 for i in range(15)])
        crouch={'hips':(6,0,0,0,.02,-.42*kh),'spine':(22,0,0),'chest':(18,0,0),'head':(-14,0,0),'legU.L':(-98,0,0),'legL.L':(108,0,0),'foot.L':(-14,0,0),'legU.R':(-22,0,0),'legL.R':(112,0,0),'foot.R':(36,0,0)}
        R.anim('gather',.8,lambda t:lerpk(t,[(0,base),(.4,add(crouch,{'armU.L':(-54,10,0),'armU.R':(-66,-8,0),'armL.L':(-24,0,0),'armL.R':(-20,0,0)})),(.65,add(crouch,{'armU.L':(-62,10,0),'armU.R':(-54,-8,0),'armL.L':(-14,0,0),'armL.R':(-34,0,0)})),(1,base)]))
        sit={'hips':(-6,0,0,0,.05,-.80*kh),'spine':(12,0,0),'chest':(10,0,0),'legU.L':(-104,-14,0),'legU.R':(-98,14,0),'legL.L':(66,0,0),'legL.R':(58,0,0),'armU.L':(-50,10,0),'armU.R':(-50,-10,0),'armL.L':(-30,0,0),'armL.R':(-30,0,0)}
        R.anim('sit',3.,lambda t:add(sit,{'chest':(1.5*S(t),0,0),'head':(-6+2*S(t,.2),0,4*S(t))}))
        K('eat',.9,[(0,{}),(.3,{'armU.R':(-58,-14,0),'armL.R':(-112,0,0),'head':(10,0,0)}),(.5,{'armU.R':(-52,-14,0),'armL.R':(-104,0,0),'head':(4,0,0)}),(.7,{'armU.R':(-58,-14,0),'armL.R':(-112,0,0),'head':(10,0,0)}),(1,{})])
        K('jump',.5,[(0,{}),(.3,{'legU.L':(-52,0,0),'legL.L':(70,0,0),'legU.R':(-18,0,0),'legL.R':(56,0,0),'armU.L':(-40,-30,0),'armU.R':(-40,30,0)}),(1,{'legU.L':(-30,0,0),'legL.L':(36,0,0)})])
    else:
        K('slam',1.3,[(0,{}),(.42,{'chest':(-26,0,0),'spine':(-14,0,0),'head':(20,0,0),'armU.R':(-172,10,0),'armU.L':(-172,-10,0),'armL.R':(-30,0,0),'armL.L':(-30,0,0)}),(.54,{'chest':(42,0,0),'spine':(30,0,0),'head':(-34,0,0),'armU.R':(-66,0,0),'armU.L':(-66,0,0),'legU.L':(-34,0,0),'legL.L':(44,0,0),'legU.R':(-10,0,0),'legL.R':(40,0,0),'hips':(0,0,0,0,0,-.16*kh)}),(.74,{'chest':(40,0,0),'spine':(30,0,0),'head':(-34,0,0),'armU.R':(-62,0,0),'armU.L':(-62,0,0),'legU.L':(-34,0,0),'legL.L':(44,0,0),'legU.R':(-10,0,0),'legL.R':(40,0,0),'hips':(0,0,0,0,0,-.16*kh)}),(1,{})])
        K('cast',1.2,[(0,{}),(.45,{'chest':(-16,0,0),'head':(-22,0,0),'armU.R':(-70,70,0),'armU.L':(-70,-70,0),'armL.R':(-40,0,0),'armL.L':(-40,0,0)}),(.62,{'chest':(16,0,0),'head':(4,0,0),'armU.R':(-92,-6,0),'armU.L':(-92,6,0),'armL.R':(-4,0,0),'armL.L':(-4,0,0)}),(.8,{'chest':(14,0,0),'armU.R':(-90,-6,0),'armU.L':(-90,6,0)}),(1,{})])
def eyes(B,k,c,dx=.045,y=-.135,z=.03,r=.018,bone='head'):
    a,b=np.array(B[bone][1]),np.array(B[bone][2]);m=(a+b)/2;return [ell(r*k,c,6,4,bone=bone,glow=True).tr(m+[x*dx*k,y*k,z*k]) for x in(-1,1)]
def at(B,n,off=(0,0,0),t=.5):
    a,b=np.array(B[n][1]),np.array(B[n][2]);return a+(b-a)*t+np.array(off)
def player():
    reset();B=hum_bones();R=Rig(B);c=dict(skin='#d9a787',top='#cfc8b4',pants='#5a4a3a',boots='#3d2c20',sleeve='#cfc8b4')
    H=at(B,'head',(0,-.015,.02))
    body=[fuse(hum_body(B,1.8,c),.026,.5,3)]
    body+=[ell((.012,.012,.016),'#1c1a1a',6,4,bone='head').tr(H+[x*.045,-.122,.02]) for x in(-1,1)]
    body+=[ell((.02,.03,.026),'#cf9a7b',6,4,bone='head').tr(H+[0,-.135,-.02])]
    body+=[lathe([(.172,-.03),(.178,0),(.172,.03)],12,'#3d2c20',bone='hips').tr(at(B,'hips',(0,0,.03)),sc=(1,.78,1)),box((.05,.03,.05),'#b98a3a',.008,bone='hips').tr(at(B,'hips',(0,-.14,.03)))]
    R.skin(body,'body')
    # волосы и борода
    hair=[ell((.125,.138,.12),'#5b3b22',10,7,bone='head').tr(H+[0,.022,.055]).noise(.02,9),ell((.085,.05,.09),'#5b3b22',8,6,bone='head').tr(H+[0,-.095,-.1]).noise(.015,12)]
    R.skin(hair,'hair')
    # туника-накидка (красится в цвет игрока)
    tun=[lathe([(.25,-.36),(.215,-.2),(.185,-.02),(.19,.06)],12,'#ffffff',cap=False,bone='hips',jit=.03).tr(at(B,'hips'),sc=(1,.8,1)),lathe([(.205,-.02),(.225,.1),(.232,.2),(.17,.3),(.09,.345)],12,'#ffffff',cap=False,bone='chest',jit=.03).tr(at(B,'spine',(0,0,-.02)),sc=(1,.76,1))]
    R.skin(tun,'tunic')
    def pauld(col,r,edge):
        o=[]
        for s,x in(('L',1),('R',-1)): o+=[ell((r,r*.95,r*.72),col,9,5,bone='armU.'+s).tr(at(B,'armU.'+s,(x*.015,0,.01),0)),limb(at(B,'armL.'+s,t=.15),at(B,'armL.'+s,t=.85),.066,.056,col,bone='armL.'+s),limb(at(B,'legL.'+s,t=.12),at(B,'legL.'+s,t=.8),.082,.066,col,bone='legL.'+s)]
        return o
    # 1 — шкуры
    fur=[lathe([(.2,-.05),(.255,.06),(.25,.12),(.15,.16)],11,'#7b5a3c',cap=False,bone='chest').tr(at(B,'chest',(0,0,.03),.6),sc=(1,.85,1)).noise(.03,11),lathe([(.215,-.15),(.205,.0),(.2,.18)],11,'#6d4a2f',cap=False,bone='spine').tr(at(B,'spine'),sc=(1,.78,1))]+pauld('#6d4a2f',.1,'#')
    fur+=[lathe([(.158,-.1),(.165,.0),(.13,.1),(.05,.15)],10,'#7b5a3c',cap=False,bone='head').tr(H+[0,.03,.04]).noise(.02,10)]
    R.skin(fur,'armor1')
    br=[lathe([(.19,-.16),(.225,.02),(.24,.16),(.19,.25),(.11,.29)],12,'#a9743a',cap=False,bone='chest').tr(at(B,'spine',(0,0,.04)),sc=(1,.8,1)),lathe([(.24,-.24),(.2,-.02)],12,'#5d3d28',cap=False,bone='hips').tr(at(B,'hips'),sc=(1,.82,1))]+pauld('#b5803f',.115,'')
    br+=[lathe([(.15,-.03),(.152,.05),(.115,.13),(.03,.18)],10,'#b5803f',cap=False,bone='head').tr(H+[0,.01,.02]),box((.03,.02,.13),'#8a5b2a',.005,bone='head').tr(H+[0,-.15,.01])]
    br+=[cone(.03,.16,'#d8cfb8',6,bone='head').tr(H+[x*.14,.01,.08],(0,x*50,0)) for x in(-1,1)]
    R.skin(br,'armor2')
    ir=[lathe([(.2,-.16),(.235,.02),(.252,.16),(.2,.26),(.12,.3)],12,'#6f7881',cap=False,bone='chest').tr(at(B,'spine',(0,0,.04)),sc=(1,.82,1)),lathe([(.27,-.34),(.225,-.16),(.205,-.02)],12,'#4c545c',cap=False,bone='hips').tr(at(B,'hips'),sc=(1,.84,1)),lathe([(.25,-.02),(.265,.05),(.17,.1)],11,'#3b342c',cap=False,bone='chest').tr(at(B,'chest',(0,.02,.05),.6),sc=(1,.88,1)).noise(.03,12)]+pauld('#7f8993',.125,'')
    ir+=[lathe([(.155,-.1),(.16,.04),(.12,.14),(.02,.2)],10,'#7f8993',cap=False,bone='head').tr(H+[0,.015,.02]),box((.2,.03,.03),'#4c545c',.006,bone='head').tr(H+[0,-.145,.035])]
    R.skin(ir,'armor3')
    su=[lathe([(.2,-.18),(.235,.02),(.25,.17),(.2,.26),(.13,.3)],12,'#c9ced1',cap=False,bone='chest').tr(at(B,'spine',(0,0,.04)),sc=(1,.84,1)),lathe([(.25,-.26),(.215,-.02)],12,'#3a4a52',cap=False,bone='hips').tr(at(B,'hips'),sc=(1,.84,1)),box((.24,.13,.32),'#3a4a52',.03,bone='chest').tr(at(B,'chest',(0,.2,-.02))),box((.05,.02,.2),'#7ff5e6',.005,bone='chest',glow=True).tr(at(B,'chest',(0,.27,-.02)))]+pauld('#3a4a52',.12,'')
    su+=[ell((.165,.17,.18),'#c9ced1',11,8,bone='head').tr(H+[0,.01,.03]),ell((.12,.06,.075),'#7ff5e6',9,6,bone='head',glow=True).tr(H+[0,-.135,.02])]
    R.skin(su,'armor4')
    hum_anims(R,'man');export('player',True)
def husk():  # Тихий
    reset();B=hum_bones(1.85,.86,1.15,1.,.06);R=Rig(B);c=dict(skin='#b9bdb9',top='#8d918c',pants='#6b6e6b',sleeve='#a9ada9')
    P=[fuse(hum_body(B,1.85,c,.86,.86),.028,.45,3)];H=at(B,'head')
    P+=[ell((.055,.03,.085),'#0c0c10',9,6,bone='head').tr(H+[0,-.115,-.035])]
    P+=[lathe([(.22,-.42),(.17,-.15),(.16,.02)],9,'#77796f',cap=False,bone='hips').tr(at(B,'hips'),sc=(1,.8,1)).noise(.05,7)]
    P+=[tube([at(B,'chest',(x*.12,-.1,.12)),at(B,'chest',(x*.05,-.17,-.02)),at(B,'spine',(x*.02,-.17,-.12))],[.012,.012,.01],'#5b5d55',5,bone='chest') for x in(-1,1)]
    R.skin(P,'body');hum_anims(R,'zombie');export('husk',True)
def wood():  # лесной страж
    reset();B=hum_bones(2.15,1.15,1.2,.95,.08);R=Rig(B);c=dict(skin='#5d4a35',top='#4d3d2b',pants='#463726')
    P=[fuse(hum_body(B,2.15,c,1.15,1.0),.04,.4,2).noise(.035,6)];H=at(B,'head')
    for i in range(9):
        a=i/9*6.28;P.append(tube([H+[.06*math.cos(a),.05*math.sin(a),.1],H+[.17*math.cos(a),.15*math.sin(a),.28],H+[.22*math.cos(a+.4),.2*math.sin(a+.4),.45+.1*(i%3)]],[.03,.02,.005],'#4a3a28',5,bone='head'))
    P+=[leaves(at(B,'chest',(0,.1,.14)),(.3,.2,.13),60,.12,'#33501f','#6f8f35',3)]
    P[-1].bone='chest'
    P+=[leaves(at(B,'armU.'+s,(0,0,0),0),(.13,.13,.1),26,.1,'#33501f','#7a9a3b',4+i) for i,s in enumerate('LR')]
    P[-1].bone='armU.R';P[-2].bone='armU.L'
    for s in'LR':
        for j in(-1,0,1):P.append(tube([at(B,'hand.'+s,(j*.03,0,0),.6),at(B,'hand.'+s,(j*.05,-.03,-.12),1)],[.018,.004],'#3d2f20',5,bone='hand.'+s))
    P+=eyes(B,1.2,'#ffb347',.05,-.14,.02,.022);R.skin(P,'body');hum_anims(R,'brute',1.2);export('wood',True)
def drowned():
    reset();B=hum_bones(1.8,1.05,1.1,.95,.1);R=Rig(B);c=dict(skin='#5f7d6c',top='#4c6458',pants='#3e4a3c',sleeve='#5f7d6c')
    P=[fuse(hum_body(B,1.8,c,1.05,1.05),.032,.45,3).noise(.012,8)];H=at(B,'head')
    P+=[tube([H+[.09*math.cos(a),.07*math.sin(a)+.03,.1],H+[.15*math.cos(a),.14*math.sin(a)+.03,-.05],H+[.15*math.cos(a),.15*math.sin(a)+.03,-.32]],[.025,.02,.006],'#2f3f28',5,bone='head') for a in np.linspace(-.3,3.4,8)]
    P+=[lathe([(.25,-.4),(.2,-.1),(.18,.04)],9,'#3b4230',cap=False,bone='hips').tr(at(B,'hips'),sc=(1,.8,1)).noise(.05,6)]
    P+=eyes(B,1,'#b6ff7a');R.skin(P,'body');hum_anims(R,'zombie');export('drowned',True)
def hazmat():
    reset();B=hum_bones(1.85,1.1);R=Rig(B);c=dict(skin='#c28a2c',top='#c9922f',pants='#b5822a',boots='#2a2a2c',glove='#2a2a2c',sleeve='#c9922f')
    P=[fuse(hum_body(B,1.85,c,1.1,1.12),.032,.45,3)];H=at(B,'head')
    P+=[ell((.155,.16,.18),'#c9922f',11,8,bone='head').tr(H+[0,.01,.02]),ell((.11,.06,.085),'#15181c',10,6,bone='head').tr(H+[0,-.125,.03]),box((.28,.16,.4),'#3f4448',.03,bone='chest').tr(at(B,'chest',(0,.21,-.02))),cyl(.05,.4,8,'#6d7478',bone='chest').tr(at(B,'chest',(.09,.32,-.2))),cyl(.05,.4,8,'#6d7478',bone='chest').tr(at(B,'chest',(-.09,.32,-.2))),ell((.035,.05,.035),'#6d7478',8,5,bone='head').tr(H+[0,-.17,-.09])]
    # из шлема растут кристаллы
    P+=[cone(.035,.28+.1*i,'#6ff0e0',5,bone='head',glow=True,smooth=False).tr(H+[.05*i-.04,.04,.12],(10-20*i,25*i-20,0)) for i in range(3)]
    P+=[cone(.03,.2,'#6ff0e0',5,bone='armU.L',glow=True,smooth=False).tr(at(B,'armU.L',(0,0,0),0),(0,30,0))]
    R.skin(P,'body');hum_anims(R,'zombie');export('hazmat',True)
def brute(name,fur,skin,eye,h=2.7,horn=True):
    reset();B=hum_bones(h,1.45,1.25,.82,.22);R=Rig(B);c=dict(skin=skin,top=fur,pants=fur,sleeve=fur);k=h/1.8
    P=[fuse(hum_body(B,h,c,1.4,1.15),.055,.4,2).noise(.05,5)];H=at(B,'head')
    for i in range(46):
        a=rng.uniform(0,6.28);z=rng.uniform(-.25,.22)*k;p=at(B,'chest',(math.cos(a)*.27*k,math.sin(a)*.19*k,z));d=np.array([math.cos(a),math.sin(a),-.9])*.13*k;P.append(tube([p,p+d*.6+[0,0,.02],p+d],[.045*k,.03*k,.004],fur,4,bone='chest'))
    if horn:P+=[tube([H+[x*.1*k,0,.07*k],H+[x*.24*k,-.02,.1*k],H+[x*.3*k,-.12*k,.26*k]],[.045*k,.035*k,.006],'#d9d2c0',6,bone='head') for x in(-1,1)]
    P+=[box((.13*k,.05*k,.05*k),skin,.01,bone='head').tr(H+[0,-.15*k,-.06*k])]+[cone(.014*k,.06*k,'#eee6d0',5,bone='head').tr(H+[x*.045*k,-.17*k,-.05*k]) for x in(-1,1)]
    P+=eyes(B,k*1.1,eye,.05,-.125,.03,.02);R.skin(P,'body');hum_anims(R,'brute',h/1.8);export(name,True)
def echo():
    reset();B=hum_bones(1.8);R=Rig(B);c=dict(skin='#15171f',top='#0e1018',pants='#0b0c12')
    P=[fuse(hum_body(B,1.8,c),.028,.45,3)];H=at(B,'head')
    P+=[lathe([(.25,-.36),(.2,-.1),(.185,.05)],10,'#12141d',cap=False,bone='hips').tr(at(B,'hips'),sc=(1,.8,1)),lathe([(.16,-.1),(.165,0),(.13,.1),(.04,.16)],10,'#12141d',cap=False,bone='head').tr(H+[0,.025,.03])]
    for i in range(7):
        p=[(0,-.14,.05),(.08,-.13,-.02),(-.07,-.13,.08),(.16,0,.1),(-.17,0,.02),(.03,-.13,-.1),(-.1,.12,.05)][i];P.append(box((.012,.012,.13),'#9fd8ff',0,bone='chest',glow=True).tr(at(B,'chest',p),(0,rng.uniform(-60,60),0)))
    P+=eyes(B,1,'#cfeaff');R.skin(P,'body');hum_anims(R,'man');export('echo',True)
# ---------- четвероногие ----------
def quad(name,L=1.1,H=.62,leg=.05,body=(.17,.2),head=(.1,.17,.11),neck=.25,neckup=.25,c1='#7a5a3e',c2='#a98a66',eye='#1a1512',extra=None,glow=False,tail=.35,vox=.03,rat=.45,nz=.0,spread=1.):
    reset();bz=H;hy=-L*.5;ry=L*.5;w=body[0]*.62*spread
    B={'root':(None,(0,0,0),(0,0,.2)),'body':('root',(0,ry*.6,bz),(0,0,bz)),'chest':('body',(0,0,bz),(0,hy*.8,bz+.02)),'neck':('chest',(0,hy*.85,bz+.06),(0,hy-neck*.75,bz+neckup)),'head':('neck',(0,hy-neck*.75,bz+neckup),(0,hy-neck*.75-head[1]*1.7,bz+neckup-.05)),'tail':('body',(0,ry*.95,bz+.05),(0,ry*.95+tail,bz-.05))}
    for n,x,y,p in(('fL',1,hy*.75,'chest'),('fR',-1,hy*.75,'chest'),('bL',1,ry*.8,'body'),('bR',-1,ry*.8,'body')):
        B[n+'U']=(p,(x*w,y,bz-.02),(x*w*1.05,y+(.03 if n[0]=='f' else -.05)*H*2,bz*.5));B[n+'L']=(n+'U',B[n+'U'][2],(x*w*1.05,y,.03))
    R=Rig(B);g=lambda n,t=.5,o=(0,0,0):np.array(B[n][1])*(1-t)+np.array(B[n][2])*t+np.array(o)
    P=[ell((body[0],L*.3,body[1]*.95),c1,14,9,bone='body').tr((0,ry*.45,bz)),ell((body[0]*1.08,L*.32,body[1]*1.1),c1,14,9,bone='chest').tr((0,hy*.45,bz+.01)),limb(g('neck',0),g('neck',1),body[0]*.68,head[0]*.85,c1,bone='neck'),ell(head,c1,11,8,bone='head').tr(g('head',.35)),ell((head[0]*.55,head[1]*.62,head[2]*.55),c2,9,7,bone='head').tr(g('head',.95,(0,0,-head[2]*.25))),limb(g('tail',0),g('tail',1),leg*.8,leg*.3,c1,bone='tail')]
    for p in P[:2]: p.grad(c2,bz-body[1]*.3,bz-body[1]*1.1)
    for n in('fL','fR','bL','bR'):
        P+=[limb(g(n+'U',0),g(n+'U',1),leg*(1.9 if n[0]=='b' else 1.6),leg*1.05,c1,bone=n+'U'),limb(g(n+'L',0),g(n+'L',.97),leg,leg*.75,c2 if not extra or 'sock' not in extra else extra['sock'],bone=n+'L'),ell((leg*1.05,leg*1.4,leg*.7),'#2a221c',8,5,bone=n+'L').tr(g(n+'L',1,(0,-leg*.4,leg*.3)))]
    M=[fuse(P,vox,rat,3)]
    if nz:M[0].noise(nz,7)
    M+=[ell(head[0]*.16,eye,6,4,bone='head',glow=glow).tr(g('head',.45,(x*head[0]*.78,-.01,head[2]*.38))) for x in(-1,1)]
    M+=[ell((head[0]*.28,head[0]*.2,head[0]*.2),'#1a1512',7,5,bone='head').tr(g('head',1.0,(0,-head[1]*.6,-head[2]*.1)))]
    if extra and 'fn' in extra:M+=extra['fn'](B,g)
    R.skin(M,'body');quad_anims(R,H,L);export(name,True)
def quad_anims(R,H,L):
    legs=('fL','fR','bL','bR')
    R.anim('idle',2.8,lambda t:{'chest':(1.2*S(t),0,0),'neck':(3*S(t,.1),0,5*S(t,.4)),'head':(2*S(t,.3),0,3*S(t,.6)),'tail':(0,0,14*S(2*t))})
    R.anim('graze',3.2,lambda t:{'neck':(52+3*S(2*t),0,3*S(t)),'head':(14+6*S(3*t),0,0),'tail':(0,0,16*S(2*t))})
    def g(ph,amp,kn,bob,pitch):
        def f(t):
            q={'body':(pitch*S(t),0,0,0,0,bob*H*S(2*t if bob<.08 else t)),'neck':(-pitch*S(t,.1),0,0),'head':(-pitch*.5*S(t),0,0),'tail':(-10,0,8*S(t))}
            for n,p in zip(legs,ph):q[n+'U']=(-amp*S(t,p),0,0);q[n+'L']=(kn*max(0,S(t,p+.25))*(1 if n[0]=='f' else -1)*(-1 if n[0]=='f' else -1),0,0)
            return q
        return f
    R.anim('walk',1.,g((0,.5,.75,.25),24,34,.03,1));R.anim('run',.5,g((0,.1,.5,.6),46,56,.12,7))
    def K(n,L_,ks):R.anim(n,L_,lambda t:lerpk(t,ks))
    K('attack1',.7,[(0,{}),(.35,{'body':(-6,0,0,0,.14*L,-.08*H),'neck':(-24,0,0),'head':(-10,0,0),'fLU':(20,0,0),'fRU':(20,0,0)}),(.52,{'body':(4,0,0,0,-.3*L,.05*H),'neck':(26,0,0),'head':(14,0,0),'fLU':(-34,0,0),'fRU':(-26,0,0),'bLU':(26,0,0),'bRU':(26,0,0)}),(.7,{'body':(4,0,0,0,-.24*L,0),'neck':(20,0,10),'head':(10,0,14)}),(1,{})])
    K('slam',1.3,[(0,{}),(.42,{'body':(-34,0,0,0,.05,.22*H),'neck':(-14,0,0),'fLU':(-60,0,0),'fRU':(-50,0,0),'fLL':(70,0,0),'fRL':(70,0,0),'bLU':(30,0,0),'bRU':(30,0,0)}),(.55,{'body':(8,0,0,0,-.1,-.1*H),'neck':(24,0,0),'fLU':(-14,0,0),'fRU':(-14,0,0)}),(.72,{'body':(8,0,0,0,-.1,-.1*H),'neck':(22,0,0)}),(1,{})])
    K('cast',1.2,[(0,{}),(.45,{'neck':(-40,0,0),'head':(-26,0,0),'body':(-6,0,0)}),(.8,{'neck':(-36,0,6),'head':(-30,0,-6),'body':(-6,0,0)}),(1,{})])
    K('hurt',.36,[(0,{}),(.3,{'body':(0,0,8,0,.08,-.04),'neck':(-16,0,14),'head':(0,0,12)}),(1,{})])
    K('death',1.,[(0,{}),(.35,{'body':(0,18,0,0,0,-.2*H),'neck':(-20,0,0),'fLU':(-30,0,0),'bRU':(-20,0,0)}),(.8,{'body':(0,86,0,0,0,-.72*H),'neck':(16,0,10),'fLU':(-20,0,0),'fRU':(-6,0,0),'bLU':(16,0,0)}),(1,{'body':(0,88,0,0,0,-.72*H),'neck':(22,0,10),'fLU':(-14,0,0),'bLU':(10,0,0)})])
def antlers(sc=1.,c='#d6c7a4',bells=False,glow=False):
    def f(B,g):
        o=[];H=g('head',.15)
        for x in(-1,1):
            m=[H+np.array(q)*sc for q in([x*.05,0,.08],[x*.16,.08,.24],[x*.3,.1,.44],[x*.3,.02,.68])];o.append(tube(m,[.03*sc,.024*sc,.018*sc,.005],c,6,bone='head'))
            for (a,d) in((1,(x*.02,-.18,.12)),(2,(x*.16,-.04,.14)),(2,(x*.05,.16,.12))):
                o.append(tube([m[a],m[a]+np.array(d)*sc*.6+[0,0,.02],m[a]+np.array(d)*sc],[.019*sc,.014*sc,.004],c,5,bone='head'))
                if bells:
                    e=m[a]+np.array(d)*sc*.9;o+=[lathe([(.0,0),(.03*sc,-.01*sc),(.045*sc,-.07*sc),(.065*sc,-.11*sc)],8,'#b5803f',cap=False,bone='head').tr(e-[0,0,.03*sc])]
        return o
    return f
def ears(c,s=1.,z=.1,up=.12):
    return lambda B,g:[cone(.035*s,up*s,c,5,bone='head').tr(g('head',.05,(x*.06*s,0,z*s*.7)),(12,x*18,0)) for x in(-1,1)]
def boar_x(B,g):
    o=[cone(.018,.11,'#eee3c8',5,bone='head').tr(g('head',1,(x*.05,-.03,-.03)),(-28,x*24,0)) for x in(-1,1)]+ears('#4a3527',1,.12,.1)(B,g)
    for i in range(11):
        y=-.42+i*.075;o.append(cone(.028,.15-.006*abs(i-4),'#2e2018',4,bone='chest' if y<0 else 'body').tr((rng.uniform(-.02,.02),y,.70),(-28,0,0)))
    return o
def bear_x(B,g): return [ell((.045,.025,.045),'#3a281b',7,5,bone='head').tr(g('head',.05,(x*.11,0,.12))) for x in(-1,1)]
def crystals(c,n=14,s=1.,zz=.2):
    def f(B,g):
        o=[]
        for i in range(n):
            y=rng.uniform(-.5,.45);b='chest' if y<0 else 'body';o.append(cone(.04*s,rng.uniform(.15,.4)*s,c,5,bone=b,glow=True,smooth=False).tr(g(b,.5,(rng.uniform(-.1,.1)*s,y*.5,zz)),(rng.uniform(-35,35),rng.uniform(-35,35),0)))
        return o
    return f
def toad_x(B,g):
    o=[ell((.05,.05,.05),'#c9e06a',8,6,bone='head').tr(g('head',.1,(x*.12,-.02,.13))) for x in(-1,1)]
    for i in range(18): o.append(ell(rng.uniform(.018,.045),'#8a9a4a',6,4,bone='body').tr(g('body',rng.uniform(0,1),(rng.uniform(-.2,.2),0,.24-rng.uniform(0,.05)))))
    return o
def boss1_x(B,g):
    o=antlers(2.9,'#cdbf9f',True)(B,g)
    for i,(b,y) in enumerate((('chest',-.35),('chest',-.1),('body',.1),('body',.35))):
        l=leaves(g(b,.5,(0,y,.52)),(.4,.3,.14),46,.17,'#36531f','#88a545',20+i);l.bone=b;o.append(l)
    for i in range(16): o.append(tube([g('chest',.5,(rng.uniform(-.4,.4),rng.uniform(-.4,.3),-.25)),g('chest',.5,(rng.uniform(-.42,.42),rng.uniform(-.4,.3),-.75))],[.03,.004],'#5b6b35',4,bone='chest'))
    return o
# ---------- паук / машина ----------
def spider(name,k=1.,c1='#4a4f55',c2='#2c3034',eye='#ff5a3c',machine=True,boss=False):
    reset();h=.55*k;B={'root':(None,(0,0,0),(0,0,.2)),'body':('root',(0,.1*k,h),(0,-.3*k,h)),'head':('body',(0,-.3*k,h),(0,-.6*k,h-.03))}
    ang=[-55,-20,20,55]
    for i in range(8):
        x=1 if i<4 else -1;a=math.radians(ang[i%4]);d=np.array([x*math.cos(a),math.sin(a),0]);n='leg%d'%i
        p0=np.array([0,0,h])+d*.2*k;p1=p0+d*.42*k+[0,0,.36*k];p2=p1+d*.42*k;p2[2]=0
        B[n+'U']=('body',tuple(p0),tuple(p1));B[n+'L']=(n+'U',tuple(p1),tuple(p2))
    R=Rig(B);P=[]
    if machine:
        P+=[box((.52*k,.62*k,.26*k),c1,.07*k,bone='body').tr((0,.06*k,h)),box((.36*k,.4*k,.12*k),c2,.04*k,bone='body').tr((0,.08*k,h+.17*k)),cyl(.03*k,.5*k,6,c2,bone='body').tr((.12*k,.2*k,h+.2*k)),ell(.045*k,eye,7,5,bone='body',glow=True).tr((.12*k,.2*k,h+.72*k)),ell((.17*k,.17*k,.13*k),c2,10,7,bone='head').tr((0,-.38*k,h)),ell(.085*k,eye,9,6,bone='head',glow=True).tr((0,-.5*k,h+.02*k))]
        P+=[cyl(.07*k,.34*k,8,'#7b6a35',bone='body').tr((x*.2*k,.25*k,h+.02*k),(90,0,0)) for x in(-1,1)]
    else:
        P+=[fuse([ell((.26*k,.36*k,.24*k),c1,12,8,bone='body').tr((0,.28*k,h+.08*k)),ell((.19*k,.24*k,.14*k),c2,10,7,bone='body').tr((0,-.08*k,h)),ell((.12*k,.13*k,.1*k),c2,9,6,bone='head').tr((0,-.34*k,h))],.035*k,.5,2)]
        P+=[ell(.022*k,eye,6,4,bone='head',glow=True).tr((x*.05*k,-.45*k,h+.04*k+.03*k*j)) for x in(-1,1) for j in(0,1)]
    for i in range(8):
        for q,r1,r2 in(('U',.05,.036),('L',.036,.012)):
            _,a,b=B['leg%d%s'%(i,q)];P.append(limb(a,b,r1*k,r2*k,c2 if q=='U' else c1,7,bone='leg%d%s'%(i,q)))
        if machine:P.append(ell(.055*k,'#8a7a3c',7,5,bone='leg%dL'%i).tr(B['leg%dL'%i][1]))
    if boss:
        for i in range(26):
            a=rng.uniform(0,6.28);r=rng.uniform(0,.24)*k;P.append(cone(.05*k,rng.uniform(.2,.62)*k,'#5ff0dd',5,bone='body',glow=True,smooth=False).tr((r*math.cos(a),r*math.sin(a)+.1*k,h+.14*k),(-math.sin(a)*40,math.cos(a)*40,0)))
        # торс, вросший в машину
        P.append(fuse([ell((.13*k,.1*k,.2*k),'#b98b2d',10,7,bone='head').tr((0,-.34*k,h+.3*k)),ell((.09*k,.1*k,.11*k),'#d0a03a',10,7,bone='head').tr((0,-.38*k,h+.58*k)),limb((.12*k,-.36*k,h+.4*k),(.34*k,-.6*k,h+.22*k),.04*k,.03*k,'#b98b2d',bone='head'),limb((-.12*k,-.36*k,h+.4*k),(-.34*k,-.6*k,h+.22*k),.04*k,.03*k,'#b98b2d',bone='head')],.025*k,.5,2));P.append(ell((.065*k,.03*k,.05*k),'#5ff0dd',8,5,bone='head',glow=True).tr((0,-.465*k,h+.59*k)))
    R.skin(P,'body')
    def walk(sp):
        def f(t):
            q={'body':(0,0,2*S(t),0,0,.02*k*S(2*t))}
            for i in range(8):
                p=(i%2)*.5+(0 if i<4 else .5);x=1 if i<4 else -1;q['leg%dU'%i]=(0,-x*22*max(0,S(t,p+.25)),x*sp*S(t,p));q['leg%dL'%i]=(0,-x*10*max(0,S(t,p+.25)),0)
            return q
        return f
    R.anim('idle',2.2,lambda t:{'body':(0,0,0,0,0,.025*k*S(t)),'head':(4*S(t,.3),0,8*S(t))});R.anim('walk',.8,walk(18));R.anim('run',.45,walk(27))
    def K(n,L_,ks):R.anim(n,L_,lambda t:lerpk(t,ks))
    up={'leg0U':(-60,0,20),'leg4U':(-60,0,-20),'leg1U':(-20,0,0),'leg5U':(-20,0,0)}
    K('attack1',.7,[(0,{}),(.38,{**up,'body':(-16,0,0,0,.12*k,.08*k)}),(.52,{'body':(10,0,0,0,-.25*k,-.08*k),'leg0U':(18,0,-20),'leg4U':(18,0,20),'head':(14,0,0)}),(1,{})])
    K('slam',1.3,[(0,{}),(.42,{**up,'body':(-30,0,0,0,.1*k,.34*k)}),(.54,{'body':(8,0,0,0,-.05*k,-.22*k)}),(.72,{'body':(6,0,0,0,0,-.2*k)}),(1,{})])
    K('cast',1.2,[(0,{}),(.45,{'body':(-10,0,0,0,0,.15*k),'head':(-20,0,0)}),(.8,{'body':(-8,0,0,0,0,.13*k),'head':(-14,0,8)}),(1,{})])
    K('hurt',.36,[(0,{}),(.3,{'body':(0,8,10,0,.08*k,-.08*k)}),(1,{})])
    K('death',1.1,[(0,{}),(.4,{'body':(6,14,20,0,0,-.2*k)}),(1,{'body':(4,10,30,0,0,-.36*k),**{'leg%dU'%i:(0,(-1 if i<4 else 1)*42,0) for i in range(8)},**{'leg%dL'%i:(0,(1 if i<4 else -1)*70,0) for i in range(8)}})])
    export(name,True)
# ---------- парящие ----------
def floater(name,kind):
    reset();B={'root':(None,(0,0,0),(0,0,.2)),'body':('root',(0,0,1.1),(0,0,1.5)),'ring':('body',(0,0,1.1),(0,0,1.6))}
    for i in range(6):
        a=i/6*6.283;d=np.array([math.cos(a),math.sin(a),0]);B['t%dU'%i]=('body',tuple(np.array([0,0,1.0])+d*.12),tuple(np.array([0,0,.75])+d*.2));B['t%dL'%i]=('t%dU'%i,B['t%dU'%i][2],tuple(np.array([0,0,.4])+d*.16))
    R=Rig(B);P=[]
    if kind=='wisp':
        P+=[ell(.13,'#d8ffb0',12,8,bone='body',glow=True).tr((0,0,1.15)),lathe([(.05,.38),(.2,.26),(.27,.02),(.3,-.24)],10,'#4d5b45',cap=False,bone='body').tr((0,.03,1.1)).noise(.05,6)]
        P+=[tube([B['t%dU'%i][1],B['t%dU'%i][2]],[.03,.025],'#4d5b45',5,bone='t%dU'%i) for i in range(6)]+[tube([B['t%dL'%i][1],B['t%dL'%i][2]],[.025,.004],'#5d6d55',5,bone='t%dL'%i) for i in range(6)]
    else:
        P+=[rock(.24,'#2f4a50',1,.3,(1,1,1.5),3,bone='body').tr((0,0,1.2))]
        for i in range(10):
            a=i/10*6.283;P.append(cone(.05,.34+.1*(i%3),'#6ff0e0',5,bone='ring',glow=True,smooth=False).tr((.42*math.cos(a),.42*math.sin(a),1.05+.08*(i%2)),(0,12*math.cos(a),0)))
        P+=[ell(.09,'#e6fffb',8,6,bone='body',glow=True).tr((0,-.2,1.25))]
        P+=[cone(.03,.3,'#6ff0e0',4,bone='t%dU'%i,glow=True).tr(np.array(B['t%dU'%i][1])-[0,0,.05],(180,0,0)) for i in range(6)]
    R.skin(P,'body')
    def base(t,am=1.):
        q={'body':(3*S(t),3*S(t,.25),0,0,0,.09*S(t)),'ring':(0,0,60*t)}
        for i in range(6):q['t%dU'%i]=(10*am*S(t,i/6),10*am*S(t,i/6+.25),0);q['t%dL'%i]=(16*am*S(t,i/6-.12),0,0)
        return q
    R.anim('idle',2.4,lambda t:base(t));R.anim('walk',1.6,lambda t:add(base(t),{'body':(14,0,0)}));R.anim('run',1.,lambda t:add(base(t,1.6),{'body':(24,0,0)}))
    f=lambda a:lambda t:add(base(t),lerpk(t,a))
    R.anim('attack1',.8,f([(0,{}),(.4,{'body':(-26,0,0,0,.2,.1)}),(.55,{'body':(24,0,0,0,-.35,0)}),(1,{})]));R.anim('cast',1.2,f([(0,{}),(.45,{'body':(-10,0,0,0,0,.25),'ring':(0,0,160)}),(.62,{'body':(14,0,0,0,0,.1),'ring':(0,0,300)}),(1,{'ring':(0,0,360)})]));R.anim('slam',1.3,f([(0,{}),(.42,{'body':(0,0,0,0,0,.5)}),(.54,{'body':(0,0,0,0,0,-.5)}),(1,{})]))
    R.anim('hurt',.36,f([(0,{}),(.3,{'body':(-20,10,0,0,.15,0)}),(1,{})]));R.anim('death',1.,f([(0,{}),(1,{'body':(60,30,0,0,0,-1.0)})]));export(name,True)
def boss2():
    reset();B=hum_bones(4.6,1.5,1.35,.75,.45);R=Rig(B);c=dict(skin='#4b3b29',top='#54432f',pants='#3f3122');k=4.6/1.8
    P=[fuse(hum_body(B,4.6,c,1.45,1.1),.085,.45,2).noise(.12,3)];H=at(B,'head')
    for i in range(16):
        a=i/16*6.28;r=.12*k;P.append(tube([H+[r*math.cos(a),r*math.sin(a)*.8,.05*k],H+[r*2*math.cos(a),r*1.8*math.sin(a),.22*k+.05*(i%3)],H+[r*2.8*math.cos(a+.3),r*2.6*math.sin(a+.3),.45*k+.14*(i%4)]],[.035*k,.022*k,.004],'#3f3122',5,bone='head'))
    for i in range(10):
        a=rng.uniform(0,6.28);p=at(B,'chest',(.3*k*math.cos(a),.2*k*math.sin(a),rng.uniform(-.1,.2)*k));P.append(tube([p,p+[.2*math.cos(a),.2*math.sin(a),-.4],p+[.3*math.cos(a+.6),.3*math.sin(a+.6),-1.1]],[.07,.05,.01],'#5f4c35',5,bone='chest'))
    for b,o,r,n in(('chest',(0,.35,.45),(.8,.5,.35),110),('armU.L',(0,0,.1),(.4,.4,.28),50),('armU.R',(0,0,.1),(.4,.4,.28),50),('head',(0,.1,.55),(.5,.45,.3),60)):
        l=leaves(at(B,b,o,.2),r,n,.24,'#27401d','#5d7d30',n);l.bone=b;P.append(l)
    P+=[ell((.13*k,.1*k,.13*k),'#ff8a2a',10,7,bone='chest',glow=True).tr(at(B,'chest',(0,-.13*k,0)))]
    P+=[tube([at(B,'chest',(x*.02*k,-.2*k,z*k)),at(B,'chest',(x*.16*k,-.17*k,z*k+.1))],[.05,.03],'#3f3122',5,bone='chest') for x in(-1,1) for z in(-.1,0,.09)]
    for s in'LR':
        for j in(-1.5,-.5,.5,1.5):P.append(tube([at(B,'hand.'+s,(j*.1,0,0),.5),at(B,'hand.'+s,(j*.14,-.12,-.2),1),at(B,'hand.'+s,(j*.13,-.05,-.5),1)],[.07,.05,.01],'#3a2d1e',5,bone='hand.'+s))
    P+=eyes(B,k*1.3,'#ffb347',.045,-.1,.02,.02);R.skin(P,'body');hum_anims(R,'brute',k);export('boss2',True)
def bell(sc,c='#5f7a5a',bone=None,glow=False):
    return lathe([(.02,1.),(.16,.97),(.3,.84),(.36,.6),(.42,.3),(.55,.06),(.6,0),(.52,0),(.36,.3),(.3,.6),(.0,.85)],14,c,cap=False,bone=bone,glow=glow).tr(sc=sc)
def boss3():
    reset();B=hum_bones(4.2,1.3,1.3,.8,.5);R=Rig(B);c=dict(skin='#5b7566',top='#46594d',pants='#363f33');k=4.2/1.8
    P=[fuse(hum_body(B,4.2,c,1.35,1.12),.075,.45,2).noise(.05,4)];H=at(B,'head')
    P+=[bell(1.05,'#6a8a68',bone='head').tr(H+[0,0,-.35]),bell(.9,'#7d5a2d',bone='hand.R').tr(at(B,'hand.R',(0,-.1,-1.1))),tube([at(B,'hand.R'),at(B,'hand.R',(0,-.1,-.4))],[.06,.06],'#3b3026',6,bone='hand.R')]
    P+=[ell(.07,'#b6ff7a',7,5,bone='head',glow=True).tr(H+[x*.14,-.45,-.12]) for x in(-1,1)]
    for i in range(18):
        a=i/18*6.28;p=at(B,'hips',(.32*k*math.cos(a),.24*k*math.sin(a),.02));P.append(tube([p,p+[.12*math.cos(a),.12*math.sin(a),-.6],p+[.1*math.cos(a+.5),.1*math.sin(a+.5),-1.3]],[.1,.08,.01],'#2f3b28',5,bone='hips'))
    for i in range(12):
        t=i/12;P.append(lathe([(.07,-.03),(.09,0),(.07,.03)],7,'#4c4038',cap=True,bone='chest').tr(at(B,'chest',(.55*math.cos(t*6.28),.42*math.sin(t*6.28),.25*math.sin(t*6.28))),(90,0,math.degrees(t*6.28)),1.2))
    for i in range(8):P.append(ell(rng.uniform(.06,.13),'#8b8a72',7,5,bone='chest').tr(at(B,'chest',(rng.uniform(-.5,.5),.42,rng.uniform(-.2,.4)))))
    R.skin(P,'body');hum_anims(R,'brute',k);export('boss3',True)
def boss5():
    reset();B=hum_bones(5.2,1.35,1.2,.85,.3);R=Rig(B);c=dict(skin='#7f9fb3',top='#5f7f95',pants='#3c4c5c');k=5.2/1.8
    P=[fuse(hum_body(B,5.2,c,1.35,1.1),.095,.45,2).noise(.07,3)];H=at(B,'head')
    P+=[tube([H+[x*.1*k,0,.08*k],H+[x*.28*k,0,.14*k],H+[x*.38*k,-.1*k,.34*k],H+[x*.3*k,-.16*k,.5*k]],[.05*k,.045*k,.03*k,.005],'#cfe8f2',7,bone='head') for x in(-1,1)]
    P+=[tube([H+[x*.04*k,-.12*k,-.06*k],H+[x*.05*k,-.16*k,-.22*k],H+[x*.02*k,-.13*k,-.42*k]],[.05*k,.04*k,.005],'#dfeef5',5,bone='head') for x in(-1.4,-.5,.5,1.4)]
    for s in'LR':
        for i in range(7):P.append(cone(.05*k,rng.uniform(.12,.3)*k,'#a8e4ff',5,bone='armU.'+s,smooth=False,glow=i%3==0).tr(at(B,'armU.'+s,(rng.uniform(-.08,.08)*k,rng.uniform(-.08,.08)*k,.03*k),0),(rng.uniform(-40,40),rng.uniform(-10,50)*(1 if s=='L' else -1),0)))
    for i in range(20):
        a=rng.uniform(0,6.28);p=at(B,'chest',(.24*k*math.cos(a),.18*k*math.sin(a),.17*k));P.append(tube([p,p+np.array([math.cos(a)*.1,math.sin(a)*.1,-.12])*k],[.07*k,.005],'#e8f0f2',5,bone='chest'))
    P+=[lathe([(.24*k,-.26*k),(.2*k,.0),(.19*k,.05*k)],11,'#4a3a30',cap=False,bone='hips').tr(at(B,'hips'),sc=(1,.85,1)).noise(.12,3)]
    # секира
    h=at(B,'hand.R');P+=[tube([h+[0,.8,-.0],h+[0,-2.2,.0]],[.07,.07],'#4b382a',7,bone='hand.R'),rock(.55,'#a8e4ff',1,.2,(.18,.7,1.2),5,bone='hand.R').tr(h+[0,-2.0,.35])]
    P+=eyes(B,k*1.2,'#dff8ff',.045,-.11,.02,.02);R.skin(P,'body');hum_anims(R,'brute',k);export('boss5',True)
def boss6():
    reset();B={'root':(None,(0,0,0),(0,0,.5)),'body':('root',(0,0,3.2),(0,0,4.6)),'head':('body',(0,-.9,3.4),(0,-1.6,3.4)),'ring':('body',(0,0,3.3),(0,0,4.3)),'ring2':('body',(0,0,3.3),(0,.8,3.3))}
    for i in range(6):
        a=(i+.5)/6*6.283;d=np.array([math.cos(a),math.sin(a),0]);p=[np.array([0,0,2.8])+d*.9,np.array([0,0,3.6])+d*2.2,np.array([0,0,1.6])+d*3.1,np.array([0,0,.1])+d*3.0]
        for j,n in enumerate('UML'):B['t%d%s'%(i,n)]=('body' if j==0 else 't%d%s'%(i,'UML'[j-1]),tuple(p[j]),tuple(p[j+1]))
    R=Rig(B);P=[fuse([ell((1.25,1.2,1.5),'#14161f',16,12,bone='body').tr((0,0,3.3)),ell((.8,.6,.95),'#1a1d29',12,9,bone='head').tr((0,-.8,3.4))],.12,.6,3).noise(.12,1.6)]
    # лицо-маска и «ухо»
    P+=[ell((.62,.16,.8),'#d8d6cc',14,10,bone='head').tr((0,-1.42,3.4)),ell((.13,.06,.2),'#0a0a0f',9,6,bone='head').tr((.22,-1.56,3.6)),ell((.13,.06,.2),'#0a0a0f',9,6,bone='head').tr((-.22,-1.56,3.6)),ell((.05,.03,.05),'#9fd8ff',6,4,bone='head',glow=True).tr((.22,-1.62,3.6)),ell((.05,.03,.05),'#9fd8ff',6,4,bone='head',glow=True).tr((-.22,-1.62,3.6))]
    for i in range(22):
        a=i/22*6.283;P.append(box((.09,.06,.5),'#3b3f52',.02,bone='ring').tr((2.0*math.cos(a),2.0*math.sin(a),3.3),(0,0,math.degrees(a))));P.append(box((.02,.08,.28),'#9fd8ff',0,bone='ring',glow=True).tr((2.0*math.cos(a),2.0*math.sin(a),3.3),(0,0,math.degrees(a))))
    for i in range(16):
        a=i/16*6.283;P.append(bell(.32,'#6d5a35',bone='ring2').tr((2.7*math.cos(a),0,3.3+2.7*math.sin(a))))
    for i in range(6):
        for n,r1,r2 in(('U',.3,.22),('M',.22,.15),('L',.15,.05)):
            _,a,b=B['t%d%s'%(i,n)];P.append(limb(a,b,r1,r2,'#1a1d29',8,bone='t%d%s'%(i,n)))
        e=np.array(B['t%dL'%i][2])
        for j in range(4):
            q=j/4*6.28;P.append(tube([e,e+[.22*math.cos(q),.22*math.sin(q),-.02],e+[.4*math.cos(q),.4*math.sin(q),-.1]],[.05,.04,.008],'#8f8d86',5,bone='t%dL'%i))
    R.skin(P,'body')
    def base(t,am=1):
        q={'body':(3*S(t),2*S(t,.25),0,0,0,.18*S(t)),'ring':(0,0,60*t),'ring2':(0,22.5*t,0),'head':(4*S(t,.2),0,8*S(t))}
        for i in range(6):
            a=(i+.5)/6*6.283;w=S(t,i/6)*am;ax=(-math.sin(a),math.cos(a))
            q['t%dU'%i]=(7*w*ax[0],7*w*ax[1],4*w);q['t%dM'%i]=(9*w*ax[0],9*w*ax[1],0)
        return q
    R.anim('idle',4.,lambda t:base(t));R.anim('walk',2.,lambda t:add(base(t,1.6),{'body':(8,0,0)}));R.anim('run',1.4,lambda t:add(base(t,2.),{'body':(12,0,0)}))
    def arm(i,u,m):
        a=(i+.5)/6*6.283;ax=(-math.sin(a),math.cos(a));return {'t%dU'%i:(u*ax[0],u*ax[1],0),'t%dM'%i:(m*ax[0],m*ax[1],0)}
    allu=lambda u,m:add(*[arm(i,u,m) for i in range(6)]);fr=lambda u,m:add(arm(4,u,m),arm(3,u,m),arm(5,u*.4,m*.4))
    f=lambda ks:lambda t:add(base(t),lerpk(t,ks))
    R.anim('attack1',1.1,f([(0,{}),(.42,add(fr(-55,-30),{'body':(-10,0,0)})),(.55,add(fr(22,-14),{'body':(14,0,0,0,-.5,-.3)})),(1,{})]));R.anim('slam',1.5,f([(0,{}),(.42,add(allu(-52,-26),{'body':(0,0,0,0,0,.9)})),(.54,add(allu(16,10),{'body':(0,0,0,0,0,-.9)})),(.72,add(allu(14,8),{'body':(0,0,0,0,0,-.8)})),(1,{})]))
    R.anim('cast',1.6,f([(0,{}),(.45,add(allu(-26,-40),{'head':(-22,0,0),'ring':(0,0,120)})),(.8,add(allu(-20,-36),{'head':(-18,0,0),'ring':(0,0,240)})),(1,{'ring':(0,0,300)})]));R.anim('hurt',.4,f([(0,{}),(.3,{'body':(-8,4,0,0,.2,0)}),(1,{})]));R.anim('death',3.,f([(0,{}),(.4,add(allu(-40,-40),{'body':(-16,0,0,0,0,.6)})),(1,add(allu(-30,40),{'body':(24,20,0,0,0,-2.6)}))]));export('boss6',True)
def bird():
    reset();P=[ell((.05,.14,.05),'#2b2f36',8,6).tr((0,0,0)),Part([(0.03,-.06,.02),(.36,-.02,.03),(.33,.1,.03),(.03,.09,.02),(-.03,-.06,.02),(-.36,-.02,.03),(-.33,.1,.03),(-.03,.09,.02)],[(0,1,2,3),(7,6,5,4)],'#3a3f48'),Part([(0,.1,.01),(.06,.24,.01),(-.06,.24,.01)],[(0,1,2)],'#2b2f36')];to_mesh(P,'bird',False);export('bird')
ALL=dict(player=player,husk=husk,wood=wood,drowned=drowned,hazmat=hazmat,echo=echo,
 brute=lambda:brute('brute','#d5dde0','#8fa3ad','#6fd8ff'),brute2=lambda:brute('brute2','#1a1c26','#0e0f16','#9fd8ff',3.0),
 deer=lambda:quad('deer',1.15,.95,.035,(.15,.19),(.075,.14,.09),.42,.42,'#8a6240','#c2a27a',extra={'fn':lambda B,g:antlers(.75)(B,g)+ears('#8a6240',1.2,.07,.13)(B,g)},tail=.14),
 hare=lambda:quad('hare',.36,.17,.018,(.07,.085),(.045,.06,.05),.06,.1,'#9a8468','#cbb99a',extra={'fn':ears('#9a8468',.9,.05,.2)},tail=.05,vox=.014),
 boar=lambda:quad('boar',1.05,.5,.05,(.2,.24),(.12,.19,.13),.22,.04,'#4a3527','#6b503a',extra={'fn':boar_x},tail=.16),
 wolf=lambda:quad('wolf',1.05,.64,.042,(.14,.17),(.085,.14,.09),.28,.2,'#4d4f55','#8c8d90','#ffd45a',extra={'fn':ears('#3a3c42',1.1,.09,.13)},glow=True,tail=.42),
 wolf2=lambda:quad('wolf2',1.25,.74,.05,(.17,.2),(.1,.16,.105),.3,.2,'#cfdbe2','#eef4f7','#6fd8ff',extra={'fn':lambda B,g:ears('#b5c6d0',1.2,.1,.14)(B,g)+crystals('#a8e4ff',12,.8,.16)(B,g)},glow=True,tail=.45),
 bear=lambda:quad('bear',1.5,.8,.095,(.33,.37),(.17,.22,.17),.3,.08,'#3d2a1c','#5d4430',extra={'fn':bear_x},tail=.08,vox=.045),
 toad=lambda:quad('toad',.7,.3,.05,(.27,.2),(.2,.17,.13),.1,.04,'#56663a','#a9ad6b','#ffcf4a',extra={'fn':toad_x},glow=True,tail=.02,spread=1.6),
 spider=lambda:spider('spider',.8,'#3a302a','#251e1a','#ff4a3c',False),probe=lambda:spider('probe',1.),
 wisp=lambda:floater('wisp','wisp'),shard=lambda:floater('shard','shard'),
 boss1=lambda:quad('boss1',2.9,2.3,.12,(.46,.56),(.22,.42,.26),1.0,.8,'#5a4632','#8d7a58','#ffe28a',extra={'fn':boss1_x},glow=True,tail=.35,vox=.07,nz=.03),
 boss2=boss2,boss3=boss3,boss4=lambda:spider('boss4',3.1,'#5d646b','#34393e','#5ff0dd',True,True),boss5=boss5,boss6=boss6,bird=bird)
if __name__=='__main__':
    for n in (sys.argv[1:] or ALL): 
        ALL[n]();print('OK',n,flush=True)

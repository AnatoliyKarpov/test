'use strict';
const $=i=>document.getElementById(i),now=()=>performance.now(),vid=$('cam'),fx=$('fx'),X=fx.getContext('2d');
const SHARE='https://claude.ai/artifact/N7w7df5LGk1HMgMirKNcDZ';
/* ===== правила ===== */
const WP={p:{n:'Щегол',t:'Пистолет',d:14,mag:12,cd:.24,re:1.2,pr:0,sp:0,k:'Всегда с тобой'},s:{n:'Оса',t:'Скорострел',d:7,mag:30,cd:.09,re:1.7,pr:750,au:1,sp:.035,k:'Поливает, но мажет'},g:{n:'Бобёр',t:'Дробовик',d:48,mag:5,cd:.9,re:2.2,pr:950,sp:.05,k:'Страшен вблизи'},a:{n:'Кречет',t:'Автомат',d:12,mag:24,cd:.13,re:2,pr:1400,au:1,sp:.018,k:'Хорош везде'},r:{n:'Цапля',t:'Дальнобойка',d:55,mag:4,cd:1.3,re:2.6,pr:1900,sp:0,zoom:2.2,k:'Прицел ×2,2'}};
const GEAR={ar:{n:'Броня',pr:400,k:'Гасит половину урона'},kit:{n:'Карманная аптечка',pr:350,k:'+40 в любой момент'},fl:{n:'Вспышка',pr:250,k:'Слепит на 2 секунды'}};
const T={buy:25,fight:100,end:6},WIN=4,CAP=6000;
const OB={fridge:['Холодильник',['refrigerator'],.5],sofa:['Диван или кровать',['couch','bed'],.55],chair:['Стул или кресло',['chair'],.45],screen:['Телевизор или ноутбук',['tv','laptop'],.38],bottle:['Бутылка',['bottle'],.24],cup:['Кружка или миска',['cup','bowl','wine glass'],.2],sink:['Раковина',['sink'],.36],wc:['Унитаз',['toilet'],.4],stove:['Плита или микроволновка',['oven','microwave'],.4],book:['Книга',['book'],.22],plant:['Растение или ваза',['potted plant','vase'],.28],keys:['Клавиатура или мышь',['keyboard','mouse'],.24],bag:['Рюкзак или сумка',['backpack','handbag','suitcase'],.32],clock:['Часы',['clock'],.2],table:['Стол',['dining table'],.5],bear:['Плюшевый мишка',['teddy bear'],.28]},DEF=['chair','bottle','cup','sofa','screen','fridge'];
const c2o={};for(const k in OB)OB[k][1].forEach(c=>c2o[c]=k);
/* ===== звук ===== */
const Snd=(()=>{let ac,g,mg,B={},cur=null,want='';const L=['p','s','g','a','r','reload','dry','hit','head','hurt','heal','coin','flash','heart','go','win','lose','tick'],LEN={lobby:34.2857,fight:30.9677};
  const get=u=>fetch(u).then(r=>r.arrayBuffer()).then(b=>new Promise((y,n)=>ac.decodeAudioData(b,y,n)));
  return{on(){try{if(!ac){ac=new(window.AudioContext||webkitAudioContext)();const c=ac.createDynamicsCompressor();c.connect(ac.destination);g=ac.createGain();g.gain.value=.9;g.connect(c);mg=ac.createGain();mg.gain.value=.34;mg.connect(c);L.forEach(k=>get('snd/'+k+'.wav').then(b=>B[k]=b).catch(()=>{}));if(want)this.music(want,1)}if(ac.state!=='running')ac.resume().catch(()=>{})}catch(e){ac=null}},
    play(k,v=1,r=1){if(!ac||!B[k])return;const s=ac.createBufferSource(),q=ac.createGain();s.buffer=B[k];s.playbackRate.value=r;q.gain.value=v;s.connect(q).connect(g);s.start()},
    music(k,f){if(want===k&&!f)return;want=k;if(!ac)return;if(cur){cur.g.gain.setTargetAtTime(0,ac.currentTime,.25);cur.s.stop(ac.currentTime+1.4);cur=null}if(!k)return;get('snd/'+k+'.mp3').then(b=>{if(want!==k||cur)return;const s=ac.createBufferSource(),q=ac.createGain();s.buffer=b;s.loop=true;s.loopStart=.12;s.loopEnd=.12+LEN[k];s.connect(q).connect(mg);s.start(0,.12);cur={s,g:q}}).catch(()=>{})},mute(m){if(mg)mg.gain.value=m?0:.34}}})();
const buzz=p=>{try{navigator.vibrate&&navigator.vibrate(p)}catch(e){}};
/* ===== состояние ===== */
let me,op=null,m,host=true,solo=false,code='',link=false,scr='home',endsAt=0,camOn=false,zoom=false,firing=false,fireAt=0,relEnd=0,dets=[],detAt=0,mo={x:0,y:0,v:0},scan=null,sup=null,hold=0,lowT=0,lastSeen=0,frozen=0;
const fresh=()=>({v:1,sid:Math.random().toString(36).slice(2,8),host,name:'',r:0,hp:100,ar:0,rd:false,w:'p',sh:[],n:0,sc:0,ack:[0,0],fl:0,ob:[],m:null});
let loc;/* то, что знать сопернику не нужно */
const loc0=()=>({cash:500,pri:null,ammo:{p:12},kit:0,flash:0,streak:0,seen:{sid:'',n:0,fl:0},done:-1,kills:0,hits:0,shots:0,dealt:0,paid:-1});
let name='';try{name=localStorage.getItem('zames-name')||''}catch(e){}
const send=()=>{me.m=host?m:null;me.host=host;if(!solo)Net.set(me)};
const alive=()=>me.hp>0;
function show(s){scr=s;for(const k of['home','lobby','shop','over'])$(k).hidden=k!==s;$('hud').hidden=!['fight','end'].includes(s);$('shade').hidden=s==='fight'||s==='end'&&true;$('ban').hidden=true}
function toast(t,ms=1600){const b=$('toast');b.textContent=t;b.classList.remove('in');void b.offsetWidth;b.classList.add('in');clearTimeout(toast.t);toast.t=setTimeout(()=>b.classList.remove('in'),ms)}
function banner(a,b=''){$('ban').hidden=false;$('ban1').textContent=a;$('ban2').textContent=b;$('ban').classList.remove('in');void $('ban').offsetWidth;$('ban').classList.add('in')}
/* ===== камера и зрение ===== */
async function camera(){
  if(camOn)return true;try{const s=await navigator.mediaDevices.getUserMedia({audio:false,video:{facingMode:{ideal:'environment'},width:{ideal:1280},height:{ideal:720}}});vid.srcObject=s;await vid.play();camOn=true;try{navigator.wakeLock&&await navigator.wakeLock.request('screen')}catch(e){}loopVision();return true}
  catch(e){$('err').hidden=false;$('err').textContent=!navigator.mediaDevices||e.name==='NotAllowedError'?(Net.inside?'Камера не открылась. Если страница открыта в приложении Claude, скопируй ссылку и открой её в Chrome или Safari. Если уже в браузере, разреши камеру и нажми ещё раз.':'Камера не открылась. Разреши доступ к ней в браузере. Нужен адрес с https.'):e.name==='NotFoundError'?'На этом устройстве камера не найдена.':'Камера не открылась: '+e.name;return false}}
/* какая часть кадра видна на экране */
function crop(z=1){const vw=vid.videoWidth||1,vh=vid.videoHeight||1,k=Math.max(innerWidth/vw,innerHeight/vh)*z,w=innerWidth/k,h=innerHeight/k;return[(vw-w)/2,(vh-h)/2,w,h]}
async function loopVision(){for(;;){if(camOn&&Vision.ready&&vid.readyState>1&&!document.hidden){const t0=now(),acc0=[tr.x,tr.y];const d=await Vision.detect(vid,crop(zoom?WP.r.zoom:1)).catch(()=>null);if(d){const sx=tr.x-acc0[0],sy=tr.y-acc0[1];dets=d.map(b=>({...b,x:b.x+sx,y:b.y+sy}));detAt=now();perf=perf*.8+(now()-t0)*.2;onDets()}}await new Promise(r=>setTimeout(r,scr==='fight'?12:90))}}
let perf=80;
/* сдвиг картинки между кадрами: держит рамки и предметы на месте */
const tr={x:0,y:0},fw=54,fh=96,fc=document.createElement('canvas');fc.width=fw;fc.height=fh;const fg=fc.getContext('2d',{willReadFrequently:true});let prev=null;
function flow(){if(!camOn||vid.readyState<2)return;const c=crop(zoom?WP.r.zoom:1);fg.drawImage(vid,...c,0,0,fw,fh);const d=fg.getImageData(0,0,fw,fh).data,g=new Uint8Array(fw*fh);for(let i=0;i<g.length;i++)g[i]=(d[i*4]*3+d[i*4+1]*6+d[i*4+2])/10;
  if(prev){let bx=0,by=0,bs=1e9;const S=(dx,dy,st)=>{let s=0,n=0;for(let y=12;y<fh-12;y+=st)for(let x=9;x<fw-9;x+=st){s+=Math.abs(g[y*fw+x]-prev[(y-dy)*fw+x-dx]);n++}return s/n+Math.hypot(dx,dy)*.06};for(let y=-9;y<=9;y+=3)for(let x=-9;x<=9;x+=3){const s=S(x,y,4);if(s<bs){bs=s;bx=x;by=y}}let cx=bx,cy=by;bs=1e9;for(let y=-2;y<=2;y++)for(let x=-2;x<=2;x++){const X_=clamp(cx+x,-9,9),Y_=clamp(cy+y,-11,11),s=S(X_,Y_,3);if(s<bs){bs=s;bx=X_;by=Y_}}
    const dx=bx/fw,dy=by/fh;tr.x+=dx;tr.y+=dy;for(const b of dets){b.x+=dx;b.y+=dy}if(bot){bot.x+=dx;bot.y+=dy}mo.x=dx;mo.y=dy;mo.v=mo.v*.9+Math.min(1,Math.hypot(dx,dy)*14)*.1}prev=g}
const people=()=>dets.filter(b=>b.c==='person'&&b.h>.1).sort((a,b)=>b.w*b.h-a.w*a.h);
/* во что смотрит точка прицела */
function aim(x=.5,y=.5){if(solo&&bot){const r=.085*bot.s,dx=(x-bot.x)*innerWidth/innerHeight,dy=y-bot.y;return bot.hp>0&&Math.hypot(dx,dy)<r*1.15?{b:{x:bot.x-.1*bot.s,y:bot.y-.07*bot.s,w:.2*bot.s,h:.14*bot.s},head:Math.hypot(dx,dy)<r*.32,near:clamp(bot.s*.7,.2,1)}:null}
  if(now()-detAt>700)return null;for(const b of people()){const u=(x-b.x)/b.w,v=(y-b.y)/b.h;if(u>.1&&u<.9&&v>0&&v<1)return{b,head:b.y>.015&&v<Math.min(.2,.42*b.w*innerWidth/(b.h*innerHeight))&&u>.26&&u<.74,near:clamp((b.h-.22)/.6,.2,1)}}return null}
function onDets(){
  if(people().length)lastSeen=now();for(const b of dets){const k=c2o[b.c];if(k&&b.p>.42&&scan){scan[k]=(scan[k]||0)+1;if(scan[k]===3){me.ob.push(k);Snd.play('coin',.5);drawObs();send()}}}
}
/* ===== аптечки и тайники ===== */
function place(kind,not){const pool=[...new Set([...me.ob,...(op?op.ob||[]:[])])],p=(pool.length>=2?pool:[...new Set([...pool,...DEF])]).filter(k=>k!==not&&OB[k]);return{kind,k:p[Math.random()*p.length|0],at:0}}
function supply(){sup={med:place('med'),coin:null};sup.coin=place('coin',sup.med.k);hold=0;chips()}
function chips(){if(!sup)return;for(const k of['med','coin']){const s=sup[k],w=Math.ceil((s.at-now())/1000);$(k+'T').textContent=w>0?'через '+w+' с':OB[s.k][0];$(k+'C').classList.toggle('wait',w>0)}}
function supplies(dt){if(!sup||scr!=='fight'||!alive()){Gun.item(null);return}let best=null;for(const k of['med','coin']){const s=sup[k];if(s.at>now())continue;for(const b of dets)if(c2o[b.c]===s.k&&b.p>.34){const q=Math.max(b.w,b.h);if(!best||q>best.q)best={s,b,q}}}
  if(!best){hold=Math.max(0,hold-dt*2);Gun.item(null);$('ring').hidden=true;return}const{s,b,q}=best,x=b.x+b.w/2,y=b.y+b.h/2,need=OB[s.k][2],ok=q>need&&Math.abs(x-.5)<.32&&Math.abs(y-.5)<.34;Gun.item(s.kind,clamp(x,.12,.88),clamp(y,.15,.8),q,hold/1.1);hold=ok?hold+dt:Math.max(0,hold-dt);
  $('ring').hidden=false;$('ring').style.setProperty('--p',Math.round(hold/1.1*100)+'%');$('ringT').textContent=ok?'Держи в кадре':'Подойди ближе';
  if(hold>1.1){hold=0;const o=s.k;Object.assign(s,place(s.kind,sup[s.kind==='med'?'coin':'med'].k));for(let i=0;i<6&&s.k===o;i++)Object.assign(s,place(s.kind,sup[s.kind==='med'?'coin':'med'].k));s.at=now()+(s.kind==='med'?22:18)*1000;if(s.kind==='med'){const h=Math.min(100,me.hp+45)-me.hp;me.hp+=h;Snd.play('heal');glow('#1fd873');toast('+'+h+' здоровья')}else{if(Math.random()<.3){me.ar=Math.min(50,me.ar+25);toast('В тайнике броня +25')}else{pay(200);toast('В тайнике 200 монет')}Snd.play('coin')}send();chips()}}
const pay=n=>{loc.cash=Math.min(CAP,loc.cash+n)};
/* ===== стрельба ===== */
const W=()=>WP[me.w];
function fire(){const w=W(),t=now();if(scr!=='fight'||!alive()||t<fireAt||t<relEnd||frozen)return;if(!loc.ammo[me.w]){fireAt=t+350;Snd.play('dry');reload();return}
  loc.ammo[me.w]--;loc.shots++;fireAt=t+w.cd*1000;Snd.play(me.w,me.w==='s'?.6:.85,rnd(.95,1.05));Gun.fire(me.w);buzz(me.w==='g'||me.w==='r'?45:18);shake=Math.max(shake,{p:.25,s:.14,g:.8,a:.2,r:.9}[me.w]);
  const sp=w.sp*(1+mo.v*1.5),ax=.5+rnd(-sp,sp),ay=.5+rnd(-sp,sp)*.6,h=me.w==='g'?(aim(ax,ay)||aim(.44,.5)||aim(.56,.5)):aim(ax,ay);
  if(h){let d=w.d*(me.w==='g'?h.near:1)*(h.head?(me.w==='g'?1.1:1.65):1);d=Math.max(1,Math.round(d));me.n++;me.sh=[...me.sh,[me.n,d,h.head?1:0,me.r]].slice(-14);loc.hits++;loc.dealt+=d;Snd.play(h.head?'head':'hit',.8);burst(ax,ay,h,d);mark(h.head);if(solo)botHit(d,h.head);send()}else spark(ax,ay);
  hudAmmo();if(!loc.ammo[me.w])setTimeout(()=>{if(!loc.ammo[me.w])reload()},260)}
function reload(){const w=W();if(now()<relEnd||loc.ammo[me.w]>=w.mag||!alive())return;relEnd=now()+w.re*1000;Gun.reload(w.re);Snd.play('reload',.8,1/w.re*1.05);const k=me.w,e=relEnd;setTimeout(()=>{if(relEnd===e&&me.w===k){loc.ammo[k]=w.mag;hudAmmo()}},w.re*1000);setZoom(false);hudAmmo()}
function swap(){if(!loc.pri||frozen)return;me.w=me.w==='p'?loc.pri:'p';relEnd=0;fireAt=now()+300;Gun.set(me.w);Snd.play('dry',.6,.8);setZoom(false);send();hudAmmo()}
function setZoom(z){zoom=z&&!!W().zoom;vid.style.transform=zoom?`scale(${W().zoom})`:'';$('scope').hidden=!zoom;prev=null;dets=[]}
function useKit(){if(!loc.kit||me.hp>=100||!alive()||scr!=='fight')return;loc.kit--;const h=Math.min(40,100-me.hp);me.hp+=h;Snd.play('heal');glow('#1fd873');toast('+'+h+' здоровья');send();hudAmmo()}
function useFlash(){if(!loc.flash||scr!=='fight'||!alive())return;if(!solo&&now()-lastSeen>2500)return toast('Сначала поймай соперника в кадр');loc.flash--;me.fl++;Snd.play('flash',.6);toast('Вспышка улетела');if(solo)bot.blind=2.2;send();hudAmmo()}
/* нам прилетело */
function take(d,head){if(!alive()||scr!=='fight')return;let q=d;if(me.ar>0){const a=Math.min(me.ar,Math.round(d*.5));me.ar-=a;q=d-a}me.hp=Math.max(0,me.hp-q);Snd.play('hurt',.9,rnd(.92,1.08));buzz(head?[70,30,70]:60);hurt=1;shake=Math.max(shake,head?1:.6);if(q>=10||cracks.length<1)crack();if(cracks.length>3)cracks.shift();if(me.hp<=0){setZoom(false);Gun.hide(true);banner('Тебя вынесли','Опусти телефон и отдышись');Snd.play('lose',.5);buzz([120,60,200])}send()}
function onState(s){
  const num=(v,a,b)=>clamp(Number(v)||0,a,b);const o={sid:String(s.sid||''),name:String(s.name||'').slice(0,14),r:num(s.r,0,99),hp:num(s.hp,0,100),ar:num(s.ar,0,50),rd:!!s.rd,w:WP[s.w]?s.w:'p',sh:Array.isArray(s.sh)?s.sh:[],fl:num(s.fl,0,1e6),ob:Array.isArray(s.ob)?s.ob.filter(k=>OB[k]):[]};const first=!op;op=o;
  if(loc.seen.sid!==o.sid)loc.seen={sid:o.sid,n:Math.max(0,...o.sh.map(q=>Number(q[0])||0)),fl:o.fl};
  for(const q of o.sh){const id=Number(q[0])||0;if(id>loc.seen.n){loc.seen.n=id;if(Number(q[3])===me.r)take(num(q[1],1,95),!!q[2])}}
  if(o.fl>loc.seen.fl){loc.seen.fl=o.fl;if(scr==='fight'&&alive()){white=1;Snd.play('flash')}}
  if(!host&&s.m&&typeof s.m==='object'){const n=s.m;if(!m||n.q!==m.q){m={q:num(n.q,0,1e6),ph:String(n.ph),r:num(n.r,0,99),left:num(n.left,0,2e5),w:[num(n.w&&n.w[0],0,9),num(n.w&&n.w[1],0,9)],win:Number(n.win)};endsAt=now()+m.left;enter()}else if(Math.abs(endsAt-now()-num(n.left,0,2e5))>900)endsAt=now()+num(n.left,0,2e5)}
  if(first){Snd.play('coin');lobby()}if(scr==='lobby')lobby();if(scr==='shop')$('opr').textContent=o.name+(o.rd?' на позиции':' закупается')}
/* ===== ход матча: часы ведёт тот, кто создал комнату ===== */
function phase(ph,left,win=-1){m={q:(m?m.q:0)+1,ph,r:m?m.r:0,left:left*1000,w:m?m.w:[0,0],win};if(ph==='buy')m.r++;endsAt=now()+m.left;enter();send()}
function tick(){if(!m||!host)return;if(frozen){endsAt+=now()-tick.t}tick.t=now();m.left=Math.max(0,endsAt-now());if(frozen)return;const o=op;
  if(m.ph==='buy'){if(me.rd&&o&&o.rd&&o.r===m.r&&m.left>3200){endsAt=now()+3000;send()}if(m.left<=0)phase('fight',T.fight)}
  else if(m.ph==='fight'){const od=o&&o.r===m.r&&o.hp<=0,md=me.hp<=0;let w=-2;if(od&&md)w=-1;else if(od)w=0;else if(md)w=1;else if(m.left<=0)w=!o||me.hp===o.hp?-1:me.hp>o.hp?0:1;if(w>-2){m.w=[...m.w];if(w>=0)m.w[w]++;phase('end',T.end,w)}}
  else if(m.ph==='end'&&m.left<=0){if(Math.max(...m.w)>=WIN)phase('over',0,m.w[0]>m.w[1]?0:1);else phase('buy',T.buy)}}
tick.t=0;
const mine=()=>host?0:1;
function enter(){
  if(m.ph==='lobby')return;const key=m.ph+m.r;if(loc.done===key)return;loc.done=key;firing=false;
  if(m.ph==='buy'){if(m.r===1){loc.cash=500;loc.pri=null;loc.streak=0;me.ar=0;loc.kit=loc.flash=0;me.w='p'}else if(me.hp<=0){loc.pri=null;me.ar=0;loc.kit=loc.flash=0;me.w='p'}me.r=m.r;me.hp=100;me.rd=false;me.sh=[];for(const k in WP)loc.ammo[k]=WP[k].mag;relEnd=0;cracks.length=0;scan=null;if(solo)botRound();setZoom(false);Gun.hide(true);Snd.music('lobby');show('shop');shop();send()}
  if(m.ph==='fight'){me.rd=false;me.r=m.r;show('fight');Gun.hide(false);Gun.set(me.w,true);supply();Snd.music('fight');Snd.play('go',.8);buzz([60,60,140]);banner('Раунд '+m.r,'Ищи соперника');setTimeout(()=>{if(alive())$('ban').hidden=true},1500);hudAmmo();pips();send()}
  if(m.ph==='end'){show('end');setZoom(false);Gun.hide(true);sup=null;const w=m.win===mine();if(loc.paid!==m.r){loc.paid=m.r;if(m.win<0)pay(800);else if(w){pay(1000+(op&&op.hp<=0||solo&&bot.hp<=0?250:0));loc.streak=0}else{pay(650+Math.min(2,loc.streak)*200);loc.streak++}}banner(m.win<0?'Ничья':w?'Раунд твой':'Раунд у соперника',m.w[mine()]+' : '+m.w[1-mine()]);Snd.play(w?'win':'lose',.7);Snd.music('');pips()}
  if(m.ph==='over'){const w=m.win===mine();show('over');Gun.hide(true);Snd.music('lobby');Snd.play(w?'win':'lose');$('ovT').textContent=w?'Квартира твоя':'Тебя выселили';$('ovT').className=w?'w':'';$('ovS').textContent=m.w[mine()]+' : '+m.w[1-mine()];const a=loc.shots?Math.round(loc.hits/loc.shots*100):0;$('ovD').innerHTML=[['Точность',a+'%'],['Попаданий',loc.hits],['Урон',loc.dealt]].map(q=>`<span><small>${q[0]}</small><b>${q[1]}</b></span>`).join('')}}
/* ===== дрон для тренировки ===== */
let bot=null;function botRound(){bot={x:.5,y:.35,s:1,hp:100,vx:0,vy:0,charge:0,cd:3,hurt:0,blind:0,tx:.5,ty:.4,tt:0};op={sid:'b',name:'Дрон',r:m.r,hp:100,ar:0,rd:true,w:'a',sh:[],fl:0,ob:[]}}
function botStep(dt){if(!solo||!bot)return;if(scr!=='fight'){Gun.drone(null);return}if(bot.hp<=0){bot.y+=dt*.7;bot.hurt=1;Gun.drone(bot.y<1.3?bot:null);return}
  bot.tt-=dt;if(bot.tt<0){bot.tt=rnd(.8,2);bot.tx=clamp(bot.x+rnd(-.5,.5),-.35,1.35);bot.ty=rnd(.22,.62);bot.ts=rnd(.75,1.35)}bot.vx+=((bot.tx-bot.x)*2.2-bot.vx*2)*dt;bot.vy+=((bot.ty-bot.y)*2.2-bot.vy*2)*dt;bot.x+=bot.vx*dt;bot.y+=bot.vy*dt;bot.s+=((bot.ts||1)-bot.s)*dt;if(bot.x<-1)bot.x=-1;if(bot.x>2)bot.x=2;bot.hurt=Math.max(0,bot.hurt-dt*3);bot.blind-=dt;
  bot.cd-=dt;if(bot.cd<.7&&bot.blind<=0)bot.charge=.7-bot.cd;else bot.charge=0;if(bot.cd<0){bot.cd=rnd(1.3,2.6);const vis=bot.x>-.05&&bot.x<1.05;Snd.play('a',.5,.8);if(bot.blind<=0&&Math.random()<(vis?.62:.4)*(1-mo.v*.5))take(Math.round(rnd(7,14)),false)}
  Gun.drone(bot.x>-.3&&bot.x<1.3?bot:null);const e=$('ptr'),off=bot.x<0||bot.x>1;e.hidden=!off;if(off)e.className=bot.x<0?'l':'r'}
function botHit(d){bot.hp=Math.max(0,bot.hp-d);bot.hurt=1;bot.vx+=rnd(-.5,.5);op.hp=bot.hp}
/* ===== эффекты ===== */
let shake=0,hurt=0,white=0,gl=null,P=[],marks=0,markH=false,nums=[],cracks=[],shards=[];
const glow=c=>gl={c,t:1};
function mark(h){marks=1;markH=h}
function spark(x,y){for(let i=0;i<9;i++)P.push({x:x*fx.w,y:y*fx.h,vx:rnd(-170,170),vy:rnd(-230,60),l:rnd(.2,.45),s:rnd(2,4),c:i%2?'#fff3b8':'#ff9a3a',g:600})}
function burst(x,y,h,d){const w=fx.w,H=fx.h;for(let i=0;i<20;i++)P.push({x:x*w,y:y*H,vx:rnd(-320,320),vy:rnd(-380,120),l:rnd(.3,.7),s:rnd(3,8),c:['#ff6a2b','#ffc72e','#fff','#2f8dff'][i%4],g:900,sq:1});nums.push({x:x*w+rnd(-20,20),y:y*H-26,t:h.head?d+'!':''+d,l:1,h:h.head});
  /* энергощит на сопернике трескается по контуру */const b=h.b;for(let i=0;i<7;i++){const a=rnd(0,6.28),r=rnd(.1,.45);shards.push({b,u:.5+Math.cos(a)*r,v:.5+Math.sin(a)*r,s:rnd(.1,.24),a:rnd(0,6),l:rnd(.35,.7)})}}
function crack(){const a=rnd(.1,.9),b=rnd(.12,.75),L=[];for(let i=0;i<9;i++){let q=i*.7+rnd(-.2,.2),x=a*innerWidth,y=b*innerHeight,p=[[x,y]];for(let k=0;k<4;k++){q+=rnd(-.35,.35);const r=rnd(12,46);x+=Math.cos(q)*r;y+=Math.sin(q)*r;p.push([x,y])}L.push(p)}L.t=5;cracks.push(L)}
function dieFx(b){for(let i=0;i<130;i++)P.push({x:(b.x+Math.random()*b.w)*fx.w,y:(b.y+Math.random()*b.h)*fx.h,vx:rnd(-40,40),vy:rnd(-260,-30),l:rnd(.6,1.6),s:rnd(5,13),c:['#ff6a2b','#2f8dff','#fff','#7dffd0'][i%4],g:-60,sq:1})}
let opHp=100;
function drawFx(dt){
  const w=fx.w,h=fx.h;X.setTransform(fx.k,0,0,fx.k,0,0);X.clearRect(0,0,w,h);
  if(scr==='fight'||scr==='end'){
    for(const s of shards){s.l-=dt;const b=s.b,x=(b.x+b.w*s.u)*w,y=(b.y+b.h*s.v)*h,r=Math.min(s.s*b.w*w,44)*(1.5-s.l);X.globalAlpha=clamp01(s.l*2.4);X.strokeStyle='#bfe6ff';X.fillStyle='#2f8dff55';X.lineWidth=2.5;X.beginPath();for(let i=0;i<6;i++)X.lineTo(x+Math.cos(s.a+i*1.047)*r,y+Math.sin(s.a+i*1.047)*r);X.closePath();X.fill();X.stroke()}shards=shards.filter(s=>s.l>0);X.globalAlpha=1;
    for(const p of P){p.l-=dt;p.vy+=p.g*dt;p.x+=p.vx*dt;p.y+=p.vy*dt;X.globalAlpha=clamp01(p.l*3);X.fillStyle=p.c;p.sq?X.fillRect(p.x-p.s/2,p.y-p.s/2,p.s,p.s):(X.beginPath(),X.arc(p.x,p.y,p.s,0,7),X.fill())}P=P.filter(p=>p.l>0);
    X.textAlign='center';X.lineJoin='round';for(const n of nums){n.l-=dt*1.3;n.y-=dt*60;X.globalAlpha=clamp01(n.l*2);X.font=`400 ${n.h?46:34}px "Rubik Mono One",sans-serif`;X.lineWidth=7;X.strokeStyle='#11151c';X.strokeText(n.t,n.x,n.y);X.fillStyle=n.h?'#ffc72e':'#fff';X.fillText(n.t,n.x,n.y)}nums=nums.filter(n=>n.l>0);X.globalAlpha=1;
    X.lineWidth=1.6;X.strokeStyle='#ffffffb0';for(const c of cracks)c.t-=dt;cracks=cracks.filter(c=>c.t>0);for(const c of cracks)for(const l of (X.globalAlpha=clamp01(c.t*.7),c)){X.beginPath();l.forEach(p=>X.lineTo(p[0],p[1]));X.stroke()}X.globalAlpha=1;
    if(scr==='fight'&&alive()&&!zoom){const t=aim(),r=13+(now()<fireAt?9:0)+mo.v*12,c=t?(t.head?'#ffc72e':'#ff4a3a'):'#fff';X.lineWidth=5;for(const[col,lw]of[['#11151caa',6],[c,3]]){X.strokeStyle=col;X.lineWidth=lw;X.beginPath();for(let i=0;i<4;i++){const a=i*Math.PI/2;X.moveTo(w/2+Math.cos(a)*r,h/2+Math.sin(a)*r);X.lineTo(w/2+Math.cos(a)*(r+11),h/2+Math.sin(a)*(r+11))}X.stroke();}X.fillStyle=c;X.fillRect(w/2-1.5,h/2-1.5,3,3)}
    if(marks>0){marks-=dt*3.4;X.globalAlpha=clamp01(marks*2);X.strokeStyle=markH?'#ffc72e':'#fff';X.lineWidth=4;const r=9+(1-marks)*8;X.beginPath();for(const a of[.785,2.356,3.927,5.498]){X.moveTo(w/2+Math.cos(a)*r,h/2+Math.sin(a)*r);X.lineTo(w/2+Math.cos(a)*(r+13),h/2+Math.sin(a)*(r+13))}X.stroke();X.globalAlpha=1}
    if(op&&op.hp<=0&&opHp>0){const b=solo?{x:bot.x-.1,y:bot.y-.06,w:.2,h:.12}:people()[0];if(b)dieFx(b)}if(op)opHp=op.hp}
  hurt=Math.max(0,hurt-dt*1.8);white=Math.max(0,white-dt*(white>.6?.22:.7));$('red').style.opacity=scr==='fight'||scr==='end'?Math.max(hurt*.95,alive()&&me&&me.hp<30?.35+.2*Math.sin(now()/220):0,me&&!alive()?.7:0):0;$('white').style.opacity=clamp01(white*1.7);if(gl){gl.t-=dt*1.6;$('gl').style.boxShadow=`inset 0 0 120px 30px ${gl.c}`;$('gl').style.opacity=clamp01(gl.t);if(gl.t<=0)gl=null}
  shake=Math.max(0,shake-dt*4);const s=shake*9;$('stage').style.transform=s>.1?`translate(${rnd(-s,s)}px,${rnd(-s,s)}px)`:''}
/* ===== экран боя ===== */
function pips(){const a=m.w[mine()],b=m.w[1-mine()],f=(n,c)=>Array.from({length:WIN},(_,i)=>`<i class="${i<n?c:''}"></i>`).join('');$('pA').innerHTML=f(a,'o');$('pB').innerHTML=f(b,'b')}
function hudAmmo(){const w=W();$('am').textContent=now()<relEnd?'...':loc.ammo[me.w];$('amM').textContent='/ '+w.mag;$('wn').textContent=w.n;$('bSw').hidden=!loc.pri;$('bKit').hidden=!loc.kit;$('bFl').hidden=!loc.flash;$('bZ').hidden=!w.zoom;if(loc.pri)$('swI').src=Gun.icons[me.w==='p'?loc.pri:'p']}
function hud(){if(!op&&!solo)return;$('hA').style.width=me.hp+'%';$('hAn').textContent=me.hp;$('aA').style.width=me.ar*2+'%';const o=op||{hp:100,ar:0,name:''};$('hB').style.width=o.hp+'%';$('hBn').textContent=o.hp;$('aB').style.width=o.ar*2+'%';$('nB').textContent=o.name||'Соперник';const t=Math.max(0,Math.ceil((endsAt-now())/1000));$('tm').textContent=(t/60|0)+':'+String(t%60).padStart(2,'0');$('tm').classList.toggle('hot',t<=10&&scr==='fight');if(scr==='fight'){if(t<=5&&t!==hud.t)Snd.play('tick');hud.t=t;chips();if(relEnd&&now()>=relEnd&&$('am').textContent==='...')hudAmmo();if(alive()&&me.hp<30&&now()>lowT){lowT=now()+850;Snd.play('heart',.9)}vid.style.filter=alive()?me.hp<30?`saturate(${.25+me.hp/45})`:'':'grayscale(1) brightness(.6)'}else vid.style.filter=''}
/* ===== магазин ===== */
function shop(){$('cash').textContent=loc.cash;$('shR').textContent='Раунд '+m.r;$('shS').textContent=m.w[mine()]+' : '+m.w[1-mine()];$('opr').textContent=op?op.name+(op.rd?' на позиции':' закупается'):'';
  $('wl').innerHTML=['s','g','a','r'].map(k=>{const w=WP[k],own=loc.pri===k;return`<button class="wc ${own?'own':''}" data-w="${k}" ${!own&&loc.cash<w.pr||me.rd?'disabled':''}><img src="${Gun.icons[k]}" alt=""><b>${w.n}</b><small>${w.t}. ${w.k}</small><span class="st"><i>Урон <u>${w.d}</u></i><i>Обойма <u>${w.mag}</u></i></span><em>${own?'Куплено':w.pr}</em></button>`}).join('');
  const has={ar:me.ar>=50,kit:loc.kit>0,fl:loc.flash>0};$('gl2').innerHTML=Object.entries(GEAR).map(([k,g])=>`<button class="gc ${has[k]?'own':''}" data-g="${k}" ${has[k]||loc.cash<g.pr||me.rd?'disabled':''}><b>${g.n}</b><small>${g.k}</small><em>${has[k]?'Есть':g.pr}</em></button>`).join('');$('rdy').textContent=me.rd?'Ждём соперника':'Я на позиции';$('rdy').disabled=me.rd}
$('shop').onclick=e=>{const b=e.target.closest('button');if(!b||b.disabled)return;Snd.on();if(b.dataset.w){const k=b.dataset.w;if(loc.pri===k)return;const back=loc.pri?Math.round(WP[loc.pri].pr/2):0;loc.cash-=WP[k].pr-back;loc.cash=Math.min(CAP,loc.cash);loc.pri=k;me.w=k;Snd.play('reload',.7,1.2);shop();send()}else if(b.dataset.g){const k=b.dataset.g;loc.cash-=GEAR[k].pr;if(k==='ar')me.ar=50;if(k==='kit')loc.kit=1;if(k==='fl')loc.flash=1;Snd.play('coin');shop();send()}else if(b.id==='rdy'){me.rd=true;Snd.play('dry');shop();send()}};
/* ===== лобби ===== */
function drawObs(){const a=[...new Set(me.ob)];$('obs').innerHTML=a.map(k=>`<i>${OB[k][0]}</i>`).join('');$('obN').textContent=a.length}
function url(){return(Net.inside?SHARE:location.origin+location.pathname)+'#c'+code}
function lobby(){show('lobby');$('cd').textContent=code;$('lbW').textContent=op?'Соперник: '+(op.name||'на связи')+(op.rd?', готов':''):host?'Ждём второго игрока':'Ищем комнату';$('inv').hidden=!host||!!op;$('lbW').className=op?'ok':'';$('lrd').disabled=!op||me.rd||!Vision.ready||!camOn;$('lrd').textContent=!Vision.ready?'Загружаем зрение…':me.rd?'Ждём соперника':'Готов';drawObs();
  if(host&&me.rd&&op&&op.rd&&(!m||m.ph==='lobby')){m={q:0,ph:'lobby',r:0,left:0,w:[0,0],win:-1};me.rd=false;phase('buy',T.buy)}}
function qr(){try{const q=qrcode(0,'M');q.addData(url());q.make();$('qr').innerHTML=q.createSvgTag({cellSize:4,margin:2,scalable:true})}catch(e){$('qr').hidden=true}}
async function begin(h,c,s=false){
  Snd.on();$('err').hidden=true;name=($('nm').value.trim()||'Игрок').slice(0,14);try{localStorage.setItem('zames-name',name);sessionStorage.setItem('zames',JSON.stringify({h,c,s}))}catch(e){}
  $('home').classList.add('wait');const ok=await camera();$('home').classList.remove('wait');if(!ok)return;host=h;solo=s;code=c;op=null;m=null;loc=loc0();me=fresh();me.name=name;scan={};link=false;frozen=0;size();
  if(s){me.ob=[];m={q:0,ph:'lobby',r:0,left:0,w:[0,0],win:-1};if(!Vision.ready)toast('Загружаем зрение, аптечки появятся позже',2500);phase('buy',T.buy);return}
  lobby();if(h)qr();Net.set(me);
  try{await Net.start(c,h,{state:onState,link(v){link=v;$('lost').hidden=v||scr==='lobby';frozen=v?0:1;tick.t=now();if(!v)toast('Связь пропала')},fail(t){toast(t,4000)}})}
  catch(e){Net.stop();show('home');$('err').hidden=false;$('err').textContent=e.message==='busy'?'Код занят. Создай комнату ещё раз.':e.message==='noroom'?'Здесь нет связи между игроками. Войди в аккаунт Claude в браузере и открой ссылку снова.':'Не получилось соединиться. Проверь интернет и попробуй ещё раз. Причина: '+(e.code||e.type||e.message||e)}}
const newCode=()=>String(1000+Math.random()*9000|0);
$('mk').onclick=()=>begin(true,newCode());$('jn').onclick=()=>{const c=$('ci').value.replace(/\D/g,'');if(c.length!==4){$('ci').focus();$('err').hidden=false;$('err').textContent='Введи код из 4 цифр с телефона соперника.';return}begin(false,c)};$('tr').onclick=()=>begin(true,'0000',true);
$('lrd').onclick=()=>{me.rd=true;Snd.play('go',.5);send();lobby()};$('cp').onclick=async()=>{try{await navigator.clipboard.writeText(url());toast('Ссылка скопирована')}catch(e){toast(url(),6000)}};
const quit=()=>{Net.stop();op=null;m=null;Gun.hide(true);Gun.drone(null);Gun.item(null);solo=false;bot=null;$('ptr').hidden=true;setZoom(false);Snd.music('lobby');show('home');$('lost').hidden=true};$('lq').onclick=$('ovQ').onclick=$('losQ').onclick=quit;
$('ovA').onclick=()=>{loc=Object.assign(loc0(),{seen:loc.seen});if(solo){m={q:m.q,ph:'lobby',r:0,left:0,w:[0,0],win:-1};me.sh=[];phase('buy',T.buy)}else{me.rd=false;me.r=0;scan={};if(host)m={q:m.q+1,ph:'lobby',r:0,left:0,w:[0,0],win:-1};send();lobby()}};
/* ===== кнопки ===== */
const press=(id,d,u)=>{const b=$(id);b.addEventListener('pointerdown',e=>{e.preventDefault();b.classList.add('on');try{b.setPointerCapture(e.pointerId)}catch(x){}d()});for(const k of['pointerup','pointercancel'])b.addEventListener(k,()=>{b.classList.remove('on');u&&u()})};
press('bF',()=>{firing=true;fire()},()=>firing=false);press('bR',reload);press('bSw',swap);press('bKit',useKit);press('bFl',useFlash);press('bZ',()=>setZoom(!zoom));$('snd').onclick=()=>{const b=$('snd');b.classList.toggle('off');Snd.mute(b.classList.contains('off'))};
addEventListener('keydown',e=>{if(scr!=='fight'||e.repeat)return;if(e.code==='Space'){e.preventDefault();firing=true;fire()}if(e.code==='KeyR')reload();if(e.code==='KeyQ')swap()});addEventListener('keyup',e=>{if(e.code==='Space')firing=false});
document.addEventListener('contextmenu',e=>e.preventDefault());document.addEventListener('touchmove',e=>{if(!e.target.closest('.pg'))e.preventDefault()},{passive:false});document.addEventListener('dblclick',e=>e.preventDefault());document.addEventListener('visibilitychange',()=>{if(!document.hidden&&camOn){vid.play().catch(()=>{});Snd.on()}});
function size(){fx.k=Math.min(devicePixelRatio||1,2);fx.w=innerWidth;fx.h=innerHeight;fx.width=fx.w*fx.k;fx.height=fx.h*fx.k;Gun.resize()}addEventListener('resize',size);
let lt=0;function loop(t){requestAnimationFrame(loop);const dt=Math.min(.05,(t-lt)/1000||0);lt=t;flow();if(me){if(!solo||scr!=='x')tick();botStep(dt);supplies(dt);if(firing&&W().au)fire();if(scr==='fight'||scr==='end')hud();if(scr==='shop'){const s=Math.max(0,Math.ceil((endsAt-now())/1000));$('shT').textContent=s;if(s<=3&&s!==loop.s&&s>0)Snd.play('tick');loop.s=s}drawFx(dt)}Gun.draw(dt,mo.x,mo.y,mo.v,zoom)}
/* ===== старт ===== */
(async()=>{if(!window.THREE||!window.tf){$('ld').textContent='Не загрузились библиотеки. Проверь интернет и обнови страницу.';return}
  try{Gun.init($('gun'));Gun.hide(true);size()}catch(e){$('ld').textContent='Этот браузер не показывает 3D. Открой игру в Chrome или Safari.';return}
  $('nm').value=name;const h=(location.hash.match(/c(\d{4})/)||[])[1];if(h){$('ci').value=h;$('jn').classList.add('hot')}let b=null;try{b=JSON.parse(sessionStorage.getItem('zames')||'null')}catch(e){}if(b&&!b.h&&!h)$('ci').value=b.c;
  $('load').hidden=true;show('home');Snd.music('lobby');requestAnimationFrame(loop);
  Vision.load('model/yolox-nano.json',()=>{if(scr==='lobby')lobby()}).then(()=>{if(scr==='lobby')lobby()}).catch(e=>{console.error(e);$('err').hidden=false;$('err').textContent='Не загрузилось распознавание. Обнови страницу.'})})();
window.zames={get me(){return me},get op(){return op},get m(){return m},get loc(){return loc},get scr(){return scr},get dets(){return dets},get bot(){return bot},get sup(){return sup},get perf(){return perf},aim,fire,take};

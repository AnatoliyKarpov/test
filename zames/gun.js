/* оружие в руках: свои бластеры, собранные из простых форм */
const Gun=(()=>{
  let rd,sc,cam,root,cur=null,flash,flashL,parts=[],med,kick=0,kv=0,rel=0,relT=1,sway=[0,0],sw=0,next=null,W=1,H=1,models={},spin=0,drone;
  const M=(c,o={})=>new THREE.MeshPhongMaterial({color:c,shininess:70,specular:'#667',...o});
  const mats={};const B=(g,m,w,h,d,x,y,z,r=0)=>{const q=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),m);q.position.set(x,y,z);q.rotation.x=r;g.add(q);return q},C=(g,m,r1,r2,l,x,y,z,s=14)=>{const q=new THREE.Mesh(new THREE.CylinderGeometry(r1,r2,l,s).rotateX(Math.PI/2),m);q.position.set(x,y,z);g.add(q);return q};
  function wedge(g,m,pts,w,x,y,z){const s=new THREE.Shape();pts.forEach((p,i)=>i?s.lineTo(p[0],p[1]):s.moveTo(p[0],p[1]));const e=new THREE.ExtrudeGeometry(s,{depth:w-.02,bevelEnabled:true,bevelSize:.01,bevelThickness:.01,bevelSegments:2});e.translate(0,0,-(w-.02)/2);e.rotateY(Math.PI/2);const q=new THREE.Mesh(e,m);q.position.set(x,y,z);g.add(q);return q}
  /* pts: x вперёд, y вверх */
  function build(){
    const w=M('#eef1f0'),d=M('#20262e'),o=M('#ff6a2b'),b=M('#2f8dff'),gl=new THREE.MeshBasicMaterial({color:'#7dffd0'}),y=M('#ffc72e'),hand=M('#33404c',{shininess:10});Object.assign(mats,{o,gl});
    const grip=(g,z,y0=-.1,m=d)=>{wedge(g,m,[[-.05,0],[.06,0],[.01,-.26],[-.12,-.26]],.09,0,y0,z);const h=new THREE.Mesh(new THREE.SphereGeometry(.1,14,10).scale(.85,1.1,1),hand);h.position.set(.015,y0-.15,z+.05);g.add(h)};
    const mag=(g,m,...a)=>{const q=B(g,m,...a);g.mag=q;q.y0=q.position.y;return q};
    const S={
      p(g){wedge(g,w,[[-.18,0],[.3,0],[.34,.05],[.3,.12],[-.18,.12]],.1,0,-.06,0);B(g,o,.104,.03,.3,0,-.03,-.06);B(g,gl,.11,.022,.12,0,.02,.04);C(g,d,.028,.028,.1,0,0,-.36);B(g,d,.02,.03,.03,0,.075,-.27);B(g,d,.05,.025,.03,0,.075,.13);grip(g,.1);mag(g,o,.07,.05,.09,0,-.37,.16);g.mz=[0,0,-.44]},
      s(g){wedge(g,y,[[-.3,-.02],[.26,-.02],[.36,.04],[.26,.14],[-.3,.12]],.13,0,-.07,0);for(let i=0;i<4;i++)B(g,d,.135,.1,.025,0,-.01,.12-i*.1);C(g,d,.035,.045,.2,0,-.01,-.42);C(g,gl,.05,.05,.03,0,-.01,-.34);grip(g,.17);mag(g,d,.07,.26,.09,0,-.22,-.08);B(g,d,.05,.09,.2,0,-.02,.38);B(g,d,.03,.05,.05,0,.1,-.2);g.mz=[0,-.01,-.54]},
      g(g){C(g,d,.05,.05,.62,-.045,.02,-.36);C(g,d,.05,.05,.62,.045,.02,-.36);wedge(g,o,[[-.2,-.04],[.22,-.04],[.26,.09],[-.2,.12]],.17,0,-.06,.05);g.pump=B(g,w,.2,.1,.22,0,-.05,-.34);B(g,gl,.175,.02,.14,0,.06,.05);grip(g,.22);wedge(g,w,[[-.3,-.12],[0,.02],[0,.12],[-.3,.08]],.1,0,-.08,.25);mag(g,y,.05,.05,.12,.1,-.02,.05);g.mz=[0,.02,-.7]},
      a(g){wedge(g,b,[[-.34,-.05],[.3,-.05],[.42,.02],[.3,.12],[-.34,.12]],.12,0,-.06,0);wedge(g,w,[[-.1,0],[.34,0],[.3,.07],[-.05,.07]],.126,0,-.04,0);C(g,d,.03,.03,.32,0,0,-.52);C(g,d,.045,.045,.09,0,0,-.66,6);B(g,gl,.13,.02,.2,0,.035,.12);grip(g,.16);mag(g,w,.07,.24,.12,0,-.2,-.1,.25);B(g,d,.05,.05,.24,0,.1,-.02);C(g,gl,.022,.022,.02,0,.145,-.05);B(g,d,.06,.1,.06,0,.13,-.05);g.mz=[0,0,-.74]},
      r(g){wedge(g,w,[[-.36,-.05],[.3,-.05],[.36,.03],[.24,.1],[-.36,.12]],.11,0,-.07,.05);B(g,o,.114,.03,.5,0,-.05,.02);C(g,d,.024,.03,.7,0,0,-.62);for(let i=0;i<4;i++)C(g,gl,.036,.036,.02,0,0,-.4-i*.13);C(g,d,.05,.05,.26,0,.13,-.02);C(g,gl,.042,.042,.01,0,.13,-.155);B(g,d,.04,.05,.08,0,.08,0);grip(g,.2);mag(g,d,.07,.12,.12,0,-.15,-.06);g.mz=[0,0,-1]}};
    for(const k in S){const g=new THREE.Group();S[k](g);models[k]=g}
    med=new THREE.Group();B(med,w,.5,.38,.22,0,0,0);B(med,M('#1fb866',{emissive:'#0c5a30'}),.24,.075,.23,0,0,0);B(med,M('#1fb866',{emissive:'#0c5a30'}),.075,.24,.23,0,0,0);B(med,d,.2,.05,.06,0,.22,0);B(med,d,.52,.03,.24,0,.1,0);med.visible=false;med.coin=new THREE.Group();const cn=new THREE.Mesh(new THREE.CylinderGeometry(.22,.22,.06,24).rotateX(Math.PI/2),M('#ffc72e',{emissive:'#6b4600'}));med.coin.add(cn);B(med.coin,M('#8a5a00'),.06,.22,.07,0,0,0);med.coin.visible=false;
    drone=new THREE.Group();const sph=new THREE.Mesh(new THREE.SphereGeometry(.3,24,18).scale(1,.78,1),w);drone.add(sph);const eye=C(drone,d,.17,.17,.12,0,0,.24,24);drone.eye=C(drone,new THREE.MeshBasicMaterial({color:'#2f8dff'}),.1,.1,.03,0,0,.31,24);drone.rot=[];for(const x of[-1,1]){B(drone,d,.3,.05,.08,x*.4,.06,0);const r=new THREE.Group();for(const q of[0,1]){const bl=B(r,o,.42,.015,.05,0,0,0);bl.rotation.y=q*Math.PI/2}r.position.set(x*.56,.14,0);drone.add(r);drone.rot.push(r);C(drone,b,.05,.03,.24,x*.24,-.22,.12)}drone.visible=false;
  }
  const icons={};
  function init(cv){rd=new THREE.WebGLRenderer({canvas:cv,alpha:true,antialias:true});sc=new THREE.Scene();cam=new THREE.PerspectiveCamera(55,1,.05,60);sc.add(new THREE.HemisphereLight('#ffffff','#556070',.95));const l=new THREE.DirectionalLight('#fff4e0',.9);l.position.set(-2,4,3);sc.add(l);build();
    /* картинки для магазина */rd.setPixelRatio(1);rd.setSize(300,150,false);const c2=new THREE.PerspectiveCamera(26,2,.1,20);for(const k in models){const g=models[k];sc.add(g);const bx=new THREE.Box3().setFromObject(g),c=bx.getCenter(new THREE.Vector3()),L=bx.max.z-bx.min.z;c2.position.set(-(L*1.05+.8),c.y+.25,c.z-.35);c2.lookAt(c.x,c.y,c.z);rd.render(sc,c2);icons[k]=cv.toDataURL('image/png');sc.remove(g)}
    root=new THREE.Group();sc.add(root);const gt=(()=>{const c=document.createElement('canvas');c.width=c.height=128;const x=c.getContext('2d');x.translate(64,64);const g=x.createRadialGradient(0,0,2,0,0,62);g.addColorStop(0,'#fff');g.addColorStop(.25,'#fff3b8');g.addColorStop(.5,'#ff9a3aaa');g.addColorStop(1,'#ff6a2b00');x.fillStyle=g;x.beginPath();for(let i=0;i<14;i++){const r=i%2?24:62,a=i*Math.PI/7;x.lineTo(Math.cos(a)*r,Math.sin(a)*r)}x.fill();return new THREE.CanvasTexture(c)})();
    flash=new THREE.Sprite(new THREE.SpriteMaterial({map:gt,blending:THREE.AdditiveBlending,depthWrite:false,transparent:true}));flash.visible=false;root.add(flash);flashL=new THREE.PointLight('#ffb060',0,4);root.add(flashL);sc.add(med,med.coin,drone);
    const pg=new THREE.BoxGeometry(.025,.025,.05),pm=M('#ffc72e');for(let i=0;i<14;i++){const m=new THREE.Mesh(pg,pm);m.visible=false;m.v=[0,0,0];sc.add(m);parts.push(m)}resize();set('p',true)}
  function resize(){W=innerWidth;H=innerHeight;rd.setPixelRatio(Math.min(devicePixelRatio||1,2));rd.setSize(W,H,false);cam.aspect=W/H;cam.updateProjectionMatrix()}
  function set(k,now){if(now){if(cur)root.remove(cur);cur=models[k];root.add(cur);sw=0}else{next=k;sw=1}}
  let fT=0,hideG=false;
  return{init,resize,set,icons,hide(v){hideG=v},
    fire(k){kv+={p:7,s:3.4,g:13,a:4.6,r:15}[k];fT=.055;flash.material.rotation=Math.random()*6;const e=parts.find(p=>!p.visible);if(e){e.visible=true;e.position.set(root.position.x+.05,root.position.y+.05,root.position.z);e.v=[1.2+Math.random(),1.6+Math.random(),.6];e.t=.7}},
    reload(t){rel=relT=t},
    /* предмет поверх настоящей вещи; x,y в долях экрана */
    item(kind,x,y,s,prog){med.visible=kind==='med';med.coin.visible=kind==='coin';const o=kind==='med'?med:med.coin;if(!kind)return;const d=3.2,h=2*Math.tan(cam.fov*Math.PI/360)*d,q=clamp01(s)*1.1+.45;o.position.set((x-.5)*h*cam.aspect,(.5-y)*h+Math.sin(performance.now()/300)*.04,-d);o.rotation.y=performance.now()/600;o.scale.setScalar(q*(1+prog*.25))},
    drone(d){drone.visible=!!d;if(!d)return;const z=3.6/d.s,h=2*Math.tan(cam.fov*Math.PI/360)*z;drone.position.set((d.x-.5)*h*cam.aspect,(.5-d.y)*h,-z);drone.rotation.set(d.hurt*.6*Math.sin(d.hurt*40),-(d.x-.5)*.7+Math.sin(performance.now()/900)*.2,d.vx*.8);drone.eye.material.color.set(d.charge>.01?(Math.sin(d.charge*50)>0?'#ff3a2b':'#ffd23a'):'#2f8dff');drone.rot.forEach((r,i)=>r.rotation.y+=i?.9:-.9)},
    draw(dt,mx,my,mv,zoom){
      kv+=(-kick*190-kv*17)*dt;kick+=kv*dt;if(sw>0&&next){sw-=dt*5;if(sw<=.5&&cur!==models[next]){root.remove(cur);cur=models[next];root.add(cur)}if(sw<=0){sw=0;next=null}}rel=Math.max(0,rel-dt);
      sway[0]+=(-mx*1.6-sway[0])*Math.min(1,dt*9);sway[1]+=(my*1.6-sway[1])*Math.min(1,dt*9);const t=performance.now()/1000,u=rel>0?1-rel/relT:1,dip=rel>0?Math.sin(Math.min(1,u*1.05)*Math.PI):0,sd=Math.sin(Math.min(1,sw)*Math.PI),port=W<H,bx=port?.17:.42;
      root.position.set(bx+clamp(sway[0],-.12,.12)+Math.sin(t*1.3)*.006+Math.sin(t*9)*.012*mv,-.31+clamp(sway[1],-.1,.1)+Math.cos(t*2)*.006+Math.abs(Math.cos(t*9))*.014*mv-dip*.12-sd*.5+(zoom?-.6:0),-1.32+kick*.16);root.rotation.set(kick*.3+dip*.5-sd*.6,.1+dip*.35,dip*.55);root.visible=!hideG;
      if(cur.mag){cur.mag.visible=!(rel>0&&u>.25&&u<.55);cur.mag.position.y=cur.mag.y0-(rel>0&&u<.7?Math.abs(Math.sin(u/.7*Math.PI))*.3:0)}if(cur.pump)cur.pump.position.z=-.34+Math.max(0,kick)*.2;
      fT-=dt;const f=fT>0;flash.visible=f&&!zoom;flashL.intensity=f?3:0;if(cur.mz){flash.position.set(...cur.mz);flashL.position.set(...cur.mz)}flash.scale.setScalar(cur===models.g||cur===models.r?.75:.45);
      for(const p of parts)if(p.visible){p.t-=dt;p.v[1]-=7*dt;p.position.x+=p.v[0]*dt;p.position.y+=p.v[1]*dt;p.position.z+=p.v[2]*dt;p.rotation.x+=dt*14;p.rotation.z+=dt*9;if(p.t<0)p.visible=false}
      rd.render(sc,cam)}};
})();
const clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),clamp01=v=>clamp(v,0,1),rnd=(a,b)=>a+Math.random()*(b-a);

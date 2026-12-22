/* зрение: YOLOX-nano (Megvii, Apache-2.0) на tfjs. Кадр никуда не отправляется. */
const COCO='person,bicycle,car,motorcycle,airplane,bus,train,truck,boat,traffic light,fire hydrant,stop sign,parking meter,bench,bird,cat,dog,horse,sheep,cow,elephant,bear,zebra,giraffe,backpack,umbrella,handbag,tie,suitcase,frisbee,skis,snowboard,sports ball,kite,baseball bat,baseball glove,skateboard,surfboard,tennis racket,bottle,wine glass,cup,fork,knife,spoon,bowl,banana,apple,sandwich,orange,broccoli,carrot,hot dog,pizza,donut,cake,chair,couch,potted plant,bed,dining table,toilet,tv,laptop,mouse,remote,keyboard,cell phone,microwave,oven,toaster,sink,refrigerator,book,clock,vase,scissors,teddy bear,hair drier,toothbrush'.split(',');
const Vision=(()=>{
  let ops,K={},last={},ready=false;const IW=256,IH=448,cv=document.createElement('canvas');cv.width=IW;cv.height=IH;const cx=cv.getContext('2d',{willReadFrequently:false});
  const f16=u=>{const s=u>>15?-1:1,e=u>>10&31,f=u&1023;return e?s*2**(e-15)*(1+f/1024):s*2**-14*f/1024};
  async function load(url,prog){
    const r=await fetch(url);if(!r.ok)throw Error('model '+r.status);const m=await r.json(),bin=atob(m.w),n=bin.length/2,F=new Float32Array(n);for(let i=0;i<n;i++)F[i]=f16(bin.charCodeAt(i*2)|bin.charCodeAt(i*2+1)<<8);
    if(!await tf.setBackend('webgl').catch(()=>false))await tf.setBackend('cpu');await tf.ready();ops=m.ops;const use={};ops.forEach((o,i)=>{for(const k of o[0]==='k'?o[1]:o[0]==='m'||o[0]==='a'?[o[1],o[2]]:[o[1]])use[k]=i});last=use;
    ops.forEach((o,i)=>{if(o[0]==='c'){const t=q=>tf.tensor(F.subarray(q[0],q[0]+q[1].reduce((a,b)=>a*b,1)),q[1]);K[i]=[t(o[3]),t(o[4])]}});ready=true;prog&&prog();await detect(cv)}
  const OUT=['1066','1108','1150'];
  function run(px){return tf.tidy(()=>{
    const x=px.toFloat().reverse(2).expandDims(0),e=tf.spaceToDepth?0:0,H=IH,W=IW;
    /* focus: четыре прореженных копии кадра */const s=(a,b)=>tf.stridedSlice(x,[0,a,b,0],[1,H,W,3],[1,2,2,1]),V={in:tf.concat([s(0,0),s(1,0),s(0,1),s(1,1)],3)};
    ops.forEach((o,i)=>{let y,n;switch(o[0]){case'c':{const[k,b]=K[i];y=(o[6]?tf.depthwiseConv2d:tf.conv2d)(o[5]===2?V[o[1]].pad([[0,0],[k.shape[0]>>1,k.shape[0]>>1],[k.shape[1]>>1,k.shape[1]>>1],[0,0]]):V[o[1]],k,o[5],o[5]===2?'valid':'same').add(b);n=o[2];break}case's':y=V[o[1]].sigmoid();n=o[2];break;case'm':y=V[o[1]].mul(V[o[2]]);n=o[3];break;case'a':y=V[o[1]].add(V[o[2]]);n=o[3];break;case'k':y=tf.concat(o[1].map(k=>V[k]),3);n=o[2];break;case'p':y=tf.maxPool(V[o[1]],o[3],1,'same');n=o[2];break;case'r':y=tf.image.resizeNearestNeighbor(V[o[1]],[V[o[1]].shape[1]*2,V[o[1]].shape[2]*2]);n=o[2]}V[n]=y});
    return tf.concat(OUT.map(k=>V[k].reshape([-1,85])),0)})}
  let busy=false;
  /* src: video/canvas; crop: какая часть кадра сейчас на экране, в пикселях источника */
  async function detect(src,crop,min=.32){
    if(!ready||busy)return null;busy=true;let px,out;try{
      const w=src.videoWidth||src.width,h=src.videoHeight||src.height,c=crop||[0,0,w,h];const k=Math.min(IW/c[2],IH/c[3]),dw=c[2]*k,dh=c[3]*k,ox=(IW-dw)/2,oy=(IH-dh)/2;cx.fillStyle='#727272';cx.fillRect(0,0,IW,IH);cx.drawImage(src,c[0],c[1],c[2],c[3],ox,oy,dw,dh);
      px=tf.browser.fromPixels(cv);out=run(px);const d=await out.data(),B=[];let i=0;
      for(const s of[8,16,32])for(let y=0;y<IH/s;y++)for(let x=0;x<IW/s;x++,i+=85){const ob=d[i+4];if(ob<min)continue;let b=0,q=0;for(let j=5;j<85;j++)if(d[i+j]>q){q=d[i+j];b=j-5}const p=ob*q;if(p<min)continue;const X=(d[i]+x)*s,Y=(d[i+1]+y)*s,w=Math.exp(d[i+2])*s,h=Math.exp(d[i+3])*s;B.push({c:COCO[b],p,x:(X-w/2-ox)/dw,y:(Y-h/2-oy)/dh,w:w/dw,h:h/dh})}
      B.sort((a,b)=>b.p-a.p);const R=[];for(const a of B){if(R.length>24)break;if(!R.some(r=>{if(r.c!==a.c)return false;const iw=Math.min(a.x+a.w,r.x+r.w)-Math.max(a.x,r.x),ih=Math.min(a.y+a.h,r.y+r.h)-Math.max(a.y,r.y);return iw>0&&ih>0&&iw*ih/(a.w*a.h+r.w*r.h-iw*ih)>.45}))R.push(a)}
      return R;
    }finally{px&&px.dispose();out&&out.dispose();busy=false}}
  return{load,detect,get ready(){return ready},get busy(){return busy}};
})();

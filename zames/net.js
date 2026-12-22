/* связь. Обе стороны просто держат друг у друга свежую копию своего состояния,
   поэтому потерянное сообщение ничего не ломает: следующее его догонит. */
const Net=(()=>{
  const inside=!!(window.claude&&window.claude.use);let cb={},st=null,close=()=>{},push=()=>{},timer=null,lastRx=0,on=false;
  const rx=s=>{if(s&&typeof s==='object'&&s.v===1){lastRx=performance.now();if(!on){on=true;cb.link&&cb.link(true)}cb.state&&cb.state(s)}};
  function script(u){return new Promise((y,n)=>{const s=document.createElement('script');s.src=u;s.onload=y;s.onerror=()=>n(Error('load'));document.head.append(s)})}
  /* общая комната страницы, код отделяет одну пару игроков от другой: гостям отдельные комнаты могут быть закрыты */
  async function viaRoom(code,host){const r=await window.claude.use('room');if(!r)throw Error('noroom');let seen=null;
    const un=r.onPeers(({peers})=>{const o=peers.filter(p=>!p.sameTab&&p.kind==='viewer'&&p.presence&&p.presence.c===code&&p.presence.s&&p.presence.s.host!==host);if(!o.length)return;o.sort((a,b)=>b.updatedAt-a.updatedAt);if(o[0].presence!==seen){seen=o[0].presence;rx(seen.s)}},e=>cb.fail&&cb.fail('Claude закрыл связь ('+(e&&e.code)+'). Проверь вход в аккаунт и обнови страницу.'));
    let beat=0;push=()=>{r.presence({c:code,s:st,b:++beat}).catch(e=>{if(e&&!['upstream_error','rate_limited'].includes(e.code))cb.fail&&cb.fail('Не отправляется: '+(e.code||e.message))})};close=()=>{un();r.presence({c:null,s:null,b:null}).catch(()=>{})}}
  async function viaPeer(code,host){if(!window.Peer)await script('https://cdn.jsdelivr.net/npm/peerjs@1.5.4/dist/peerjs.min.js');const id='zames-kv-'+code;let conn=null,dead=false;
    await new Promise((y,n)=>{const p=new Peer(host?id:undefined);const wire=c=>{c.on('open',()=>{conn=c;push()});c.on('data',rx);c.on('close',()=>{if(conn===c)conn=null})};let go=()=>{};
      p.on('open',()=>{y();if(!host){go=()=>{if(dead||conn&&conn.open)return;if(p.disconnected)p.reconnect();else wire(p.connect(id,{reliable:true}))};go();setInterval(go,3500)}});p.on('connection',wire);p.on('disconnected',()=>{if(!dead)setTimeout(()=>{try{p.reconnect()}catch(e){}},1500)});
      p.on('error',e=>{if(e.type==='unavailable-id')n(Error('busy'));else if(e.type!=='peer-unavailable')n(e)});push=()=>{if(conn&&conn.open)conn.send(st)};close=()=>{dead=true;p.destroy()}})}
  return{inside,async start(code,host,c){cb=c;on=false;lastRx=0;await(inside?viaRoom:viaPeer)(code,host);timer=setInterval(()=>{push();if(on&&performance.now()-lastRx>6000){on=false;cb.link&&cb.link(false)}},400)},
    set(s){st=JSON.parse(JSON.stringify(s));push()},stop(){clearInterval(timer);close();push=()=>{};close=()=>{};on=false},get on(){return on}}
})();

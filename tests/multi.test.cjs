const {test}=require('node:test')
const assert=require('node:assert/strict')
const {once}=require('node:events')
const net=require('node:net')
const {WebSocket}=require('ws')
const {application}=require('../dist/server')
const {Game}=require('../dist/game')
const {rules}=require('../dist/config')
const {clear,blocked}=require('../dist/maze')
const sleep=n=>new Promise(r=>setTimeout(r,n))
const axes={dx:0,dz:0,yaw:0,pitch:0,crouch:false,light:false,run:false,help:false}

test('multiple real WS clients, isolated rooms, authoritative frames and results', {timeout:28000}, async t=>{
 const fs=require('node:fs')
 const root=fs.mkdtempSync(require('node:path').join(require('node:os').tmpdir(),'tll-http-'))
 for(const ext of ['html','wasm','pck','js'])fs.writeFileSync(root+'/index.'+ext,'MIME probe')
 const {http,ws,rooms}=application(root)
 const pipe=process.env.TEST_PIPE==='1'
 const path='\\\\.\\pipe\\last-light-'+process.pid
 if(pipe)http.listen(path)
 else http.listen(0,'127.0.0.1')
 await once(http,'listening')
 t.after(()=>{
   for(const p of ws.clients)p.terminate()
   http.close()
   for(const ext of ['html','wasm','pck','js'])fs.unlinkSync(root+'/index.'+ext)
   fs.rmdirSync(root)
 })
 const port=pipe?3000:http.address().port
 const response=await fetchHealth()
 async function fetchHealth(){
  const url='http://127.0.0.1:'+port+'/health'
  return new Promise((resolve,reject)=>require('http').get(url,pipe?{socketPath:path}:{},r=>{
   let data='';r.on('data',c=>data+=c);r.on('end',()=>resolve(JSON.parse(data)))
  }).on('error',reject))
 }
 assert.equal(response.ok,true)
 assert.equal(response.web,true)
 for(const [file,mime] of [['/','text/html'],['/index.wasm','application/wasm'],['/index.pck','application/octet-stream']]){
   await new Promise((resolve,reject)=>require('http').get('http://127.0.0.1:'+port+file,pipe?{socketPath:path}:{},r=>{
     r.resume()
     if(r.statusCode===200&&r.headers['content-type'].startsWith(mime))resolve()
     else reject(Error('Bad MIME for '+file))
   }).on('error',reject))
 }
 async function connect(){
  const sock=new WebSocket('ws://127.0.0.1:'+port+'/ws',pipe?{createConnection:()=>net.connect(path)}:{})
  const queue=[]
  sock.on('message',b=>queue.push(JSON.parse(b)))
  async function wait(type,pred=()=>true,limit=2500){
   const start=Date.now()
   while(Date.now()-start<limit){
    const n=queue.findIndex(v=>v.type===type&&pred(v))
    if(n>=0)return queue.splice(n,1)[0]
    await sleep(10)
   }
   throw Error('timeout '+type+' '+JSON.stringify(queue.slice(-1)).slice(0,400))
  }
  const id=(await wait('hello')).id
  return {sock,wait,id,queue,send:(type,data={})=>sock.send(JSON.stringify({type,...data}))}
 }
 const [a,b,c,d,e,f]=await Promise.all(Array.from({length:6},connect))
 a.send('create',{name:'Ana'})
 const code=(await a.wait('room')).code
 assert.match(code,/^[A-Z0-9]{6}$/)
 f.send('create',{name:'Other'})
 const outside=(await f.wait('room')).code
 assert.notEqual(outside,code)
 b.send('join',{code:'!!!!!!',name:'B'})
 assert.match((await b.wait('error')).message,/ditemukan/)
 b.send('join',{code,name:'ana'})
 assert.match((await b.wait('error')).message,/dipakai/)
 for(const [i,p] of [b,c,d].entries()){
  p.send('join',{code,name:'Guest'+i});await p.wait('room')
 }
 e.send('join',{code,name:'Five'})
 assert.match((await e.wait('error')).message,/penuh/)
 a.send('start');await a.wait('error')
 b.send('start');await b.wait('error')
 a.sock.close()
 await b.wait('room',r=>r.host===b.id&&r.members[0].ready)
 d.send('leave');await d.wait('left')
 c.send('ready');await b.wait('room',r=>r.members.length===2&&r.members[1].ready)
 b.send('start')
 const now=performance.now()
 await c.wait('room',r=>r.countdown===5)
 e.send('join',{code,name:'Late'});await e.wait('error')
 const initial=await b.wait('frame',()=>true,6600)
 assert.ok(performance.now()-now>=4900)
 assert.deepEqual(initial,await c.wait('frame'))
 assert.equal(initial.monsters.length,4)
 b.send('input',{...axes,dx:999})
 assert.match((await b.wait('error')).message,/Input/)
 b.send('input',{...axes,dz:-1,x:9000,hp:9000})
 const move=await b.wait('frame',v=>v.players[0].z<5.6)
 const same=await c.wait('frame',v=>v.time===move.time)
 assert.deepEqual(move,same)
 assert.equal(move.players[0].hp,3);assert.equal(move.players[0].x,0)
 assert.notDeepEqual(move.monsters,initial.monsters)
 assert.ok(!f.queue.some(v=>v.type==='frame'||v.code===code))
 t.diagnostic('6 sockets, 2 rooms, host transfer, rejection checks, 5s countdown and identical moving snapshots')
 // Deterministic combat fixture set only from this process, never accepted over the network.
 const g=rooms.all.get(code).game
 const [one,two]=g.players
 Object.assign(one,{x:0,z:6});Object.assign(two,{x:0,z:4.4,hp:3})
 for(let i=0;i<3;i++){
  b.send('input',{...axes,action:'shoot'})
  await c.wait('frame',v=>v.players[1].hp===2-i)
  await sleep(220)
 }
 assert.equal(two.hp,0);assert.equal(one.ammo,2);g.monsters=[]
 c.send('input',{...axes,action:'shoot',dz:1})
 await sleep(150)
 assert.equal(two.ammo,5);assert.equal(two.z,4.4)
 let start=performance.now()
 const hold=setInterval(()=>b.send('input',{...axes,help:true}),80)
 try{
  await sleep(4900);assert.equal(two.hp,0)
  const end=await c.wait('result')
  assert.ok(performance.now()-start>=5000)
  assert.deepEqual(end,await b.wait('result'))
  assert.equal(end.victory,true);assert.equal(end.revives,1);assert.equal(two.hp,1)
 }finally{clearInterval(hold)}
 b.send('lobby');await b.wait('room',r=>r.phase==='lobby'&&r.members.length===2&&!r.members[1].ready)
 const room=rooms.all.get(code)
 room.game=new Game(room.members);room.phase='playing'
 room.game.players.forEach(p=>p.damage())
 room.game.players.forEach(p=>{p.damage();p.damage()})
 const defeat=await c.wait('result')
 assert.equal(defeat.victory,false);assert.deepEqual(defeat,await b.wait('result'))
 for(const p of [b,c,d,e,f])p.sock.close()
 await sleep(180);assert.equal(rooms.all.size,0)
 t.diagnostic('friendly fire, downed lock, real-time revive, victory, defeat, room cleanup')
})

test('rules: collision, line of sight, heal interruption, 4.9 vs 5 seconds',()=>{
 const game=new Game(['a','b','c'].map(id=>({id,name:id,ready:true})))
 assert.equal(game.monsters.length,6)
 const [a,b,c]=game.players
 game.monsters=[]
 Object.assign(a,{x:1.5,z:-5});Object.assign(b,{x:3.5,z:-5,hp:0});Object.assign(c,{x:0,z:-5})
 assert.equal(clear(a,b),false)
 function advance(n){for(let i=0;i<n;i++){
  a.receive({...axes,help:true});c.receive({...axes,help:true});game.tick(.05)
 }}
 advance(101);assert.equal(b.hp,0)
 b.x=0;b.z=-4
 advance(98);assert.equal(b.hp,0)
 a.damage();c.damage();advance(4);assert.equal(b.hp,0)
 a.receive({...axes});c.receive({...axes});a.hp=c.hp=3
 advance(98);assert.equal(b.hp,0)
 advance(2);assert.equal(b.hp,1)
 assert.ok(game.result().victory)
 b.x=3.5;b.z=-5;assert.equal(game.result(),null)
 b.x=0;b.z=7;assert.equal(game.result(),null)
 for(let i=0;i<50;i++){a.receive({...axes,dx:1,run:true});game.tick(.05)}
 assert.ok(!blocked(a)&&a.x<2)
})
test('monster damage, fake death, permanent kill, ammo and reload',()=>{
 const game=new Game([{id:'a',name:'A',ready:true}]), p=game.players[0]
 assert.equal(game.monsters.length,2)
 const m=game.monsters[0];game.monsters=[m];m.x=0;m.z=-4
 const old=rules.feign;rules.feign=1
 try{
  for(let i=0;i<2;i++){
   p.receive({...axes,yaw:Math.atan2(p.x-m.x,p.z-m.z)})
   game.action(p,'shoot');assert.equal(m.state,'dodge')
   for(let k=0;k<5;k++)game.tick(.05)
  }
  for(let k=0;k<11;k++)game.tick(.05)
  assert.equal(m.state,'prone')
  p.receive({...axes,yaw:Math.atan2(p.x-m.x,p.z-m.z),pitch:Math.atan2(.31-1.64,Math.hypot(p.x-m.x,p.z-m.z))})
  game.action(p,'shoot')
  assert.equal(m.hp,0);assert.equal(game.result().killed,1)
  for(let i=0;i<4;i++){game.tick(.2);game.action(p,'shoot')}
  assert.equal(p.shots,5)
  game.action(p,'reload');game.tick(2.49);assert.equal(p.ammo,0)
  game.tick(.01);assert.equal(p.ammo,5)
 }finally{rules.feign=old}
})

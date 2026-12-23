const {test}=require('node:test')
const assert=require('node:assert/strict')
const {Game}=require('../dist/game')
const {clear,dist,blocked,maze}=require('../dist/maze')
const create=n=>new Game(Array.from({length:n},(_,i)=>({id:'p'+i,name:'P'+i,ready:true})))
test('spawns, pursuit around the hedge and across both wings',()=>{
 for(let n=1;n<=4;n++){
  const g=create(n)
  assert.equal(g.monsters.length,n*2)
  for(const a of g.players){
   assert.equal(blocked(a),false)
   for(const b of g.players)if(a!==b)assert.equal(clear(a,b),false)
   for(const m of g.monsters)assert.ok(!blocked(m)&&dist(m,a)>4)
  }
 }
 for(const [x,z] of [[4,-4.9],[-4,-16],...maze.spawns]){
  const g=create(1),m=g.monsters[0],p=g.players[0]
  Object.assign(p,{x,z});p.input.light=false
  Object.assign(m,{x:0,z:-10});g.monsters=[m]
  m.hear(p,160)
  for(let i=0;i<1200&&p.hp;i++){
   g.tick(.05)
   assert.ok(!blocked(m,.30))
  }
  assert.equal(p.hp,0)
 }
})
test('dark pocket, visible entrance, outward beam and spray geometry',()=>{
 const g=create(1),m=g.monsters[0],p=g.players[0]
 Object.assign(p,{x:4,z:-4.85});p.input.light=false
 Object.assign(m,{x:0,z:-10});g.monsters=[m]
 for(let i=0;i<160;i++)g.tick(.05)
 assert.ok(m.z>1&&p.hp===3)
 p.input.light=true;p.input.yaw=Math.atan2(4,-4.25)
 g.tick(.05);assert.ok(['check','chase'].includes(m.state))
 Object.assign(p,{x:2.6,z:-3});p.input.light=false
 Object.assign(m,{x:1,z:-3})
 g.tick(.05);assert.equal(m.state,'chase')
 p.input.yaw=0;g.action(p,'left')
 const arrow=g.frame().events.find(e=>e.arrow).arrow
 assert.deepEqual(arrow,[2.6,1.64,-4,0,1,-1])
})
test('healing requires proximity, sight and continuous X, one helper per target',()=>{
 const g=create(3),[a,b,c]=g.players
 g.monsters=[]
 Object.assign(a,{x:0,z:2});Object.assign(b,{x:0,z:1,hp:0});Object.assign(c,{x:1,z:2})
 function hold(n,pressed=true){
  for(let k=0;k<n;k++){
   for(const p of [a,c])p.receive({...p.input,help:pressed})
   g.tick(.05)
  }
 }
 hold(60);hold(1,false);hold(60)
 assert.equal(b.hp,0)
 b.z=-4;hold(5);b.z=1;hold(99)
 assert.equal(b.hp,0)
 hold(1);assert.equal(b.hp,1)
 hold(1,false);hold(100);assert.equal(b.hp,2)
 assert.equal(g.result().revives,1)
})

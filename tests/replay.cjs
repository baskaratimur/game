// Generate actual server packets for a Godot renderer smoke test without transport.
const {Game}=require('../dist/game')
const members=[{id:'a',name:'Raka',ready:true},{id:'b',name:'Dian',ready:true}]
const g=new Game(members)
const packets=[{type:'room',members,code:'ABC123',host:'a',phase:'lobby'}]
packets.push({...packets[0],phase:'playing'})
g.players[1].x=-.9;g.players[1].z=2;g.players[1].input.yaw=Math.PI
g.monsters[0].z=-1
g.monsters[0].yaw=Math.PI
g.players[1].input.crouch=true
g.players[1].input.light=false
g.tick(.05)
packets.push(g.frame())
g.action(g.players[1],'shoot')
g.tick(.05);packets.push(g.frame())
g.players.forEach(p=>p.hp=0)
packets.push(g.result())
require('fs').mkdirSync('.local',{recursive:true})
require('fs').writeFileSync('.local/packets.json',JSON.stringify(packets))

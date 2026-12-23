import {rules as R} from './config'
import {clear,dir,dist,shift,wall} from './maze'
import {Player} from './player'
import {Monster} from './monster'

export type Member={id:string,name:string,ready:boolean}
export class Game {
  players:Player[]
  monsters:Monster[]
  elapsed=0
  events:object[]=[]
  private roster:Player[]
  constructor(members:Member[]){
    this.players=members.map((m,i)=>new Player(m.id,m.name,i))
    this.roster=[...this.players]
    this.monsters=Array.from({length:R.counts[members.length-1]},(_,i)=>new Monster('m'+i,i))
  }
  sound(id:string,sound:string){this.events.push({id,sound})}
  noise(p:Player,r:number){for(const m of this.monsters)m.hear(p,r)}
  action(p:Player,act:string){
    if(!p.hp)return
    if(act==='reload'){
      if(!p.reload&&p.ammo<R.mag){p.reload=R.reload;this.sound(p.id,'metal')}
      return
    }
    const {pitch,yaw,crouch}=p.input,eye=crouch?1.08:1.64
    const flat=dir(yaw),dy=Math.sin(pitch),cos=Math.cos(pitch)
    const d={x:flat.x*cos,z:flat.z*cos}
    if(act==='left'||act==='right'){
      if(p.sprayDelay>0)return
      const {t,nx,nz}=wall(p,d,2)
      const y=eye+t*dy
      if((nx||nz)&&y>0&&y<4.3){
        const {x,z}=shift(p,d,t)
        this.events.push({id:p.id,sound:'spray',arrow:[x,y,z,nx,nz,act==='right'?1:-1]})
        p.sprayDelay=.45;this.noise(p,8)
      }
      return
    }
    if(act!=='shoot'||p.reload||p.delay>1e-6||!p.ammo)return
    p.delay=R.delay;p.shots++;p.ammo--;this.sound(p.id,'shot');this.noise(p,32)
    let best=wall(p,d,50).t
    let victim:Player|Monster|undefined
    // Evaluate a chain of spheres along each capsule, including the prone axis.
    for(const other of [...this.players,...this.monsters]){
      if(p===other||!other.hp)continue
      const monster=other instanceof Monster
      const pose=monster?other.pose:0, angle=pose*Math.PI/2
      const r=monster?.35:.32, height=monster?2.17:other.input.crouch?1.27:1.8
      const center=height/2*(1-pose)+.31*pose
      const axis=dir(monster?other.yaw:0)
      for(let i=-6;i<=6;i++){
        const u=(height/2-r)*i/6
        const x=other.x-p.x-axis.x*Math.sin(angle)*u
        const z=other.z-p.z-axis.z*Math.sin(angle)*u
        const y=center-eye+u*Math.cos(angle)
        const dot=x*d.x+y*dy+z*d.z
        const h=r*r-(x*x+y*y+z*z-dot*dot)
        if(h<0||dot<0)continue
        const t=Math.max(0,dot-Math.sqrt(h))
        if(t<best){best=t;victim=other}
      }
    }
    if(victim instanceof Monster){
      p.hits++;victim.hit(p,this.players,this.monsters)
      this.sound(victim.id,victim.hp?'snap':'fall')
      this.events.push({id:p.id,confirm:true})
    }else if(victim)victim.damage()
  }
  private assist(dt:number){
    const busy=new Set<string>()
    for(const a of this.players){
      const valid=(b:Player)=>a!==b&&b.hp<3&&!busy.has(b.id)&&dist(a,b)<=R.range&&clear(a,b)
      const b=this.players.find(b=>b.id===a.target&&valid(b))||
        this.players.filter(valid).sort((b,c)=>b.hp-c.hp||dist(a,b)-dist(a,c))[0]
      if(!a.hp||!a.input.help||!b||a.interrupted){a.target='';a.help=0;continue}
      if(a.target!==b.id){a.target=b.id;a.help=0}
      busy.add(b.id)
      // Only credit the fraction of the first server tick after X was pressed.
      a.help+=a.pressedAt===undefined?dt:Math.min(dt,(performance.now()-a.pressedAt)/1000)
      a.pressedAt=undefined
      if(a.help+1e-8>=R.help){
        if(!b.hp)a.revives++
        b.hp++;a.target='';a.help=0;a.interrupted=true
      }
    }
  }
  tick(dt:number){
    this.elapsed+=dt
    for(const p of this.players)if(p.move(dt)){
      this.sound(p.id,'shoe')
      if(!p.input.crouch)this.noise(p,p.input.run?13:3.4)
    }
    for(const m of this.monsters)m.tick(dt,this.players,s=>this.sound(m.id,s))
    this.assist(dt)
  }
  result(){
    const lost=this.players.every(p=>!p.hp)
    if(!lost&&(this.monsters.some(m=>m.hp)||!this.players.every(a=>a.hp&&
      this.players.every(b=>dist(a,b)<=R.gather&&clear(a,b)))))return null
    const shots=this.roster.reduce((s,p)=>s+p.shots,0)
    const hits=this.roster.reduce((s,p)=>s+p.hits,0)
    return {type:'result',victory:!lost,killed:this.monsters.filter(m=>!m.hp).length,
      players:this.roster.map(p=>({name:p.name,kills:p.kills})),shots,
      accuracy:shots?Math.round(100*hits/shots):0,revives:this.roster.reduce((s,p)=>s+p.revives,0),
      seconds:Math.floor(this.elapsed)}
  }
  frame(){
    return {type:'frame',time:this.elapsed,players:this.players.map(p=>p.view()),
      monsters:this.monsters.map(m=>m.view()),events:this.events.splice(0)}
  }
}

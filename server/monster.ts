import {rules as R} from './config'
import {blocked,clear,dir,dist,maze,pocket,point,Point,shift,slide,waypoint} from './maze'
import {Player} from './player'

type State='patrol'|'listen'|'check'|'chase'|'windup'|'dodge'|'fall'|'prone'|'rise'|'dead'
export class Monster {
  hp=3; state:State='patrol'; x:number; z:number; yaw=0; speed=0; pose=0
  private path:Point[]; private end=0; private timer=0; private cooldown=0
  private memory:Point; private victim=''; private landing:Point; private previous=point(Infinity,Infinity)
  private feigned=false; private stride=0; private turn=1
  constructor(public id:string,index:number){
    const [x,z,u,v]=maze.routes[index]
    this.path=[point(x,z),point(u,v)]
    const start=shift(this.path[0],point(u-x,v-z),.36+Math.random()*.18)
    this.x=start.x; this.z=start.z
    this.memory=start;this.landing=start
  }
  view(){
    const {id,x,z,yaw,state,hp,speed,pose}=this
    return {id,x,z,yaw,state,hp,speed,pose}
  }
  hear(p:Point,range:number){
    if(!['patrol','listen','check'].includes(this.state))return
    if(dist(this,p)<=range*(clear(this,p)?1:.54)){
      this.memory=point(p.x,p.z);this.state='check'
    }
  }
  hit(p:Player,players:Player[],monsters:Monster[]){
    if(!this.hp)return
    if(--this.hp===0){this.state='dead';this.speed=0;p.kills++;return}
    this.state='dodge'; this.memory=point(p.x,p.z); this.landing=point(this.x,this.z)
    const angle=Math.atan2(p.x-this.x,p.z-this.z), side=Math.random()<.5?1:-1
    const choices=this.hp===1?[.38*side,-.38*side,1.57,-1.57,Math.PI]:[1.57*side,-1.57*side,Math.PI]
    for(const offset of [...choices,...Array.from({length:12},(_,i)=>i*Math.PI/6)]){
      const len=choices.includes(offset)?(this.hp===1?1.6:1.32):.86
      const q=shift(this,point(Math.sin(angle+offset),Math.cos(angle+offset)),len)
      if(blocked(q,.4)||pocket(q)||!clear(this,q,.34)||dist(q,this.previous)<.43)continue
      if(monsters.some(m=>m!==this&&m.hp&&dist(m,q)<.75))continue
      if(players.some(a=>dist(q,a)<.88 || [0.25,.5,.75].some(t=>dist(a,shift(this,point(q.x-this.x,q.z-this.z),t))<.58)))continue
      this.previous=point(this.x,this.z); this.landing=q;break
    }
  }
  private lit(p:Player){
    if(!p.input.light||dist(this,p)>15)return false
    for(let k=2;k<=R.light;k+=2){
      const y=(p.input.crouch?1.08:1.64)+k*Math.sin(p.input.pitch)
      const q=shift(p,dir(p.input.yaw),k*Math.cos(p.input.pitch))
      if(!clear(p,q)||y<0||y>4.3)break
      if(dist(this,q)<5&&clear(this,q))return true
    }
    return false
  }
  tick(dt:number,players:Player[],sound:(id:string)=>void){
    if(!this.hp)return
    this.timer-=dt;this.cooldown-=dt;this.speed=0
    const live=players.filter(p=>p.hp).sort((a,b)=>dist(this,a)-dist(this,b))
    if(!live.length)return
    const near=live[0], mult=this.hp===1?R.wounded:1
    if(this.state==='dodge'){
      const d=dist(this,this.landing),s=Math.min(1,dt*9*mult/Math.max(d,.00001))
      this.x+=(this.landing.x-this.x)*s;this.z+=(this.landing.z-this.z)*s
      if(s===1){
        this.cooldown=R.landing;this.state='check'
        if(this.hp===1&&!this.feigned&&Math.random()<R.feign){
          this.feigned=true;this.state='fall';sound('fall')
          for(let i=0;i<12;i++){
            const a=this.yaw+i*Math.PI/12
            if([1,-1].every(k=>!blocked(shift(this,dir(a),k*.92),.36))){this.yaw=a;break}
          }
        }
      }
      return
    }
    if(this.state==='fall'){
      this.pose=Math.min(1,this.pose+dt/.42)
      if(this.pose===1){this.state='prone';this.timer=R.minWait+Math.random()*(R.maxWait-R.minWait)}
      return
    }
    if(this.state==='prone'){
      if(this.timer<=0||dist(this,near)<=R.wake){
        this.state='rise';sound('snap');this.timer=.54
        if(dist(this,near)<=R.wake&&clear(this,near)){
          this.victim=near.id;this.memory=point(near.x,near.z)
        }
      }
      return
    }
    if(this.state==='rise'){
      this.pose=Math.max(0,1-(1-this.timer/.54)**3)
      if(!this.pose)this.state='check'
      return
    }
    if(this.state==='windup'){
      if(this.timer<=0){
        const p=live.find(a=>a.id===this.victim)
        if(p&&dist(this,p)<=R.strike+.23&&clear(this,p))p.damage()
        this.cooldown=R.recover;this.state='check'
      }
      return
    }
    const target=live.find(p=>dist(this,p)<=(p.input.light?11:p.id===this.victim?7:2)&&clear(this,p))
    if(target){
      this.state='chase';this.victim=target.id;this.memory=point(target.x,target.z)
    }else{
      if(this.state==='chase')this.state='check'
      this.victim=''
      const beam=live.find(p=>this.lit(p))
      if(beam){this.state='check';this.memory=point(beam.x,beam.z)}
    }
    if(this.state==='listen'){
      if(this.timer>0)return
      this.state='patrol'
    }
    let goal=this.state==='patrol'?this.path[this.end]:this.memory
    if(target&&dist(this,target)<=R.strike){
      this.yaw=Math.atan2(this.x-target.x,this.z-target.z)
      if(this.cooldown<=0){
        this.state='windup';this.timer=R.warning;sound('howl');return
      }
      goal=shift(this,dir(this.yaw+Math.PI/2),this.turn*.47)
      if(blocked(goal,.36)){this.turn*=-1;return}
    }else if(dist(this,goal)<.39){
      if(this.state==='patrol')this.end=1-this.end
      else this.end=dist(this,this.path[0])<dist(this,this.path[1])?0:1
      this.state='listen';this.timer=1.6;return
    }
    const dest=waypoint(this,goal),d=dist(this,dest)
    const speed=(this.state==='chase'?R.hunt:this.state==='patrol'?R.patrol:R.search)*mult
    const before=point(this.x,this.z),f=Math.min(1,speed*dt/Math.max(.001,d))
    if(!target||dist(this,target)>R.strike)this.yaw=Math.atan2(this.x-dest.x,this.z-dest.z)
    slide(this,(dest.x-this.x)*f,(dest.z-this.z)*f,.35)
    this.speed=dist(this,before)/dt;this.stride-=this.speed*dt
    if(this.stride<=0&&this.speed>.05){sound('root');this.stride=1.22}
  }
}

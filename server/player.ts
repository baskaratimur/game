import {rules as R} from './config'
import {dir,dist,maze,point,slide} from './maze'

export type Input={action?:unknown,dx:number,dz:number,yaw:number,pitch:number,run:boolean,crouch:boolean,light:boolean,help:boolean}
export function validInput(v:Record<string,unknown>):v is Input {
  return ['dx','dz','yaw','pitch'].every(k=>Number.isFinite(v[k])) &&
    Math.abs(Number(v.dx))<=1 && Math.abs(Number(v.dz))<=1 &&
    Math.abs(Number(v.pitch))<=1.45 && Math.abs(Number(v.yaw))<10000 &&
    ['run','crouch','light','help'].every(k=>typeof v[k]==='boolean')
}

export class Player {
  hp=3; ammo=R.mag; reload=0; delay=0; stride=0; speed=0; stale=0
  kills=0; shots=0; hits=0; revives=0; sprayDelay=0
  help=0; target=''; interrupted=false; pressedAt?:number
  x:number; z:number; input:Input
  constructor(public id:string,public name:string,index:number){
    const [x,z,yaw]=maze.spawns[index]
    this.x=x; this.z=z
    this.input={dx:0,dz:0,yaw,pitch:0,run:false,crouch:false,light:true,help:false}
  }
  receive(i:Input,receivedAt?:number){
    if(!this.hp)return
    if(i.help&&!this.input.help)this.pressedAt=receivedAt
    this.input=i; this.stale=0
    if(!i.help){this.target='';this.help=0;this.interrupted=false;this.pressedAt=undefined}
  }
  damage(){
    if(!this.hp)return
    this.hp--; this.interrupted=this.input.help; this.target='';this.help=0
    if(!this.hp){
      Object.assign(this.input,{dx:0,dz:0,run:false,light:false,help:false,crouch:false})
      this.reload=this.speed=0
    }
  }
  move(dt:number){
    this.stale+=dt
    const i=this.input
    if(this.stale>.45)Object.assign(i,{dx:0,dz:0,help:false})
    this.delay=Math.max(0,this.delay-dt)
    this.sprayDelay=Math.max(0,this.sprayDelay-dt)
    if(!this.hp)return false
    if(this.reload>0){
      this.reload=Math.max(0,this.reload-dt)
      if(this.reload<1e-6){this.reload=0;this.ammo=R.mag}
    }
    const before=point(this.x,this.z), d=dir(i.yaw)
    const s=(i.crouch?R.sneak:i.run?R.run:R.walk)*dt/Math.max(1,Math.hypot(i.dx,i.dz))
    slide(this,(-d.z*i.dx-d.x*i.dz)*s,(d.x*i.dx-d.z*i.dz)*s)
    this.speed=dist(before,this)/dt
    this.stride+=this.speed*dt
    if(this.stride>=1.55){this.stride=0;return true}
    return false
  }
  view(){
    const {yaw,pitch,run,crouch,light}=this.input
    const {id,name,x,z,hp,ammo,reload,speed,help,target,kills}=this
    return {id,name,x,z,hp,ammo,reload,speed,help,target,kills,yaw,pitch,run,crouch,light}
  }
}


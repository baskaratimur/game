import {randomInt} from 'node:crypto'
import {rules as R} from './config'
import {Game,Member} from './game'
import {validInput} from './player'

export interface Session extends Member {send:(v:object)=>void,room?:Room}
type Phase='lobby'|'countdown'|'playing'|'finished'
export class Room {
  members:Session[]=[]
  phase:Phase='lobby'
  game?:Game
  countdown=0
  constructor(public code:string){}
  broadcast(v:object){for(const m of this.members)m.send(v)}
  lobby(){
    this.broadcast({type:'room',code:this.code,host:this.members[0].id,phase:this.phase,
      countdown:Math.ceil(this.countdown),hz:R.hz,
      members:this.members.map(({id,name,ready})=>({id,name,ready}))})
  }
  tick(dt:number){
    if(this.phase==='countdown'){
      const prev=Math.ceil(this.countdown)
      this.countdown-=dt
      if(this.countdown<1e-6){
        this.countdown=0;this.phase='playing';this.game=new Game(this.members)
        this.lobby();this.broadcast(this.game.frame())
      }else if(prev!==Math.ceil(this.countdown))this.lobby()
      return
    }
    if(this.phase!=='playing'||!this.game)return
    this.game.tick(dt)
    this.broadcast(this.game.frame())
    const result=this.game.result()
    if(result){
      this.phase='finished';this.broadcast(result)
      for(const m of this.members)m.ready=m===this.members[0]
    }
  }
}
export class Rooms {
  all=new Map<string,Room>()
  leave(s:Session){
    const r=s.room
    if(!r)return
    s.room=undefined
    r.members=r.members.filter(m=>m!==s)
    if(!r.members.length){this.all.delete(r.code);return}
    r.members[0].ready=true
    if(r.game)r.game.players=r.game.players.filter(p=>p.id!==s.id)
    if(r.phase==='countdown'){r.phase='lobby';r.countdown=0}
    r.lobby()
  }
  dispatch(s:Session,msg:Record<string,unknown>){
    const fail=(message:string)=>s.send({type:'error',message})
    const {type,name,code}=msg
    if(type==='leave'){this.leave(s);s.send({type:'left'});return}
    let r=s.room
    if(type==='join'||type==='create'){
      if(r)return fail('Keluar dari room terlebih dahulu.')
      if(typeof name!=='string'||!/^[-_\p{L}\p{N} ]{1,18}$/u.test(name)||!name.trim())return fail('Nickname tidak valid (1–18 karakter).')
      if(type==='create'){
        let key=''
        do{key=randomInt(36**6).toString(36).padStart(6,'0').toUpperCase()}while(this.all.has(key))
        r=new Room(key);this.all.set(key,r)
      }else{
        if(typeof code!=='string'||! /^[A-Z0-9]{6}$/.test(code)||!(r=this.all.get(code)))return fail('Room tidak ditemukan.')
        if(r.phase!=='lobby')return fail('Permainan sudah dimulai.')
        if(r.members.length>=4)return fail('Room penuh.')
        if(r.members.some(m=>m.name.toLowerCase()===name.trim().toLowerCase()))return fail('Nickname sudah dipakai.')
      }
      s.room=r;s.name=name.trim();s.ready=!r.members.length;r.members.push(s);r.lobby();return
    }
    if(!r)return fail('Belum masuk room.')
    const host=s===r.members[0]
    if(type==='ready'&&r.phase==='lobby'&&!host){
      s.ready=!s.ready;r.lobby()
    }else if(type==='start'&&r.phase==='lobby'){
      if(!host||r.members.some(m=>!m.ready))return fail('Tunggu host dan seluruh anggota siap.')
      r.phase='countdown';r.countdown=R.countdown;r.lobby()
    }else if((type==='again'||type==='lobby')&&r.phase==='finished'){
      r.phase='lobby';r.game=undefined
      if(type==='again'){
        s.ready=true
        if(host&&r.members.length===1){r.phase='countdown';r.countdown=R.countdown}
      }
      r.lobby()
    }else if(r.phase==='playing'&&r.game&&type==='input'){
      const p=r.game.players.find(p=>p.id===s.id)
      if(!p||!validInput(msg))return fail('Input tidak valid.')
      p.receive(msg,performance.now())
      if(typeof msg.action==='string')r.game.action(p,msg.action)
    }else if(type!=='input')fail('Aksi tidak tersedia.')
  }
}

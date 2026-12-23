import express from 'express'
import {createServer} from 'node:http'
import {existsSync} from 'node:fs'
import {randomUUID} from 'node:crypto'
import {WebSocket,WebSocketServer} from 'ws'
import {Rooms,Session} from './rooms'
import {rules} from './config'

export function application(webRoot='web'){
  const app=express(),rooms=new Rooms()
  app.disable('x-powered-by')
  app.get('/health',(_,res)=>res.json({ok:true,web:['html','wasm','pck','js'].every(ext=>existsSync(webRoot+'/index.'+ext)),hz:rules.hz}))
  app.use(express.static(webRoot,{index:'index.html',setHeaders(res,path){
    if(path.endsWith('.wasm'))res.setHeader('Content-Type','application/wasm')
    if(path.endsWith('.pck'))res.setHeader('Content-Type','application/octet-stream')
    res.setHeader('Cache-Control','no-cache')
  }}))
  app.get('/',(_,res)=>res.status(503).send('Web export belum tersedia. Jalankan scripts/export.ps1.'))
  const http=createServer(app)
  const ws=new WebSocketServer({noServer:true,maxPayload:2048,perMessageDeflate:false})
  http.on('upgrade',(req,socket,head)=>{
    if(req.url!=='/ws')return socket.destroy()
    ws.handleUpgrade(req,socket,head,peer=>ws.emit('connection',peer,req))
  })
  const alive=new Set<WebSocket>()
  ws.on('connection',peer=>{
    const s:Session={id:randomUUID().slice(0,12),name:'',ready:false,send(value){
      if(peer.bufferedAmount>512*1024){peer.terminate();return}
      if(peer.readyState===WebSocket.OPEN)peer.send(JSON.stringify(value,(_,v)=>
        typeof v==='number'?Math.round(v*10000)/10000:v))
    }}
    alive.add(peer)
    peer.on('pong',()=>alive.add(peer))
    peer.on('error',()=>peer.terminate())
    peer.on('close',()=>{alive.delete(peer);rooms.leave(s)})
    let start=Date.now(),rate=0
    peer.on('message',(data,binary)=>{
      if(Date.now()-start>=1000){start=Date.now();rate=0}
      if(++rate>80||binary)return peer.close(1008,'Invalid traffic')
      let v
      try{v=JSON.parse(data.toString())}catch{return peer.close(1007,'Invalid JSON')}
      if(!v||Array.isArray(v)||typeof v.type!=='string')return peer.close(1008,'Invalid message')
      rooms.dispatch(s,v)
    })
    s.send({type:'hello',id:s.id,hz:rules.hz})
  })
  const heartbeat=setInterval(()=>{
    for(const peer of ws.clients){
      if(!alive.delete(peer))peer.terminate()
      else peer.ping()
    }
  },20000)
  let last=performance.now()
  const loop=setInterval(()=>{
    const now=performance.now(),dt=Math.min(.15,(now-last)/1000)
    last=now
    for(const r of rooms.all.values())r.tick(dt)
  },1000/rules.hz)
  http.on('close',()=>{clearInterval(loop);clearInterval(heartbeat);ws.close()})
  return {http,rooms,ws}
}
if(require.main===module){
  const port=Number(process.env.PORT||3000)
  application().http.listen(port,'0.0.0.0',()=>console.log('The Last Light listening on port',port))
}

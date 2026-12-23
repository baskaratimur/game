import {readFileSync} from 'node:fs'
export type Point={x:number,z:number}
export const point=(x:number,z:number)=>({x,z})
export const dist=(a:Point,b:Point)=>Math.hypot(a.x-b.x,a.z-b.z)
export const dir=(yaw:number)=>point(-Math.sin(yaw),-Math.cos(yaw))
export const shift=(p:Point,d:Point,t:number)=>point(p.x+d.x*t,p.z+d.z*t)
export const maze: {walls:number[][],mirror:number,spawns:number[][],routes:number[][]} =
  JSON.parse(readFileSync('TheLastLight/world/online.json','utf8'))
const walls=maze.walls.flatMap(([x,z,w,h])=>[[x,z,w,h],[maze.mirror-x-w,z,w,h]])
export function blocked(p:Point,r=0.32) {
  return walls.some(([x,z,w,h])=>p.x>x-r && p.x<x+w+r && p.z>z-r && p.z<z+h+r)
}
export function pocket(p:Point) {
  const x=Math.min(p.x,maze.mirror-p.x)
  return (x>1.65 && p.z>-6 && p.z< -2)||(x< -1.65 && p.z> -17 && p.z< -13)
}
// Nearest hedge plane, including its outward normal for paint.
export function wall(p:Point,d:Point,limit:number,r=0) {
  let t=limit,nx=0,nz=0
  for(const [x,z,w,h] of walls){
    if(d.x){
      const k=((d.x>0?x-r:x+w+r)-p.x)/d.x, y=p.z+k*d.z
      if(k>=0 && k<=t && y>=z-r && y<=z+h+r){t=k;nx=-Math.sign(d.x);nz=0}
    }
    if(d.z){
      const k=((d.z>0?z-r:z+h+r)-p.z)/d.z, u=p.x+k*d.x
      if(k>=0 && k<=t && u>=x-r && u<=x+w+r){t=k;nz=-Math.sign(d.z);nx=0}
    }
  }
  return {t,nx,nz}
}
export function clear(a:Point,b:Point,r=0){
  const h=wall(a,point(b.x-a.x,b.z-a.z),1,r)
  return !h.nx && !h.nz
}
export function slide(a:Point,dx:number,dz:number,r=0.32){
  const n=Math.ceil(Math.hypot(dx,dz)/0.16)
  for(let i=0;i<n;i++){
    if(!blocked(point(a.x+dx/n,a.z),r))a.x+=dx/n
    if(!blocked(point(a.x,a.z+dz/n),r))a.z+=dz/n
  }
}
// Shortest paths through visible corners, precomputed once for the fixed maze.
const nodes=walls.flatMap(([x,z,w,h])=>[x-.45,x+w+.45].flatMap(a=>
  [z-.45,z+h+.45].map(b=>point(a,b)))).filter(p=>!blocked(p,.36))
const costs=nodes.map(a=>nodes.map(b=>clear(a,b,.34)?dist(a,b):Infinity))
for(const k in nodes)for(const i in nodes)for(const j in nodes)
  costs[i][j]=Math.min(costs[i][j],costs[i][k]+costs[k][j])
export function waypoint(a:Point,b:Point){
  if(clear(a,b,.31))return b
  let best=Infinity,next=b
  const ends=nodes.map(n=>clear(n,b,.31)?dist(n,b):Infinity)
  nodes.forEach((n,i)=>{
    const d=dist(a,n)
    if(d<.06 || !clear(a,n,.32))return
    ends.forEach((e,j)=>{
      const total=d+costs[i][j]+e
      if(total<best){best=total;next=n}
    })
  })
  return next
}

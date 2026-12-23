import 'dotenv/config'
const counts = (process.env.MONSTERS || '2,4,6,8').split(',').map(Number)
const hz = Number(process.env.TICK_RATE || 20)
if (!Number.isInteger(hz) || hz<10 || hz>40 || counts.length!==4 ||
    counts.some(n=>!Number.isInteger(n)||n<1||n>8)) throw Error('Check MONSTERS / TICK_RATE')
export const rules = {
  counts,hz, countdown:5, help:5, range:2, gather:5,
  mag:5, reload:2.5, delay:0.19, walk:3.4, run:5.8, sneak:1.65,
  light:10, patrol:1.58, hunt:3.95, search:2.35, strike:1.55, warning:0.68,
  recover:1.45, landing:1.15, wounded:1.25, feign:0.30, minWait:3, maxWait:7, wake:3
}

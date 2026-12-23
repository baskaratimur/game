const fs=require('node:fs')
const path=require('node:path')
for(const file of ['index.html','index.js','index.wasm','index.pck']){
 const f=path.join('web',file)
 if(!fs.existsSync(f)||fs.statSync(f).size===0)throw Error('Missing '+f+' — export and commit the complete web/ folder first.')
}
const wasm=fs.readFileSync('web/index.wasm')
if(wasm.readUInt32LE(0)!==0x6d736100)throw Error('Expected real WASM, not an LFS pointer.')
const html=fs.readFileSync('web/index.html','utf8')
if(!html.includes('index.js')||/GODOT_THREADS_ENABLED\s*=\s*true/.test(html))throw Error('Use the single-threaded Web preset with index.html')
for(const name of fs.readdirSync('web')){
 if(fs.statSync(path.join('web',name)).size>99*1024*1024)throw Error('GitHub file too large: '+name)
}
console.log('Web export files found.')

// Read-only asset/config audit. Estimates are not measured GPU residency.
const fs = require('node:fs'), path = require('node:path');
const root = path.resolve(__dirname, '../../..');
function walk(dir) { if(!fs.existsSync(dir))return [];return fs.readdirSync(dir,{withFileTypes:true}).flatMap(e=>e.isDirectory()?walk(path.join(dir,e.name)):[path.join(dir,e.name)]); }
function png(file) {const fd=fs.openSync(file,'r'), b=Buffer.alloc(24);fs.readSync(fd,b,0,24,0);fs.closeSync(fd);return {width:b.readUInt32BE(16),height:b.readUInt32BE(20)};}
function data(file){const p=path.relative(root,file).replaceAll('\\','/'),d=png(file),imp=fs.existsSync(file+'.import')?fs.readFileSync(file+'.import','utf8'):'';return {file:p,...d,rgbaBytes:d.width*d.height*4,compressionMode:Number(imp.match(/^compress\/mode=(\d+)/m)?.[1]??-1),sizeLimit:Number(imp.match(/^process\/size_limit=(\d+)/m)?.[1]??-1),mipmaps:imp.includes('mipmaps/generate=true')};}
const warmup=fs.readFileSync(path.join(root,'ui/combat_warmup.gd'),'utf8');
function ids(name){return [...warmup.split('const '+name+' := [')[1].split(']')[0].matchAll(/"([^"\n]+)"/g)].map(m=>m[1]);}
const pixel=ids('PIXEL_EFFECTS').map(id=>path.join(root,'assets/effects/pixelfx',id,id.split('/')[1]+'.png'));
const pvfx=ids('PVFX_EFFECTS').map(id=>path.join(root,'assets/vendor/pvfx-foundry-thirteen-spritesheets/effects',id,'lit/grid/sprite-sheet.png'));
const sheets=[...pixel,...pvfx].map(data);
const terrain=walk(path.join(root,'assets/vendor/Medieval Village MegaKit[Standard]')).filter(p=>p.endsWith('.png')).map(data).sort((a,b)=>b.rgbaBytes-a.rgbaBytes);
const development=['output','art_work','scenes/dev_preview'].map(dir=>{const files=walk(path.join(root,dir));return{dir,files:files.length,sourceBytes:files.reduce((s,p)=>s+fs.statSync(p).size,0)};});
const report={kind:'static estimates; excludes mipmaps, overhead, audio, and GPU format/driver effects',warmup:{count:sheets.length,rgbaBytes:sheets.reduce((s,d)=>s+d.rgbaBytes,0),largeSheets:sheets.filter(s=>s.width>2000||s.height>2000),sheets},megakit:{count:terrain.length,rgbaBytes:terrain.reduce((s,d)=>s+d.rgbaBytes,0),textures:terrain},development};
fs.writeFileSync(path.join(__dirname,'asset-audit.json'),JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify({warmupBytes:report.warmup.rgbaBytes,warmupLarge:report.warmup.largeSheets.length,megakit:report.megakit,development},null,2));

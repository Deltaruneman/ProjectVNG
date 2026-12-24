// Run from the project root: node assets/effects/pixelfx/ui/navigation-trail/export.mjs
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { renderFrames, contactSheet, spriteSheet, save } from '../../../../vendor/pixelfx-main/pixelfx-main/tools/lib/fxlib.mjs';
import { createFrame, clearFrame, painterFor, resolveOptions } from '../../../../vendor/pixelfx-main/pixelfx-main/src/core/index.js';
import * as mod from './source.mjs';
const dir=dirname(fileURLToPath(import.meta.url));
const fx={id:'ui/navigation-trail',file:join(dir,'source.mjs'),mod,meta:mod.meta};
// Three palette/glow studies retain the same deterministic drawing contract.
for (const [name,glow] of [['soft',0.12],['bright',0.4],['final',0.2]]) {
  const r=renderFrames(fx,{options:{glow}});
  save(join(dir,'../../../../../.tile-art-trial/nav-preview',`trail-${name}.png`),contactSheet(fx,r,{max:8,zoom:6}));
}
const r=renderFrames(fx), sheet=spriteSheet(fx,r,'navigation-trail');
save(join(dir,'navigation-trail.png'),sheet.png);
save(join(dir,'navigation-trail.json'),JSON.stringify(sheet.json,null,2));
const opts=resolveOptions(mod.meta,{});
function frame(t) {
  const f=createFrame(64,64),p=painterFor(clearFrame(f)); p.place(32,32); mod.draw(p,t,opts); return f;
}
for (let i=0;i<60;i++) {
  const f=frame(i/40),g=frame(i/40);
  if (f.color.some((v,j)=>v!==g.color[j])) throw Error('Non-deterministic mote');
  for(let y=0;y<64;y++)for(let x=0;x<64;x++)if((x<16||x>=48||y<16||y>=48)&&(f.color[y*64+x]>>>24))throw Error('Canvas overflow');
}
const a=frame(0),b=frame(mod.meta.duration);
if(a.color.some((v,j)=>v!==b.color[j]))throw Error('Loop seam');
console.log(`PASS deterministic, bounded, seamless; ${r.n} frames at ${r.fps} fps, ${r.w}x${r.h}.`);

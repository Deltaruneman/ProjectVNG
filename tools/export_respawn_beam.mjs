// Project export of the user-selected pixelfx spawn/respawn-beam.
// No upstream effect code changes. MIT attribution is beside the exported sheet.
import {mkdirSync,writeFileSync,readFileSync} from 'node:fs';
import {fileURLToPath,pathToFileURL} from 'node:url';
import {resolve,dirname,join} from 'node:path';
import {loadEffect,renderFrames,spriteSheet,contactSheet} from '../assets/vendor/pixelfx-main/pixelfx-main/tools/lib/fxlib.mjs';
const root=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const original=await loadEffect('spawn/respawn-beam');
// Height-only project variant: preserve the floor rings, width and scan timing.
// Rewrite imports to file URLs for this in-memory variant; upstream remains intact.
let source=readFileSync(original.file,'utf8');
if(!source.includes('TOPY = -136')||!source.includes('-150 * ease.inCubic'))throw Error('upstream beam height anchors changed');
source=source.replace('TOPY = -136','TOPY = -436').replace('-150 * ease.inCubic','-450 * ease.inCubic');
source=source.replace(/from "([^"]+)"/g,(_,relative)=>'from '+JSON.stringify(pathToFileURL(resolve(dirname(original.file),relative)).href));
const variant=await import('data:text/javascript;base64,'+Buffer.from(source).toString('base64'));
const meta={...variant.meta,size:[128,450],origin:[64,436]};
const fx={...original,meta,mod:{...variant,meta}};
// Keep a transparent pixel at the feet for the effect's completion particles.
// The height retains its rising scan bar; Foxy's actual scene sprite stays visible.
const mask=Array(38).fill(0);mask[37]=1;
const options={width:23,light:1.15,seed:12,actor:{x:0,y:-38,mask:{w:1,h:38,data:mask},pixels:Array(38).fill('#00000000')}};
const frames=renderFrames(fx,{actor:false,options});
const sheet=spriteSheet(fx,frames,'respawn-beam');
const out=join(root,'assets/effects/pixelfx/spawn/respawn-beam');
const evidence=join(root,'docs/validation/brimstone-in-place-2026-12-03');
mkdirSync(out,{recursive:true});mkdirSync(evidence,{recursive:true});
writeFileSync(join(out,'respawn-beam.png'),sheet.png);
writeFileSync(join(out,'respawn-beam.json'),JSON.stringify(sheet.json,null,1));
writeFileSync(join(evidence,'final-beam-contact.png'),contactSheet(fx,frames,{max:16,zoom:2}));
writeFileSync(join(out,'export-options.json'),JSON.stringify({id:fx.id,frame_size:meta.size,pivot:meta.origin,source_top:-436,source_retraction_height:450,options,world_half_extent:2.8,speed_scale:1.15},null,2));
console.log(`respawn-beam: ${frames.n} frames, ${frames.fps}fps; width23, no stock character; half extent2.8m; height-only450px screen-overflow variant`);

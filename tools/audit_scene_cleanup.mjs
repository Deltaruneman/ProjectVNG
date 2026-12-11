// Conservative scene cleanup: inspect all retained source references, including tools/tests.
// Does not execute generators or delete files. Run from the repository root.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import cp from 'node:child_process';
const root = fs.realpathSync(process.cwd());
const out = 'docs/validation/scene-cleanup-2026-12-11';
const excluded = new Set(['.git','.godot','.agents','.codex','.aws','docs','specs','exported','art_work']);
const files = [];
function walk(dir, prefix='') {
  for (const e of fs.readdirSync(dir, {withFileTypes:true})) {
    if (e.isSymbolicLink() || (!prefix && excluded.has(e.name))) continue;
    const rel = prefix + e.name;
    if (e.isDirectory()) walk(path.join(dir,e.name),rel+'/'); else files.push(rel);
  }
}
walk(root);
const available = new Set(files);
const texts = new Map();
const uidMap = new Map();
const textExt = /\.(gd|tscn|tres|meshlib|cfg|godot|dtl|dch|gdshader|gdshaderinc|mjs|cjs|js|ps1|json|uid|import)$/i;
for (const f of files.filter(f=>textExt.test(f))) {
  const s = fs.readFileSync(f,'utf8'); if(s.includes('\0')) continue; texts.set(f,s);
  if (f.endsWith('.uid')) uidMap.set(s.trim(),f.slice(0,-4));
  else if (f.endsWith('.import')) {const u=s.match(/^uid="(uid:\/\/[^"\r\n]+)"/m); if(u) uidMap.set(u[1],f.slice(0,-7));}
  else if (/\.(tscn|tres|meshlib)$/.test(f)) {const u=s.match(/^\[gd_(?:scene|resource)[^\r\n]*uid="(uid:\/\/[^"\r\n]+)"/); if(u)uidMap.set(u[1],f);}
}
const ignored = files.filter(f=>f.endsWith('/.gdignore')).map(f=>f.slice(0,-9));
const active = f=>!ignored.some(p=>f.startsWith(p));
const edges = [];
const missing = [];
const dynamic = [];
for (const [from,s] of texts) {
  if (!active(from) || /\.(uid|import)$/.test(from) || from==='tools/audit_scene_cleanup.mjs' || from==='tools/audit_gameplay_cleanup.mjs') continue;
  for (const line of s.split(/\r?\n/)) {
    if (/\.(gd|ps1)$/.test(from) && line.trimStart().startsWith('#')) continue;
    const resourceLine=line.includes('[ext_resource');
    const refs=[...line.matchAll(/["'](\*?(?:res|uid):\/\/[^"'\r\n]+)["']/g)].map(m=>m[1].replace(/^\*/,''));
    const hasPath=resourceLine && refs.some(r=>r.startsWith('res://'));
    for (const ref of refs) {
      if (ref.startsWith('uid://')) {
        if(hasPath || /^\[gd_(?:scene|resource)/.test(line))continue;
        const to=uidMap.get(ref); if(to) edges.push({from,to,kind:'uid'}); else missing.push({from,reference:ref});
        continue;
      }
      const rel=ref.slice(6).replace(/\\+$/,'');
      if(available.has(rel)) {edges.push({from,to:rel,kind:'path'});continue;}
      if (rel.includes('%') || rel.includes('{') || rel.includes('*') || rel.endsWith('/')) {
        const prefix=rel.slice(0,rel.lastIndexOf('/')+1);
        dynamic.push({from,reference:ref,prefix});
        for(const to of files.filter(f=>f.startsWith(prefix)))edges.push({from,to,kind:'dynamic'});
      } else missing.push({from,reference:ref});
    }
  }
}
// Global script classes can be used without a resource path.
const classes=[...texts].filter(([f])=>f.endsWith('.gd')&&active(f)).map(([f,s])=>[f,s.match(/^class_name\s+(\w+)/m)?.[1]]).filter(([,n])=>n);
for(const [from,s] of texts)if(from.endsWith('.gd')&&active(from))for(const [to,name] of classes)if(from!==to&&new RegExp('\\b'+name+'\\b').test(s))edges.push({from,to,kind:'global-class'});
// Preserve scene paths embedded in binary authored resources conservatively.
for(const f of files.filter(f=>/\.(res|scn|meshlib|tres)$/.test(f)&&!texts.has(f))) {
 const data=fs.readFileSync(f).toString('latin1');
 for(const m of data.matchAll(/res:\/\/[^\0\r\n]+?\.tscn/g))if(available.has(m[0].slice(6)))edges.push({from:f,to:m[0].slice(6),kind:'binary-path'});
}
const dirty = cp.execFileSync('git',['status','--porcelain=v1','--untracked-files=all','-z']).toString().split('\0').filter(Boolean).map(s=>s.slice(3).replaceAll('\\','/'));
const protectedFiles = new Set(dirty);
const candidates = new Map();
function propose(f,reason) { if(available.has(f) && !protectedFiles.has(f) && active(f))candidates.set(f,reason); }
for(const f of files) {
  if (f.endsWith('.tscn') && !/^(addons|assets)\//.test(f)) propose(f,'unused scene, subject to incoming-reference protection');
  if (/^(scenes\/(previews|dev_preview)\/).*\.(gd|uid)$/.test(f))propose(f,'exclusive preview helper');
}
// Node-based test fixtures are paired with their scenes; standalone SceneTree checks stay.
for(const f of [...candidates.keys()].filter(f=>f.endsWith('.tscn'))) {
  propose(f.replace(/\.tscn$/,'.gd'),'exclusive scene script');
  propose(f.replace(/\.tscn$/,'.gd.uid'),'exclusive scene script identity');
}
// These source scenes are used to author retained binary mesh libraries, not runtime roots.
for(const f of ['assets/meshes/basement_library.tscn','assets/meshes/forest_library.tscn'])candidates.delete(f);
// Preserve source for the retained character-sheet authoring utility.
// Remove only the launcher whose sole job is to open the deleted visual-preview scenes.
propose('tools/run_visual_trial.ps1','launcher exclusively for removed visual preview scenes');
// Any incoming edge from a retained file protects its target. Repeat to a fixed point.
const protectedReasons=[];
let changed=true;
while(changed) {
  changed=false;
  for(const e of edges)if(!candidates.has(e.from)&&candidates.has(e.to)) {
    candidates.delete(e.to); protectedReasons.push(e); changed=true;
  }
  // A retained scene keeps its paired script UID, including scripts loaded via path only.
  for(const f of files.filter(f=>f.endsWith('.uid')))if(!candidates.has(f.slice(0,-4))&&candidates.has(f)) {candidates.delete(f);changed=true;}
}
const sha=f=>crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex');
const removals=[...candidates].sort(([a],[b])=>a.localeCompare(b)).map(([file,reason])=>({file,reason,bytes:fs.statSync(file).size,sha256:sha(file)}));
const retainedHashes=files.filter(f=>!candidates.has(f)&&/\.(gd|tscn|tres|meshlib|godot|cfg)$/.test(f)).map(file=>({file,sha256:sha(file)}));
const report={retainedHashes,root,mode:'AUDIT ONLY',created:'2026-12-11',files:files.length,removals,sceneCount:removals.filter(x=>x.file.endsWith('.tscn')).length,bytes:removals.reduce((n,x)=>n+x.bytes,0),protectedReasons,dynamic,missing,retainedScenes:files.filter(f=>f.endsWith('.tscn')&&!candidates.has(f)&&!f.startsWith('addons/')),incomingPreserved:dirty.filter(f=>fs.existsSync(f)&&!f.startsWith('docs/')&&!f.startsWith('specs/')).map(file=>({file,sha256:sha(file)}))};
fs.mkdirSync(out,{recursive:true});
fs.writeFileSync(out+'/audit.json',JSON.stringify(report,null,2)+'\n');
console.log(JSON.stringify({sceneCount:report.sceneCount,files:removals.length,bytes:report.bytes,scenes:removals.filter(x=>x.file.endsWith('.tscn')).map(x=>x.file),helpers:removals.filter(x=>!x.file.startsWith('tests/')&&!x.file.endsWith('.tscn')).map(x=>x.file),missingCount:missing.length},null,2));

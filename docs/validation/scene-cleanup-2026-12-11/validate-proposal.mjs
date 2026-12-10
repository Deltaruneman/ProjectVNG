import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import crypto from 'node:crypto';
import cp from 'node:child_process';
const root=process.cwd();
const out='docs/validation/scene-cleanup-2026-12-11';
const audit=JSON.parse(fs.readFileSync(out+'/audit.json','utf8'));
const removed=new Set(audit.removals.map(x=>x.file));
const tracked=new Set(cp.execFileSync('git',['ls-files','-z']).toString().split('\0'));
if(audit.removals.some(x=>!tracked.has(x.file))) throw Error('Untracked removal proposal');
const id='ArcanaSceneCleanup-'+crypto.randomUUID();
const trial=fs.mkdtempSync(path.join(os.tmpdir(),id+'-'));
const skip=new Set(['.git','.godot','.agents','.codex','.aws','.specify','docs','specs','exported','.vscode','art_work']);
let copied=0;
function copy(dir,prefix='') {
 for(const e of fs.readdirSync(dir,{withFileTypes:true})) {
  if(e.isSymbolicLink()||(!prefix&&skip.has(e.name)))continue;
  const rel=prefix+e.name;
  if(removed.has(rel))continue;
  const target=path.join(trial,rel);
  if(e.isDirectory()) {
   if(fs.existsSync(path.join(dir,e.name,'.gdignore')))continue;
   fs.mkdirSync(target,{recursive:true});copy(path.join(dir,e.name),rel+'/');
  } else {fs.mkdirSync(path.dirname(target),{recursive:true});fs.copyFileSync(path.join(root,rel),target);copied++;}
 }
}
copy(root);
const lines=['Scene cleanup proposal — 2026-12-11','STATUS: pending explicit approval; NO source files deleted.',`${audit.sceneCount} scenes, ${audit.removals.length} total files, ${audit.bytes} bytes (${(audit.bytes/1024).toFixed(1)} KiB).`,'All proposed removals are Git-tracked and recoverable from the current Git baseline.','Gameplay scenes, active sample dependencies, standalone SceneTree checks, plugins and authoring assets are retained.','The isolated validation project omits the proposed files during copying; the source repository remains unchanged.','','Every proposed file and purpose:',...audit.removals.map(x=>x.file+' — '+x.reason)];
fs.writeFileSync(out+'/cleanup-review.txt',lines.join('\n')+'\n');
fs.writeFileSync(out+'/removal-manifest.json',JSON.stringify({...audit,mode:'PROPOSAL; source deletion blocked pending explicit approval',allRemovalsTracked:true},null,2)+'\n');
let config=fs.readFileSync(path.join(trial,'project.godot'),'utf8');
config=config.replace('[application]','[application]\nconfig/use_custom_user_dir=true\nconfig/custom_user_dir_name="'+id+'"');
config=config.replace('window/size/mode=3','window/size/mode=0');
fs.writeFileSync(path.join(trial,'project.godot'),config);
const godot='C:/Users/BaoHo/Downloads/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64.exe';
const info={trial,godot,copied,omitted:audit.removals.length,id};
fs.writeFileSync(out+'/trial-paths.json',JSON.stringify(info,null,2)+'\n');
const runtimeScenes=audit.retainedScenes.filter(f=>!f.startsWith('assets/'));
fs.writeFileSync(path.join(trial,'cleanup-scenes.json'),JSON.stringify(runtimeScenes));
const gd=`extends SceneTree
var failures := 0
func _initialize() -> void:
 call_deferred("run")
func run() -> void:
 var scenes = JSON.parse_string(FileAccess.get_file_as_string("res://cleanup-scenes.json"))
 for scene in scenes:
  var packed = load("res://" + scene)
  if packed is PackedScene:
   var instance = packed.instantiate()
   if instance != null:
    print("PASS LOAD ", scene)
    instance.free()
   else:
    failures += 1
    print("FAIL INSTANCE ", scene)
  else:
   failures += 1
   print("FAIL LOAD ", scene)
 print("CLEANUP_SCENES=", scenes.size(), " FAILURES=", failures)
 quit(1 if failures else 0)
`;
fs.writeFileSync(path.join(trial,'cleanup_scene_smoke.gd'),gd);
console.log(JSON.stringify(info));
const cache=cp.spawnSync('robocopy',[path.join(root,'.godot'),path.join(trial,'.godot'),'/E','/MT:8','/R:0','/W:0','/NFL','/NDL','/NJH','/NJS','/NP','/XD',path.join(root,'.godot/editor'),path.join(root,'.godot/shader_cache')],{windowsHide:true,encoding:'utf8'});
fs.writeFileSync(out+'/cache-copy.log',cache.stdout+'\n'+cache.stderr);
if(cache.status>=8)throw Error('Disposable cache copy failed '+cache.status);
const env={...process.env,APPDATA:path.join(trial,'private-appdata'),LOCALAPPDATA:path.join(trial,'private-localappdata')};
fs.mkdirSync(env.APPDATA,{recursive:true});fs.mkdirSync(env.LOCALAPPDATA,{recursive:true});
for(const [lane,args,timeout] of [
 ['import',['--headless','--editor','--import'],150000],
 ['scene-load',['--headless','--script','res://cleanup_scene_smoke.gd'],90000],
 ['main-menu',['--headless','--quit-after','20'],45000]
]) {
 const run=cp.spawnSync(godot,['--path',trial,'--log-file',path.join(root,out,lane+'-engine.log'),...args],{env,windowsHide:true,encoding:'utf8',timeout,maxBuffer:32*1024*1024});
 fs.writeFileSync(out+'/'+lane+'-stdout.log',run.stdout||'');fs.writeFileSync(out+'/'+lane+'-stderr.log',run.stderr||'');
 const result={lane,status:run.status,error:run.error?.message};fs.writeFileSync(out+'/'+lane+'-result.json',JSON.stringify(result,null,2));console.log(JSON.stringify(result));
}

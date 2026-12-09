const fs = require('node:fs');
const root = 'D:/VNG/ProjectVNG/';
const path = root+'scenes/player/player_anims.tres';
const text = fs.readFileSync(path,'utf8');
const blocks = Object.fromEntries([...text.matchAll(/\[sub_resource type="Animation" id="([^"]+)"\]([\s\S]*?)(?=\n\[)/g)].map(m=>[m[1],m[2]]));
const old = [...text.matchAll(/&"([^"]+)": SubResource\("([^"]+)"\)/g)].filter(m=>!/^attack_(starter|sword|axe|spear|dagger)_/.test(m[1])).map(m=>({name:m[1],length:Number((blocks[m[2]].match(/^length = ([\d.]+)/m)||[])[1]||1),loop:/loop_mode = 1/.test(blocks[m[2]])}));
const rows={RESET:[0],idle:[0,1,2,3],run:[4,5,6,8,9,11],jump:[10],fall:[11],hurt:[27,28],dead:[35,36,37],carry:[20,21,22,23],carry_idle:[20],throw:[20,22,23,0],parry:[20,21],attack:[8,9,13,14,15,0],attack_starter:[8,9,13,14,15,0],attack_sword:[15,16,17,18,19,0],attack_axe:[20,21,22,23,11,0],attack_spear:[29,30,31,32,33,0],attack_dagger:[4,5,6,8,9,0]};
const views={down:0,right:1,left:1,up:2};
const added=[];
for(const weapon of ['starter','sword','axe','spear','dagger'])for(const dir of Object.keys(views))added.push({name:'attack_'+weapon+'_'+dir,length:0.6,loop:false});
let out='[gd_resource type="AnimationLibrary" format=3 uid="uid://blgio7o0e5eqa"]\n\n';
const entries=[];
for(const [index,a] of [...old,...added].entries()){
 const dir=Object.keys(views).find(d=>a.name.endsWith('_'+d))||'down';
 const action=a.name.endsWith('_'+dir)?a.name.slice(0,-dir.length-1):a.name;
 const frames=(rows[action]||rows.idle).map(r=>r*4+views[dir]);
 const times=frames.map((_,i)=>Number((i*a.length/frames.length).toFixed(5)));
 const id='RedHat_'+index;
 entries.push('&"'+a.name+'": SubResource("'+id+'")');
 out+='[sub_resource type="Animation" id="'+id+'"]\nlength = '+a.length+'\n'+(a.loop?'loop_mode = 1\n':'');
 for(const [track,property,values,keys] of [[0,'frame',frames,times],[1,'flip_h',[dir==='left'],[0]]])out+='tracks/'+track+'/type = "value"\ntracks/'+track+'/path = NodePath("Sprite3D:'+property+'")\ntracks/'+track+'/interp = 1\ntracks/'+track+'/keys = {\n"times": PackedFloat32Array('+keys.join(', ')+'),\n"transitions": PackedFloat32Array('+keys.map(()=>1).join(', ')+'),\n"update": 1,\n"values": ['+values.join(', ')+']\n}\n';
 out+='\n';
}
out+='[resource]\n_data = {\n'+entries.join(',\n')+'\n}\n';
fs.writeFileSync(path,out);
fs.writeFileSync(root+'docs/art/red-hat-combat-2026-12-05/animation-map.json',JSON.stringify({source:'red_hat_original.png',rows,views,clips:[...old,...added]},null,2));
console.log('ANIMATION_CLIPS',entries.length);

// node summarize.cjs <path/run.log> [...]  (a matching Windows .csv is optional)
const fs = require('node:fs');
const path = require('node:path');
const median = a => {
  const v = [...a].sort((x,y) => x-y);
  return (v[Math.floor((v.length-1)/2)] + v[Math.floor(v.length/2)]) / 2;
};
const rounded = n => Number(n.toFixed(2));
const mib = n => rounded(n / 1048576);
function parse(file) {
  const data = fs.readFileSync(file, 'utf8').split(/\r?\n/);
  const events = data.filter(l => l.startsWith('P0 ')).map(l => JSON.parse(l.slice(3)));
  if (events.at(-1)?.label !== 'end' || data.some(l => /SCRIPT ERROR|SHADER ERROR|BROWSER ERROR|^P0 .*"label":"failed"/.test(l)))
    throw Error('Invalid or incomplete log: ' + file);
  const csv = file.replace(/\.log$/, '.csv');
  const ram = fs.existsSync(csv) ? fs.readFileSync(csv, 'utf8').trim().split(/\r?\n/).slice(1).map(l => l.split(',').map(Number)) : [];
  const result = {run:path.basename(file), samples:{}, loads_ms:{}, effects_ms:[], banquet:events.find(e=>e.label==='banquet')?.enemies};
  if (ram.length) {
    result.peak_private_mib = mib(Math.max(...ram.map(r=>r[1])));
    result.peak_working_set_mib = mib(Math.max(...ram.map(r=>r[2])));
  }
  for (const e of events) {
    if (e.label.startsWith('load_')) result.loads_ms[e.label] = rounded(e.us/1000);
    if (e.attempt) result.effects_ms.push([e.label,e.attempt,e.cached,rounded(e.setup_us/1000),rounded(e.us/1000)]);
    if (!e.n) continue;
    const prefix = 'P0F '+e.label+' ';
    const f = data.filter(l=>l.startsWith(prefix)).flatMap(l=>JSON.parse(l.slice(prefix.length))).sort((a,b)=>a-b);
    if (e.paused_frames || f.length !== e.n || f.reduce((a,x)=>a+x,0) !== e.us || result.samples[e.label])
      throw Error('Bad frame sample: '+e.label);
    const pct = q => rounded(f[Math.ceil(q*f.length)-1]/1000);
    const sample = {n:e.n, fps:rounded(1e6*e.n/e.us),p95_ms:pct(.95),p99_ms:pct(.99),max_ms:pct(1),
      over33_3:f.filter(x=>x>33300).length,over50:f.filter(x=>x>50000).length,
      contacts:e.contacts,nodes:e.nodes,resources:e.resources,texture_mib:mib(e.textures)};
    const segment = ram.filter(r=>r[0]<=e.unix_ms && r[0]>e.unix_ms-e.us/1000);
    if (segment.length) {
      sample.private_mib = mib(median(segment.map(r=>r[1])));
      sample.working_set_mib = mib(median(segment.map(r=>r[2])));
    } else if (ram.length) throw Error('Missing memory samples for '+e.label);
    result.samples[e.label] = sample;
  }
  const required = ['entry','idle','walk','b2_walk','b3_walk','fight'];
  if (required.some(k=>!result.samples[k]) || !result.samples.fight.contacts || !result.banquet || result.effects_ms.length !== 10)
    throw Error('Incomplete encounter');
  if (events[0].args.some(s=>s==='loops' || s==='long')) {
    const stable = events.filter(e=>e.label.startsWith('stable_'));
    if (stable.length !== 12 || stable.some((e,i)=> e.label!=='stable_'+(i+1) || e.us<1e7 ||
        e.scene!==stable[0].scene || e.pos!==stable[0].pos || e.contacts || e.distance>0.1))
      throw Error('Unmatched memory checkpoints');
    if (!ram.length) return result;
    const growth = key => {
      const values = Array.from({length:10},(_,i)=>result.samples['stable_'+(i+3)][key]);
      return rounded(100*(median(values.slice(-3))/median(values.slice(0,3))-1));
    };
    result.private_growth_pct = growth('private_mib');
    result.working_set_growth_pct = growth('working_set_mib');
  }
  return result;
}
console.log(JSON.stringify(process.argv.slice(2).map(parse),null,2));

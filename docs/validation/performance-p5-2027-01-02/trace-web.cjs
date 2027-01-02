// Local release smoke test, with a fresh Edge profile. Does not open a deployed site.
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const {spawn} = require('node:child_process');
const [trial, name, edge] = process.argv.slice(2);
if (!trial || !/^[a-z0-9_-]+$/i.test(name) || !edge) throw Error('Expected trial, run name and Edge path');
const log = path.join(trial,name+'.log');
const profile = path.resolve(trial,name+'-edge');
fs.mkdirSync(profile);
const root = path.join(trial,'web');
const hook = `<script>
(() => {
  // Restrict timings to the initial WebGL activity after control returns.
  const lines = [];
  const gl = WebGL2RenderingContext.prototype;
  let arrival = 0;
  const calls = {};
  const methods = [
    'texSubImage2D', 'texImage2D', 'createShader', 'getShaderParameter', 'compileShader',
    'linkProgram', 'getUniformLocation', 'getUniformBlockIndex', 'getProgramParameter', 'uniformBlockBinding',
    'drawElements', 'drawArrays', 'getBufferSubData', 'getError', 'getParameter',
    'finish', 'bindTexture', 'readPixels', 'shaderSource', 'getActiveUniform',
    'bufferData', 'bufferSubData', 'createProgram', 'deleteProgram', 'createBuffer',
    'createTexture', 'drawElementsInstanced', 'clientWaitSync',
  ];
  for (const key of methods) {
    const original = gl[key];
    if (!original) continue;
    gl[key] = function(...args) {
      if (!arrival || performance.now() - arrival > 230) return original.apply(this, args);
      const start = performance.now();
      const result = original.apply(this, args);
      const elapsed = performance.now() - start;
      const pair = calls[key] ??= [0, 0];
      pair[0]++;
      pair[1] += elapsed;
      if (elapsed >= 1) lines.push('API ' + Math.round(start-arrival) + ' ' + key + ' ' + elapsed.toFixed(1));
      return result;
    };
  }
  let previous = performance.now(), maxGap = 0, count = 0;
  function raf() {
    const now = performance.now();
    if (arrival && now - arrival < 400) {
      lines.push('FRAME ' + Math.round(now-arrival) + ' ' + JSON.stringify(calls));
      for (const key of Object.keys(calls)) delete calls[key];
    }
    maxGap = Math.max(maxGap, now-previous);
    previous = now;
    count++;
    requestAnimationFrame(raf);
  }
  requestAnimationFrame(raf);
  for (const kind of ['log','error','warn']) {
    const original = console[kind];
    console[kind] = (...parts) => {
      original(...parts);
      const line = parts.join(' ');
      if (line.startsWith('P0 ') || line.startsWith('P0F ') || /ERROR|WebGL|Godot Engine/.test(line)) lines.push(line);
      if (line.startsWith('P0 ')) {
        const event = JSON.parse(line.slice(3));
        if (event.label === 'load_b1' || event.label === 'load_b2') arrival = performance.now();
        lines.push('RAF '+JSON.stringify({label:event.label,count,maxGap,at:Math.round(performance.now())}));
        maxGap=0; count=0;
        if (event.label==='b2_walk' || event.label==='failed') {
          fetch('/result',{method:'POST',body:lines.join('\\n')+'\\n'});
        }
      }
    };
  }
  addEventListener('error', e=>lines.push('BROWSER ERROR '+e.message));
})();
</script>`;
let child;
function finish(status) {
  clearTimeout(timer);
  server.close();
  server.closeAllConnections();
  if (child && child.exitCode === null) child.kill();
  process.exitCode = status;
}
const server = http.createServer((req,res)=>{
  if (req.url==='/result' && req.method==='POST' && req.headers.origin==='http://127.0.0.1:'+server.address().port) {
    let text='';
    req.setEncoding('utf8');
    req.on('data',chunk=>{ text+=chunk; if (text.length>4000000) req.destroy(); });
    req.on('end',()=>{
      fs.writeFileSync(log,text,{flag:'wx'});
      res.writeHead(204).end();
      finish(text.includes('"label":"b2_walk"') ? 0 : 1);
    });
    return;
  }
  const file = req.url==='/'?'index.html':req.url.slice(1);
  if (!/^index[.a-z0-9_-]+$/.test(file) || !fs.existsSync(path.join(root,file))) {
    res.writeHead(404).end();
    return;
  }
  const types = {'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.png':'image/png'};
  res.writeHead(200,{'Content-Type':types[path.extname(file)]||'application/octet-stream'});
  if (file==='index.html') res.end(fs.readFileSync(path.join(root,file),'utf8').replace('</head>',hook+'</head>'));
  else fs.createReadStream(path.join(root,file)).pipe(res);
});
const timer=setTimeout(()=>finish(2),300000);
server.listen(0,'127.0.0.1',()=>{
  child=spawn(edge,['--headless=new','--no-first-run','--disable-extensions','--disable-background-networking',
    '--no-default-browser-check','--autoplay-policy=no-user-gesture-required','--use-angle=d3d11',
    '--force-device-scale-factor=1','--window-size=1280,720','--user-data-dir='+profile,
    'http://127.0.0.1:'+server.address().port+'/'],{windowsHide:true,stdio:'inherit'});
  child.once('error',()=>finish(1));
});

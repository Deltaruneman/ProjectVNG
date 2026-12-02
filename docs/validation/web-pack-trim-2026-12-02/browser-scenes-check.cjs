const fs = require('fs'), path = require('path'), http = require('http');
const { chromium } = require('playwright');
(async () => {
  const root = path.resolve(process.argv[2]), evidence = path.resolve(process.argv[3]);
  const log = [], errors = [];
  const server = http.createServer((req,res) => {
    const relative = decodeURIComponent(new URL(req.url,'http://localhost').pathname).replace(/^\//,'') || 'index.html';
    const file = path.resolve(root,relative); const scene = new URL(req.url,'http://localhost').searchParams.get('scene');
    if (!file.startsWith(root+path.sep) || !fs.existsSync(file)) {res.writeHead(404);res.end();return;}
    res.setHeader('Content-Type', {'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.png':'image/png'}[path.extname(file)] || 'application/octet-stream');
    if (path.extname(file)==='.html' && scene) {res.end(fs.readFileSync(file,'utf8').replace('\"args\":[]','\"args\":'+JSON.stringify([scene])));return;} fs.createReadStream(file).pipe(res);
  });
  await new Promise(resolve => server.listen(0,'127.0.0.1',resolve));
  let browser;
  try {
    browser = await chromium.launch({executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',headless:true,args:['--enable-unsafe-swiftshader']});
    const results=[];
    for (const scene of ['basement_2','basement_3','castle','garden']) {
      const context=await browser.newContext({viewport:{width:844,height:390},hasTouch:true,isMobile:true,userAgent:'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Mobile Safari/537.36'});
      const page=await context.newPage(), sceneLog=[], sceneErrors=[];
      page.on('console',m=>sceneLog.push({type:m.type(),text:m.text()}));page.on('pageerror',e=>sceneErrors.push(e.message));
      await page.goto('http://127.0.0.1:'+server.address().port+'/?scene='+encodeURIComponent('res://levels/level_1/'+scene+'.tscn'),{waitUntil:'load',timeout:60000});
      try {await page.waitForFunction(()=>document.querySelector('#status')===null,{},{timeout:30000});} catch(e) {sceneErrors.push(e.message);sceneErrors.push(await page.locator('#status-notice').innerText());} await page.waitForTimeout(1000);
      await page.screenshot({path:path.join(evidence,'scene-'+scene+'.png')});results.push({scene,errors:sceneErrors,log:sceneLog});
      console.log(JSON.stringify({scene,errors:sceneErrors,consoleErrors:sceneLog.filter(x=>x.type==='error')}));await context.close();
    }
    fs.writeFileSync(path.join(evidence,'browser-scenes-results.json'),JSON.stringify(results,null,2));
  } finally {if(browser)await browser.close();await new Promise(resolve=>server.close(resolve));}
})().catch(e=>{console.error(e);process.exitCode=1;});

const fs = require('fs'), path = require('path'), http = require('http');
const { chromium } = require('playwright');
(async () => {
  const root = path.resolve(process.argv[2]), evidence = path.resolve(process.argv[3]);
  const log = [], errors = [];
  const server = http.createServer((req,res) => {
    const relative = decodeURIComponent(new URL(req.url,'http://localhost').pathname).replace(/^\//,'') || 'index.html';
    const file = path.resolve(root,relative);
    if (!file.startsWith(root+path.sep) || !fs.existsSync(file)) {res.writeHead(404);res.end();return;}
    res.setHeader('Content-Type', {'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.png':'image/png'}[path.extname(file)] || 'application/octet-stream');
    fs.createReadStream(file).pipe(res);
  });
  await new Promise(resolve => server.listen(0,'127.0.0.1',resolve));
  let browser;
  try {
    browser = await chromium.launch({executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',headless:true,args:['--enable-unsafe-swiftshader']});
    const context = await browser.newContext({viewport:{width:844,height:390},hasTouch:true,isMobile:true,userAgent:'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Mobile Safari/537.36'});
    const page = await context.newPage();
    page.on('console',m=>log.push({type:m.type(),text:m.text()}));
    page.on('pageerror',e=>errors.push(e.message));
    const response=await page.goto('http://127.0.0.1:'+server.address().port+'/',{waitUntil:'load',timeout:60000}); console.log('HTTP',response.status(),'BODY',(await page.content()).slice(0,350));
    await page.waitForFunction(()=>document.querySelector('#status')===null,{},{timeout:60000});
    await page.waitForTimeout(2500);
    await page.screenshot({path:path.join(evidence,'menu-before-tap.png')});
    // Main menu design coordinates: NewGame row is near (735,200) in 960x540.
    // Layout uses min(viewport/1000,viewport/580), centered over 960x540.
    const scale = Math.min(844/1000,390/580), x=(844-960*scale)/2+735*scale, y=(390-540*scale)/2+205*scale;
    await page.touchscreen.tap(x,y);
    await page.waitForTimeout(1200);
    await page.screenshot({path:path.join(evidence,'menu-after-tap.png')});
    fs.writeFileSync(path.join(evidence,'browser-results.json'),JSON.stringify({viewport:{width:844,height:390},tap:{x,y},errors,log},null,2));
    console.log(JSON.stringify({errors,log:log.slice(-16),tap:{x,y}}));
  } finally {if(browser)await browser.close();await new Promise(resolve=>server.close(resolve));}
})().catch(e=>{console.error(e);process.exitCode=1;});

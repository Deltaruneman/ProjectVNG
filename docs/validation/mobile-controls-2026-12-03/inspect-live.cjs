const {chromium}=require('C:/Program Files/WindowsApps/OpenAI.Codex_26.1123.12889.0_x64__2p2nqsd0c76g0/app/resources/cua_node/bin/node_modules/playwright');
const fs=require('fs'),path=require('path');
(async()=>{
 const browser=await chromium.launch({executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',headless:true,args:['--enable-unsafe-swiftshader']});
 try {
 const context=await browser.newContext({viewport:{width:844,height:390},isMobile:true,hasTouch:true,userAgent:'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36'});
 const page=await context.newPage(); const logs=[],responses=[];
 page.on('console',m=>logs.push(m.type()+': '+m.text()));page.on('pageerror',e=>logs.push('PAGEERROR '+e.message));
 page.on('response',r=>{if(/\.pck|\.wasm|index.html/.test(r.url()))responses.push({url:r.url(),status:r.status(),headers:r.headers()})});
 await page.goto('https://grandcasterikari.itch.io/tower-of-arcana',{waitUntil:'domcontentloaded',timeout:60000});
 await page.getByText('Run game',{exact:true}).click(); const iframe=await page.waitForSelector('iframe'); const frame=await iframe.contentFrame(); await frame.waitForURL(/html-classic/,{timeout:60000}); await frame.waitForFunction(()=>typeof Engine !== 'undefined' && !document.getElementById('status'),null,{timeout:240000}); await page.waitForTimeout(1500); console.log((await page.locator('body').innerText()).slice(0,1600));
 console.log('IFRAMES',await page.locator('iframe').evaluateAll(es=>es.map(e=>({src:e.src,allow:e.allow}))));
  await page.screenshot({path:path.join(__dirname,'live-itch-page.png')});
 await page.touchscreen.tap(590,154);
 await page.waitForTimeout(15000);
 await page.screenshot({path:path.join(__dirname,'live-game-start.png')});
 console.log('LIVE_GAME_STARTED');
 for(let i=0;i<8;i++){await page.touchscreen.tap(430,300);await page.waitForTimeout(900);if(i<4)await page.screenshot({path:path.join(__dirname,'live-dialog-'+i+'.png')})}
 await page.screenshot({path:path.join(__dirname,'live-dialogue-blocks-gameplay.png')});
 await page.touchscreen.tap(422,92);
 await page.waitForTimeout(1200);
 for(let i=0;i<12;i++){await page.touchscreen.tap(430,300);await page.waitForTimeout(650)}
 await page.screenshot({path:path.join(__dirname,'live-before-joystick.png')});
 const cdp=await context.newCDPSession(page);
 await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[{x:85,y:281,id:1}]});
 for(let i=1;i<=6;i++){await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[{x:85+10*i,y:281,id:1}]});await page.waitForTimeout(80)}
 await page.waitForTimeout(1500);
 await page.screenshot({path:path.join(__dirname,'live-during-joystick.png')});
 await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
 await page.waitForTimeout(700);
 await page.screenshot({path:path.join(__dirname,'live-after-joystick.png')});
 fs.writeFileSync(path.join(__dirname,'live-state.json'),JSON.stringify({logs,responses,frames:page.frames().map(f=>f.url())},null,2));
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});

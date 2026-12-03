// Requires the isolated real-Player telemetry fixture recorded in the evidence folder.
const fs=require('fs'),path=require('path'),http=require('http');
const {chromium}=require(process.env.MOBILE_CHECK_PLAYWRIGHT || 'playwright');
const build=path.resolve(process.argv[2]);
const evidence=path.resolve(process.env.MOBILE_CHECK_EVIDENCE || path.join(__dirname,'../docs/validation/mobile-controls-2026-12-03'));
const prefix=process.env.MOBILE_CHECK_PREFIX || 'actual-player';
fs.mkdirSync(evidence,{recursive:true});
(async()=>{
 const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.pck':'application/octet-stream','.png':'image/png'};
 const server=http.createServer((req,res)=>{const file=path.resolve(build,decodeURIComponent(new URL(req.url,'http://localhost').pathname).replace(/^\//,'')||'index.html');if(!file.startsWith(build+path.sep)||!fs.existsSync(file)){res.writeHead(404);res.end();return}res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');fs.createReadStream(file).pipe(res)});
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const browser=await chromium.launch({executablePath:process.env.MOBILE_CHECK_BROWSER || 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',headless:true,args:['--enable-unsafe-swiftshader']});
 const results=[];
 try{
 for(const device of [
  {name:'desktop',mobile:false,touch:false,width:844,height:390},
  {name:'touch-laptop',mobile:false,touch:true,width:844,height:390},
  {name:'android-landscape',mobile:true,touch:true,width:844,height:390,ua:'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36'},
  {name:'android-portrait',mobile:true,touch:true,width:390,height:844,ua:'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36'},
  {name:'iphone-chromium',mobile:true,touch:true,width:844,height:390,ua:'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1'}]){
  const context=await browser.newContext({viewport:{width:device.width,height:device.height},isMobile:device.mobile,hasTouch:device.touch,userAgent:device.ua});
  const page=await context.newPage(),errors=[],logs=[];
  page.on('pageerror',e=>errors.push(e.message));page.on('console',m=>logs.push(m.text()));
  let result={device:device.name,pass:false};
  try{
   await page.goto('http://127.0.0.1:'+server.address().port);
   await page.waitForFunction(()=>window.mobileCheck,null,{timeout:120000});
   let report=await page.evaluate(()=>window.mobileCheck);
   if(report.visible!==device.mobile)throw Error('wrong mobile visibility '+JSON.stringify(report));
   if(report.hud_count!==1 || report.controls_count!==1)throw Error('duplicate HUD/input surfaces '+JSON.stringify(report));
   result.before=report;
   if(device.mobile){
    const cdp=await context.newCDPSession(page),box=await page.locator('#canvas').boundingBox();
    const xy=(p,id)=>({x:box.x+p[0]/report.width*box.width,y:box.y+p[1]/report.height*box.height,id});
    const startX=report.position[0];
    await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[xy(report.joy,1)]});
    await page.waitForFunction(x=>window.mobileCheck.position[0]>x+0.5 && window.mobileCheck.movement>0.1 && !window.mobileCheck.attack_input,startX,{timeout:10000});
    result.moved=await page.evaluate(()=>window.mobileCheck);
    await page.screenshot({path:path.join(evidence,prefix+'-'+device.name+'.png')});
    await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
    await page.waitForFunction(()=>window.mobileCheck.movement===0 && Math.hypot(...window.mobileCheck.velocity)<0.01,null,{timeout:5000});
    report=await page.evaluate(()=>window.mobileCheck);
    await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[xy(report.joy,1),xy(report.attack_point,2)]});
    await page.waitForFunction(()=>window.mobileCheck.movement>0.1 && window.mobileCheck.attack_held && window.mobileCheck.pressed_skin,null,{timeout:5000});
    await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[xy([report.joy[0]+100,report.joy[1]],1),xy([report.attack_point[0]-80,report.attack_point[1]],2)]});
    await page.waitForFunction(()=>window.mobileCheck.movement>0.99 && window.mobileCheck.aim_x< -0.99,null,{timeout:5000});
    await cdp.send('Input.dispatchTouchEvent',{type:'touchCancel',touchPoints:[]});
    await page.waitForFunction(()=>window.mobileCheck.movement===0 && !window.mobileCheck.attack_held && !window.mobileCheck.pressed_skin,null,{timeout:5000});
    result.released=await page.evaluate(()=>window.mobileCheck);
   }
   if(errors.length||logs.some(s=>s.includes('SCRIPT ERROR')))throw Error('browser/runtime errors '+JSON.stringify({errors,logs}));
   result.pass=true;
  }catch(e){result.error=e.message;await page.screenshot({path:path.join(evidence,prefix+'-'+device.name+'-failure.png')})}
  result.errors=errors;results.push(result);fs.writeFileSync(path.join(evidence,prefix+'-results.json'),JSON.stringify(results,null,2));fs.writeFileSync(path.join(evidence,prefix+'-'+device.name+'.log'),logs.join('\n'));
  console.log(device.name+': '+(result.pass?'PASS':result.error));await context.close();
 }
 if(results.some(r=>!r.pass))process.exitCode=1;
 console.log('MOBILE_ACTUAL_PLAYER_WEB_RESULT '+results.filter(r=>r.pass).length+'/'+results.length+' (Chromium emulation, not physical phones or WebKit)');
 }finally{await browser.close();server.close()}
})().catch(e=>{console.error(e);process.exitCode=1});

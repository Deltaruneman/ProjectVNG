// Real exported Player/HUD/weapon state machine; Chromium touch emulation only.
const fs=require('fs'),path=require('path'),http=require('http');
const {chromium}=require(process.env.MOBILE_CHECK_PLAYWRIGHT||'playwright');
const build=path.resolve(process.argv[2]);
const evidence=path.resolve(process.env.MOBILE_CHECK_EVIDENCE||path.join(__dirname,'../docs/validation/mobile-auto-aim-2026-12-03'));
fs.mkdirSync(evidence,{recursive:true});
(async()=>{
 const mime={'.html':'text/html','.js':'application/javascript','.wasm':'application/wasm','.pck':'application/octet-stream','.png':'image/png'};
 const server=http.createServer((req,res)=>{const file=path.resolve(build,decodeURIComponent(new URL(req.url,'http://localhost').pathname).replace(/^\//,'')||'index.html');if(!file.startsWith(build+path.sep)||!fs.existsSync(file)){res.writeHead(404);res.end();return}res.setHeader('Content-Type',mime[path.extname(file)]||'application/octet-stream');fs.createReadStream(file).pipe(res)});
 await new Promise(r=>server.listen(0,'127.0.0.1',r));
 const browser=await chromium.launch({executablePath:process.env.MOBILE_CHECK_BROWSER||'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',headless:true,args:['--enable-unsafe-swiftshader']});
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
  const result={device:device.name,pass:false,landings:[]};
  try{
   await page.goto('http://127.0.0.1:'+server.address().port);
   await page.waitForFunction(()=>window.mobileCheck,null,{timeout:120000});
   let report=await page.evaluate(()=>window.mobileCheck);
   if(report.visible!==device.mobile||report.hud_count!==1||report.controls_count!==1)throw Error('visibility/duplicate HUD '+JSON.stringify(report));
   if(device.mobile){
    const cdp=await context.newCDPSession(page),box=await page.locator('#canvas').boundingBox();
    const xy=(p,id)=>({x:box.x+p[0]/report.width*box.width,y:box.y+p[1]/report.height*box.height,id});
    for(let i=0;i<8;i++){
     report=await page.evaluate(()=>window.mobileCheck);
     const a=i*Math.PI/4,landing=[report.attack_point[0]+Math.cos(a)*report.attack_radius*0.8,report.attack_point[1]+Math.sin(a)*report.attack_radius*0.8];
     const hp=report.target_hp;
     await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[xy(landing,2)]});
     await page.waitForFunction(()=>window.mobileCheck.attack_held,null,{timeout:3000});
     let held=await page.evaluate(()=>window.mobileCheck);
     if(held.aim_length!==0||held.target_alignment<0.99)throw Error('off-center press bypassed auto aim '+JSON.stringify(held));
     await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[xy([landing[0]+1,landing[1]+1],2)]});
     await page.waitForFunction(hp=>window.mobileCheck.target_hp<hp,hp,{timeout:5000});
     held=await page.evaluate(()=>window.mobileCheck);
     if(held.aim_length!==0)throw Error('minor jitter selected manual aim');
     result.landings.push({angle:i*45,hp_before:hp,hp_after:held.target_hp,alignment:held.target_alignment});
     await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
     await page.waitForFunction(()=>!window.mobileCheck.attack_held,null,{timeout:3000});
    }
    report=await page.evaluate(()=>window.mobileCheck);
    const landing=[report.attack_point[0]+report.attack_radius*0.75,report.attack_point[1]];
    await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[xy(report.joy,1),xy(landing,2)]});
    await page.waitForFunction(()=>window.mobileCheck.movement>0.1&&window.mobileCheck.attack_held&&window.mobileCheck.aim_length===0,null,{timeout:3000});
    await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[xy(report.joy,1),xy([landing[0]-80,landing[1]],2)]});
    await page.waitForFunction(()=>window.mobileCheck.aim_x< -0.99,null,{timeout:3000});
    await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[xy(report.joy,1),xy(landing,2)]});
    await page.waitForFunction(()=>window.mobileCheck.aim_length===0,null,{timeout:3000});
    await page.screenshot({path:path.join(evidence,'web-'+device.name+'.png')});
    await cdp.send('Input.dispatchTouchEvent',{type:'touchCancel',touchPoints:[]});
    await page.waitForFunction(()=>window.mobileCheck.movement===0&&!window.mobileCheck.attack_held&&window.mobileCheck.aim_length===0,null,{timeout:3000});
    result.released=await page.evaluate(()=>window.mobileCheck);
   }
   if(errors.length||logs.some(s=>s.includes('SCRIPT ERROR')))throw Error('browser/runtime errors '+JSON.stringify({errors,logs}));
   result.pass=true;
  }catch(e){result.error=e.message;await page.screenshot({path:path.join(evidence,'web-'+device.name+'-failure.png')})}
  result.errors=errors;results.push(result);fs.writeFileSync(path.join(evidence,'web-results.json'),JSON.stringify(results,null,2));fs.writeFileSync(path.join(evidence,'web-'+device.name+'.log'),logs.join('\n'));
  console.log(device.name+': '+(result.pass?'PASS':result.error));await context.close();
 }
 if(results.some(r=>!r.pass))process.exitCode=1;
 console.log('MOBILE_AUTO_AIM_WEB_RESULT '+results.filter(r=>r.pass).length+'/'+results.length+' (Chromium emulation, not physical phones or WebKit)');
 }finally{await browser.close();server.close()}
})().catch(e=>{console.error(e);process.exitCode=1});

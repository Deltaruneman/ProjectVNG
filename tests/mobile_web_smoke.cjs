// Export the real touch component in an isolated tiny project; browser checks use
// stub actors only. Full combat integration is covered by mobile_mentor_check.
const fs = require('fs'), path = require('path'), os = require('os');
const { execFileSync } = require('child_process');
const root = path.resolve(__dirname, '..');
const temporary = path.join(os.tmpdir(), 'ArcanaMobileWebN173');
const evidence = process.env.MOBILE_CHECK_EVIDENCE || path.join(root, 'docs/validation/mobile-controls-2026-12-03');
fs.mkdirSync(evidence, {recursive:true});
const godot = process.argv[2];
if (!godot) throw new Error('Usage: node tests/mobile_web_smoke.cjs <Godot console executable>');
fs.mkdirSync(temporary, { recursive: true });
for (const relative of ['ui/mobile_controls.gd', 'ui/mobile_controls.tscn',
  'assets/ui/mobile_arcana_v1/joystick-base.png',
  'assets/ui/mobile_arcana_v1/joystick-handle.png',
  'assets/ui/mobile_arcana_v1/button-normal.png',
  'assets/ui/mobile_arcana_v1/button-pressed.png']) {
  const target = path.join(temporary, relative);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.copyFileSync(path.join(root, relative), target);
}
const original = fs.readFileSync(path.join(root, 'project.godot'), 'utf8');
const input = original.match(/\[input\][\s\S]*?(?=\n\[|$)/)[0];
fs.writeFileSync(path.join(temporary, 'project.godot'), `config_version=5
[application]
config/name="Arcana mobile Web component check"
config/features=PackedStringArray("4.7", "GL Compatibility")
run/main_scene="res://main.tscn"
config/use_custom_user_dir=true
config/custom_user_dir_name="ArcanaMobileWebN128"
[display]
window/size/viewport_width=480
window/size/viewport_height=270
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
${input}
`);
fs.writeFileSync(path.join(temporary, 'player.gd'), `class_name Player
extends Node3D
var health := 5
var is_talking := false
var attack_input_cooldown := 0.0
var fsm = null
func _ready():
	add_to_group("player")
func _is_gameplay_menu_open():
	return false
`);
fs.writeFileSync(path.join(temporary, 'camera.gd'), `class_name CameraRig
extends Node3D
func set_touch_aim_screen_point(_point):
	pass
`);
fs.writeFileSync(path.join(temporary, 'main.tscn'), `[gd_scene load_steps=4 format=3]
[ext_resource type="Script" path="res://main.gd" id="1"]
[ext_resource type="PackedScene" path="res://ui/mobile_controls.tscn" id="2"]
[ext_resource type="Script" path="res://player.gd" id="3"]
[node name="Check" type="Node"]
script = ExtResource("1")
[node name="Actor" type="Node3D" parent="."]
script = ExtResource("3")
[node name="Controls" parent="." instance=ExtResource("2")]
`);
fs.writeFileSync(path.join(temporary, 'main.gd'), `extends Node
func _process(_delta):
	var c = $Controls
	var report = {"visible": c.visible, "buttons": c._button_nodes.size(), "texture": c._base_texture != null, "movement": c.get_movement_vector().length(), "jump": Input.is_action_pressed("jump"), "width": get_viewport().get_visible_rect().size.x, "height": get_viewport().get_visible_rect().size.y}
	if c.visible:
		report["joy"] = [c._joystick_zone.position.x + c._joystick_zone.size.x * 0.72, c._joystick_zone.position.y + c._joystick_zone.size.y * 0.5]
		report["jump_point"] = [c._button_centers.jump.x, c._button_centers.jump.y]
		report["attack_point"] = [c._button_centers.attack.x, c._button_centers.attack.y]
		report["attack_held"] = c._repeat_attack_held
		report["aim_x"] = c.get_attack_vector().x
	JavaScriptBridge.eval("window.mobileCheck=" + JSON.stringify(report))
`);
let webPreset=fs.readFileSync(path.join(root,'export_presets.cfg'),'utf8').split('[preset.1]')[0].replace(/export_path="[^"]*"/, 'export_path="build/index.html"');
if (process.env.MOBILE_CHECK_WEB_TEMPLATE) webPreset=webPreset.replace('custom_template/debug=""', 'custom_template/debug="'+process.env.MOBILE_CHECK_WEB_TEMPLATE.replaceAll('\\','/')+'"');
if (process.env.MOBILE_CHECK_WEB_TEMPLATE) webPreset=webPreset.replace('custom_template/release=""', 'custom_template/release="'+process.env.MOBILE_CHECK_WEB_TEMPLATE.replaceAll('\\','/')+'"');
fs.writeFileSync(path.join(temporary,'export_presets.cfg'),webPreset);
fs.mkdirSync(path.join(temporary, 'build'), { recursive: true });
for (const [name, args] of [ ['import', ['--editor', '--import']], ['export', ['--export-debug', 'Web', path.join(temporary, 'build/index.html')]] ]) {
  const result = execFileSync(godot, ['--headless', '--path', temporary, ...args], { encoding: 'utf8', timeout: 180000, maxBuffer: 12e6 });
  fs.writeFileSync(path.join(evidence, 'mobile-web-' + name + '.log'), result);
}
(async () => {
  const { chromium } = require(process.env.MOBILE_CHECK_PLAYWRIGHT || 'playwright');
  const http = require('http');
  const mime = { '.html':'text/html', '.js':'application/javascript', '.wasm':'application/wasm', '.pck':'application/octet-stream', '.png':'image/png' };
  const server = http.createServer((req,res) => {
    const relative = decodeURIComponent(new URL(req.url, 'http://localhost').pathname).replace(/^\//, '') || 'index.html';
    const filename = path.resolve(temporary, 'build', relative);
    if (!filename.startsWith(path.resolve(temporary, 'build') + path.sep) || !fs.existsSync(filename)) { res.writeHead(404); res.end(); return; }
    res.setHeader('Content-Type', mime[path.extname(filename)] || 'application/octet-stream');
    fs.createReadStream(filename).pipe(res);
  });
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const browser = await chromium.launch({executablePath:'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',headless:true,args:['--enable-unsafe-swiftshader']});
  const results=[];
  try {
    for(const device of [
      {name:'desktop',mobile:false,touch:false,ua:undefined},
      {name:'touch-laptop',mobile:false,touch:true,ua:undefined},
      {name:'android',mobile:true,touch:true,ua:'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36'},
      {name:'iphone',mobile:true,touch:true,ua:'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1'}
    ]) {
      const context=await browser.newContext({viewport:{width:844,height:390},hasTouch:device.touch,isMobile:device.mobile,userAgent:device.ua});
      const page=await context.newPage(); const errors=[];
      page.on('pageerror',error=>errors.push(error.message));
      await page.goto('http://127.0.0.1:'+server.address().port);
      await page.waitForFunction(()=>window.mobileCheck, null, {timeout:60000});
      let report=await page.evaluate(()=>window.mobileCheck);
      if(report.visible!==device.mobile || (device.mobile && (!report.texture || report.buttons!==17))) throw new Error(device.name+' visibility/resource failure '+JSON.stringify(report));
      if(device.mobile) {
        const cdp=await context.newCDPSession(page);
        const box=await page.locator('#canvas').boundingBox();
        const xy=(point,id)=>({x:box.x+point[0]/report.width*box.width,y:box.y+point[1]/report.height*box.height,id});
        await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[xy(report.joy,1),xy(report.jump_point,2)]});
        await page.waitForFunction(()=>window.mobileCheck.movement>0.1 && window.mobileCheck.jump, null, {timeout:5000});
        await cdp.send('Input.dispatchTouchEvent',{type:'touchEnd',touchPoints:[]});
        await page.waitForFunction(()=>window.mobileCheck.movement===0 && !window.mobileCheck.jump, null, {timeout:5000});
        await cdp.send('Input.dispatchTouchEvent',{type:'touchStart',touchPoints:[xy(report.joy,1),xy(report.attack_point,2)]});
        await page.waitForFunction(()=>window.mobileCheck.movement>0.1 && window.mobileCheck.attack_held && window.mobileCheck.aim_x===0, null, {timeout:5000});
        const attackDrag=[report.attack_point[0]-80,report.attack_point[1]];
        const moveDrag=[report.joy[0]+100,report.joy[1]];
        await cdp.send('Input.dispatchTouchEvent',{type:'touchMove',touchPoints:[xy(moveDrag,1),xy(attackDrag,2)]});
        await page.waitForFunction(()=>window.mobileCheck.movement>0.99 && window.mobileCheck.attack_held && window.mobileCheck.aim_x < -0.99, null, {timeout:5000});
        await page.screenshot({path:path.join(evidence,'mobile-web-'+device.name+'.png')});
        await cdp.send('Input.dispatchTouchEvent',{type:'touchCancel',touchPoints:[]});
        await page.waitForFunction(()=>window.mobileCheck.movement===0 && !window.mobileCheck.attack_held && window.mobileCheck.aim_x===0, null, {timeout:5000});
        report=await page.evaluate(()=>window.mobileCheck);
      }
      if(errors.length) throw new Error(device.name+' browser errors '+errors.join('; '));
      results.push({device:device.name,pass:true,report,errors});
      await context.close();
    }
    fs.writeFileSync(path.join(evidence,'mobile-web-results.json'),JSON.stringify(results,null,2));
    console.log('MOBILE_WEB_RESULT 4/4 PASS (browser device emulation; not physical phones)');
  } finally {await browser.close(); server.close();}
})().catch(error=>{console.error(error); process.exitCode=1;});
